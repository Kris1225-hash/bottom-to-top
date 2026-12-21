import Foundation
import simd

/// Probe the assembled model triangles, including geometry-only items such
/// as hanging awnings and lamps. This is a test of static sightlines. Traffic
/// and the windscreen are intentionally left to the cockpit run.
enum SignSight {
    struct Sample {
        let p:V3
        let face:Canopies.Triangle
        let mat:UInt32
    }
    struct Record {
        let name:String
        let range:Int
        let failed:Int
        let near:V3
        let material:UInt32
    }
    static let width=33,height=13
    static func probe(_ b:GuideSign,_ c:Catalog)->[Record] {
        let portal=b.form == .skygantry, county=b.form == .countyplate
        let half=portal ? V2(5.39,1.165):county ? V2(1.89,0.726):V2(2.54,1.136)
        let distances=portal ? [26,38,52]:[14,22,33]
        let root=Basis(b.root,b.yaw)
        let center=root.at(V3(0,b.centre,0.195))
        var points=[V3]()
        for i in 0..<width {
            for j in 0..<height {
                let x=Float(i)*2/Float(width-1)-1,y=Float(j)*2/Float(height-1)-1
                points.append(center+root.x*(x*half.x)+up*(y*half.y))
            }
        }
        let eyes=distances.map{d->V3 in
            let m=b.road(c.world,min(b.along,Float(d)))
            return Chassis.frame(c,m.p,yawOf(m.f),.hatch,true).at(Vehicle.hatch.eye)
        }
        let lo=(points+eyes).reduce(center){simd_min($0,$1)}
        let hi=(points+eyes).reduce(center){simd_max($0,$1)}
        var obstacle=[Sample]()
        let lower=Tile(xz(lo)-19),upper=Tile(xz(hi)+19)
        for x in lower.x...upper.x {for z in lower.z...upper.z {
            let source=TileBuilder(c,Tile(x,z),0).build().v
            for i in stride(from:0,to:source.count,by:3) {
                let a=source[i].pos,u=source[i+1].pos,v=source[i+2].pos
                let high=simd_max(a,simd_max(u,v))
                if (high-lo).min()<0 {continue}
                let low=simd_min(a,simd_min(u,v))
                if (low-hi).max()>0 {continue}
                let n=root.z
                if max(dot(n,a-center),dot(n,u-center),dot(n,v-center))<0 {continue}
                obstacle.append(Sample(p:(a+u+v)/3,face:Canopies.Triangle(a,u,v),mat:source[i].mat))
            }
        }}
        return zip(eyes,distances).map {eye,d in
            var misses=0
            var point=V3.zero,mat:UInt32=0
            for p in points {
                if let q=obstacle.first(where:{$0.face.intersects(eye,p)}) {
                    if misses==0 {point=q.p;mat=q.mat}
                    misses+=1
                }
            }
            return Record(name:b.key,range:d,failed:misses,near:point,material:mat)
        }
    }
    static func structures(_ c:Catalog,_ library:ArtLibrary)throws {
        var checked=0
        for form:GuideSign.Form in [.skygantry,.kerbspan,.routeboard,.countyplate] {
            for lod in 0...1 {
                let model=library[form.rawValue,lod]!
                let joined=model.parts[0].pieces.flatMap(\.faces).flatMap{[$0.a,$0.b,$0.c]}
                let edge:Float=form == .countyplate ? 1.249:form == .routeboard ? 2.149:5.369
                for v in joined {
                    if v.z>0.1201 {throw GameError.message("Metal through the panel on "+form.rawValue)}
                    if v.y>=edge {continue}
                    let offset:V2
                    switch form {
                    case .kerbspan:offset=V2(v.x-2.42,v.z+0.32)
                    case .skygantry:
                        if abs(v.x)<9.94 {throw GameError.message("Truss below carriageway headroom")}
                        continue
                    default:continue
                    }
                    if abs(offset).max()>0.206 {throw GameError.message("Kerb mast intrudes into the lane")}
                }
                checked+=1
            }
        }
        var headroom:Float = .infinity
        var count=0
        for b in c.roadGuide.signs {
            if case .circle = b.legend {
                let m=b.road(c.world,0)
                precondition(dot(b.pos-m.p,right(m.f))<0,"Roundabout board beyond the right pillar "+b.key)
            }
            if b.form == .skygantry || b.cantilever {
                let road=c.world.roads[b.via.id]
                let m=road.sample(b.along,reverse:b.via.reverse)
                for k in -12...12 {
                    let p=m.p+right(m.f)*(road.style.width*Float(k)/24)
                    if b.feet.contains(where:{$0.distanceTo(p)<0.46}) {
                        throw GameError.message("Column on road "+b.key)
                    }
                    headroom=min(headroom,b.root.y+5.37-c.contactY(p))
                }
                count+=1
            }
        }
        guard headroom>5.0 else {throw GameError.message("Low gantry")}
        print("Wayfinding •",checked,"asset levels •",count,"overhead fixtures • minimum vertical clearance",headroom,"m")
    }
    /// Measure the useful reading interval in a neutral forward view. Cast
    /// into the actual driver mesh in cabin space, with the wipers at rest.
    /// Require 95% clearance at every metre from 16 m through 40 m.
    // A glance or a moving blade can of course change the visible area.
    static func cab(_ c:Catalog,_ art:ArtLibrary,_ verbose:Bool)throws {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SeatSigns")))
        g.automatic=false
        var checks=0,views=0,miss=0,shortest=Float.infinity
        let mesh=Mesh()
        let elevated=c.roadGuide.signs.filter(\.cantilever)
        guard elevated.count>=5 else {throw GameError.message("Missing diagrams over the road")}
        for v in Vehicle.allCases {
            let asset=art[v.cabin,0]!
            var car=g.state.parked[0]
            car.model=v
            let seat=DrivingSeat(g,v,0,0)
            g.enter(car)
            mesh.driverCabin(seat,g.state,asset)
            var windshield=[Canopies.Triangle]()
            let src=mesh.v
            for i in stride(from:0,to:src.count,by:3) {
                let p=src[i].pos,q=src[i+1].pos,r=src[i+2].pos
                if max(p.z,q.z,r.z)>0.005 && max(p.y,q.y,r.y)>0.02 {
                    windshield.append(Canopies.Triangle(p,q,r))
                }
            }
            for b in elevated {
                let root=Basis(b.root,b.yaw)
                var streak=0,best=0,bad=0
                let road=c.world.roads[b.via.id]
                for d in 16...40 {
                    let m=b.road(c.world,Float(d))
                    let driver=Chassis.frame(c,m.p,yawOf(m.f),v,true)
                    let eye=driver.at(v.eye)
                    var hidden=0
                    for x in -6...6 {for y in -2...2 {
                        let end=root.at(V3(0.38*Float(x),6.9+0.524*Float(y),0.16))-eye
                        let dst=V3(dot(end,driver.x),dot(end,driver.y),dot(end,driver.z))
                        let p=seat.local.project(dst) ?? V3(repeating:2)
                        if abs(p.x)>1 || abs(p.y)>1 || windshield.contains(where:{$0.intersects(.zero,dst)}) {
                            hidden+=1
                        }
                        checks+=1
                    }}
                    if hidden<=3 {streak+=1;best=max(streak,best)}
                    else {streak=0;bad+=1}
                }
                let time=Float(max(0,best-1))/road.style.limit
                shortest=min(shortest,time);views+=1
                if verbose && bad>0 {print("cab",b.key,v.name,best,"of 25 •",time,"seconds")}
                if best<25 {miss+=1}
            }
        }
        print("Cabin signs •",views,"approaches •",checks,"samples • shortest 95% clear run at road speed",shortest,"s •",miss,"short")
        if !verbose && miss>0 {throw GameError.message("Cab obstructs a roundabout diagram")}
    }
    static func audit(_ c:Catalog,verbose:Bool) throws {
        let library=try ArtLibrary.bundled.get()
        try structures(c,library)
        try cab(c,library,verbose)
        let signs=c.roadGuide.signs
        var all=[[Record]](repeating:[],count:signs.count)
        let lock=NSLock()
        DispatchQueue.concurrentPerform(iterations:signs.count){k in
            let result=probe(signs[k],c)
            lock.lock();all[k]=result;lock.unlock()
        }
        var sum=0,bad=0,peak=0,worst=0
        // At least one view with 99% clear. Every view must be 96% clear.
        let count=width*height
        for row in all {
            let maxMiss=row.map(\.failed).max()!
            let minMiss=row.map(\.failed).min()!
            sum+=row.reduce(0){$0+$1.failed}
            worst=max(worst,minMiss)
            peak=max(peak,maxMiss)
            if minMiss>count/100 || maxMiss>count/25 {bad+=1}
            if verbose {
                for r in row where r.failed>0 {
                    print("sign",r.failed,r.name,r.range,r.material,r.near.x,r.near.z)
                }
            }
        }
        print("Sign sightlines •",signs.count,"panels •",signs.count*3*count,"probes •",sum,"blocked • peak",peak,"of",count,"• worst best view",worst,"•",bad,"outside tolerance")
        if !verbose && bad>0 {throw GameError.message("Blocked road sign. Run Build/Render --signs for details.")}
    }
}
