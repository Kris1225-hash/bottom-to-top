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
    static func audit(_ c:Catalog,verbose:Bool) throws {
        _=try ArtLibrary.bundled.get()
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
