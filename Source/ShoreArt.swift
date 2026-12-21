import Foundation
import simd

extension TileBuilder {
    func ferryRoad() {
        typealias B=FirthBank
        guard B.near(tile.mid,92) else {return}
        let road=rgb(0x4c5051),trim=rgb(0xc6baa2),kerb=rgb(0x99948a),wall=rgb(0x807b70)
        let post=rgb(0x284040),warm=rgb(0xffdaa0)
        let m=mesh
        m.t = .identity
        for plot in B.plots where Tile(plot.p)==tile {
            guard let model=ArtLibrary.shared?[plot.name,lod] else {continue}
            let foot=v3(plot.p,B.level+0.084)
            let frame=Basis(foot,plot.facing)
            let paint=ArtPaint(wall:rgb(plot.colour),stone:rgb(0x96897a),door:rgb(plot.door),
                               slate:rgb(plot.shed ? 0x455862:0x354755),rooms:true,
                               surface:plot.shed ? nil:.harling,eaves:plot.inn ? 6.18:3.42)
            m.drawModel(model,frame,paint)
            m.t=frame
            if plot.inn && medium {
                if detail {m.publicHouse();m.t=frame}
                m.label("THE   OLD   FERRY",V3(0,3.21,4.60),V2(4.68,0.62),0xffe3a2,0)
                for s:Float in [-1,1] {
                    m.box(V3(s*3,2.55,4.404),V3(0.14,0.22,0.08),warm,.lamp)
                    m.lamps.append(frame.at(V3(s*3,2.6,4.96)))
                }
            }
        }
        m.t = .identity
        for i in 1..<B.bank.count {
            let a=B.bank[i-1],b=B.bank[i]
            if a.s<3.38 || Tile((a.p+b.p)*0.5) != tile {continue}
            func span(_ s:FirthBank.Section,_ side:Float,_ offset:Float,_ height:Float=0)->V3 {
                s.edge(side*(s.radius+offset),height)
            }
            let n=unit(cross(b.edge()-a.edge(),v3(right(a.f))))
            m.quad(a.edge(-a.radius),b.edge(-b.radius),b.edge(b.radius),a.edge(a.radius),road,.road,normal:n)
            for side:Float in [-1,1] {
                let lip:Float=a.s>7 ? 0.072:0.018
                let start=span(a,side,0,lip),end=span(b,side,0,lip)
                let p=span(a,side,0.98,lip),q=span(b,side,0.98,lip)
                m.quad(start,end,q,p,kerb,.paving,normal:n)
                m.quad(start,start-up*0.10,end-up*0.10,end,trim,.stone,normal:-side*v3(right(a.f)))
                m.quad(p,q,q-up*1.65,p-up*1.65,wall,.quayStone,normal:side*v3(right(a.f)))
                if medium && a.s>6 && a.s<112 {
                    m.quad(span(a,side,-0.31,0.011),span(b,side,-0.31,0.011),
                           span(b,side,-0.19,0.011),span(a,side,-0.19,0.011),trim,.mark,normal:n)
                }
                if side<0 && a.s>18 && b.s<108 {
                    let st=span(a,side,0.76,0.65),en=span(b,side,0.76,0.65)
                    m.segment(st,en,0.16,post,.metal,0.14)
                    if medium {m.segment(st,st-up*0.73,0.114,post,.metal)}
                }
            }
            if medium && a.s>10 && a.s<96 && (i%4)<2 {
                m.quad(a.edge(-0.06,0.013),b.edge(-0.06,0.013),b.edge(0.06,0.013),a.edge(0.06,0.013),trim,.mark,normal:n)
            }
        }
        if medium && Tile(B.station(8).p)==tile {
            // A broken double line across the uphill lane, followed by
            // an inverted give-way triangle seen from the village.
            let white=rgb(0xebe7d7)
            for station:Float in [7.64,8.09] {
                let a=B.station(station),b=B.station(station+0.17)
                for k in 0..<4 {
                    let l=Float(k)*0.95+0.086
                    m.quad(a.edge(l,0.025),b.edge(l,0.025),b.edge(l+0.62,0.025),a.edge(l+0.62,0.025),white,.mark,normal:up)
                }
            }
            let a=B.station(10.22),b=B.station(13.47)
            let x=a.edge(0.79,0.025),y=a.edge(2.87,0.025),z=b.edge(1.83,0.025)
            for (v,w) in [(x,y),(y,z),(z,x)] {
                m.segment(v,w,0.14,white,.mark,0.009)
            }
        }
        // A level stone quay. The sea-facing wall drops past the lowest
        // wave to keep the underside closed in direct and reflected views.
        let base=Basis(v3(B.centre,B.level),B.yaw)
        m.t=base
        func block(_ x0:Float,_ x1:Float,_ z0:Float,_ z1:Float,_ h:Float,_ depth:Float,_ tint:V3,_ paint:Paint){
            m.box(V3((x0+x1)*0.5,h-depth/2,(z0+z1)*0.5),V3(x1-x0,depth,z1-z0),tint,paint)
        }
        let cuts:[Float]=[-94.5,-69,-50,-32,-14,4,22,40,58]
        for i in 1..<cuts.count {
            let l=cuts[i-1],r=cuts[i]
            guard Tile(B.point((l+r)/2,0))==tile else {continue}
            let rise:Float=i==1 ? 0:0.084
            block(l,r,-B.half,B.half,0,1.6,road,.road)
            block(l,r,B.half,17.8,rise,1.13,rise>0 ? kerb:road,rise>0 ? .paving:.road)
            block(l,r,B.seawall,-B.half,0,1.46,kerb,.paving)
            block(l,r,B.seawall-0.14,B.seawall+1.77,0.022,7.58,wall,.quayStone)
            block(l,r,B.seawall-0.165,B.seawall+0.27,0.37,0.43,wall,.quayStone)
            block(l,r,B.seawall-0.185,B.seawall+0.29,0.48,0.125,trim,.stone)
            if medium {
                if i>1 {
                    block(l,r,B.half,B.half+0.212,0.096,0.105,trim,.stone)
                    block(l,r,B.half-0.26,B.half-0.15,0.012,0.02,rgb(0xf4c745),.mark)
                }
                let x=(l+r)*0.5
                for dx:Float in [-5,4] {
                    m.cylinder(V3(x+dx,-1.87,B.seawall-0.36),0.20,4.42,post,8,.rubber)
                }
                // Cable ends and the bitts use the same positions.
                for u in CreelBerth.posts where u>=l && u<r {
                    m.cylinder(V3(u,0.70,B.seawall),0.115,0.48,post,8,.metal)
                    m.cylinder(V3(u,0.911,B.seawall),0.19,0.08,rgb(0xd59332),8,.paint)
                }
            }
        }
        if Tile(B.point(-94.3,4.43))==tile {
            block(-94.5,-94.1,B.seawall,17.78,0.85,4.7,wall,.quayStone)
            block(-94.54,-94.06,B.seawall,17.78,0.935,0.12,trim,.stone)
        }
        if medium {
            for gear in B.fittings where Tile(gear.box.p)==tile {
                guard let model=ArtLibrary.shared?[gear.kind.rawValue,lod] else {continue}
                let frame=Basis(v3(gear.box.p,B.level),gear.yaw)
                m.drawModel(model,frame,ArtPaint(paint:rgb(gear.colour)))
            }
            for x in B.postXs {
                let q=B.point(x,-8.09)
                if Tile(q) != tile {continue}
                m.t=Basis(v3(q,B.level),B.yaw)
                m.cylinder(V3(0,1.975,0),0.093,4.03,post,7,.metal,top:0.046)
                m.cylinder(V3(0,0.48,0),0.206,0.96,post,7,.metal,top:0.132)
                m.cylinder(V3(0,4.13,0),0.127,0.414,warm,6,.lamp,top:0.213)
                m.cylinder(V3(0,4.426,0),0.276,0.178,post,6,.metal,top:0.06)
                m.lamps.append(m.t.at(V3(0,4.13,0.2)))
            }
        }
        m.t = .identity
    }
}

struct CreelBerth {
    let x:Float,side:Float
    let paint:Int
    static let fleet=[
        CreelBerth(x:-55,side:1,paint:0x176679),
        CreelBerth(x:-13,side:-1,paint:0xa03621),
        CreelBerth(x:33,side:1,paint:0x165849)
    ]
    static let ends:[Float]=[-1,1]
    static let posts:[Float]=[-86,-71,-34,9,18,51]+fleet.flatMap {b in ends.map{b.bitt($0)}}
    var p:V2 {FirthBank.point(x,-12.79)}
    func bitt(_ end:Float)->Float {x+end*side*7.23}
    func dock(_ end:Float)->V3 {
        v3(FirthBank.point(bitt(end),FirthBank.seawall-0.085),FirthBank.level+0.795)
    }
    func fairlead(_ end:Float)->V3 {
        end>0 ? V3(-side*1.64,2.196,4.90):V3(-side*2.11,1.496,-5)
    }
    func frame(_ tick:Float,_ wet:Float)->Basis {
        let phase=x*0.283
        let yaw=FirthBank.yaw+side*pi/2+sin(phase+tick*0.68)*0.013
        let run=FirthBank.east*(0.083*cos(tick*0.732+phase))
        let drift=FirthBank.inland*(0.072*sin(tick*0.518+phase))
        return SeaPose(p+run+drift,yaw,tick,wet,0,0,0.91).root
    }
    func cord(_ root:Basis,_ end:Float,_ u:Float)->V3 {
        let a=root.at(fairlead(end)),b=dock(end)
        return a+(b-a)*u-up*(0.76*u*(1-u))
    }
}

extension Mesh {
    func creelFleet(_ s:Run,_ eye:V2) {
        guard let library=ArtLibrary.shared else {return}
        for b in CreelBerth.fleet {
            let d=distance_squared(eye,b.p)
            guard d<sq(436),let model=library["creeler",d<sq(61) ? 0:d<sq(157) ? 1:2] else {continue}
            let root=b.frame(s.clock,s.wet)
            drawModel(model,root,ArtPaint(paint:rgb(b.paint)))
            if d>sq(139) {continue}
            let rope=rgb(0xb7996d)
            for end in CreelBerth.ends {
                let n=d<sq(49) ? 6:2
                var prev=b.cord(root,end,0)
                for j in 1...n {
                    let next=b.cord(root,end,Float(j)/Float(n))
                    segment(prev,next,0.045,rope,.matte)
                    prev=next
                }
            }
        }
    }
}
