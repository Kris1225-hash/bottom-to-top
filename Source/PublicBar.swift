import Foundation
import simd

extension OldFerry {
    static let target=Basis(v3(point(boardX,boardZ),level+bull),yaw+pi/2)
    static let cabinet=Basis(v3(point(caseX,boardZ),level+bull),yaw-pi/2)
    static let floor=Basis(v3(centre,level),yaw)
}

extension Mesh {
    func publicHouse() {
        typealias P=OldFerry
        guard let art=ArtLibrary.shared else {return}
        let board=P.target
        func part(_ name:String,_ frame:Basis) {
            if let item=art[name,0] {drawModel(item,frame,ArtPaint())}
        }
        let bar=Basis(v3(P.counter,P.level),P.yaw)
        part("publicbar",bar)
        t=bar
        label("OPEN",V3(2.24,0.56,1.158),V2(0.361,0.11),0xfff4cd,0)
        part("snug",Basis(v3(P.nook,P.level),P.yaw+pi))
        part("snug",P.floor.moved(V3(4.96,0,2.874),pi))
        for x in P.stools {part("highseat",P.floor.moved(V3(x,0.003,P.seatZ)))}
        let rear:Float = -3.947
        part("halfmodel",P.floor.moved(V3(3.36,1.80,rear)))
        part("helmwheel",P.floor.moved(V3(1.01,1.80,rear)))
        let bill=P.floor.moved(V3(5.56,1.80,rear))
        part("ferrybill",bill)
        t=bill
        label("NORTHLINE",V3(0,0.127,0.033),V2(0.564,0.099),0x202d36,0)
        label("KESSOCK FERRY",V3(0,0.010,0.033),V2(0.573,0.063),0xa3442c,0)
        label("CARS   35p",V3(0,-0.135,0.033),V2(0.486,0.066),0x202d36,0)
        label("FOOT    5p",V3(0,-0.236,0.033),V2(0.486,0.066),0x202d36,0)
        label("LAST BOAT  9 PM",V3(0,-0.391,0.033),V2(0.558,0.062),0x8e3723,0)
        part("dartcase",P.cabinet)
        for p in P.lamps {part("greenlamp",P.floor.moved(V3(p.x,2.912,p.y)))}
        t=P.floor
        let brass=rgb(0xba8d53),walnut=rgb(0x492f28)
        let bottle=rgb(0x154744),border=rgb(0xd89851)
        box(V3(5.01,0.005,P.boardZ),V3(3.14,0.009,1.15),bottle,.matte)
        for i:Float in [-1,1] {
            box(V3(5.01,0.011,P.boardZ+0.512*i),V3(3.018,0.003,0.015),border,.matte)
            box(V3(5.01+1.499*i,0.011,P.boardZ),V3(0.017,0.003,1.034),border,.matte)
        }
        box(V3(P.line-0.023,0.016,P.boardZ),V3(0.046,0.032,0.89),brass,.metal)
        box(V3(P.line-0.054,0.014,P.boardZ),V3(0.028,0.028,0.87),walnut,.matte)
        // A shallow shaded strip above the scoring face.
        box(V3(6.46,2.445,P.boardZ),V3(0.428,0.046,0.71),walnut,.matte)
        box(V3(6.257,2.402,P.boardZ),V3(0.042,0.084,0.71),brass,.metal)
        box(V3(6.33,2.409,P.boardZ),V3(0.075,0.021,0.6),rgb(0xffeeb9),.lit)
        t=board
        scoringFace()
        t = .identity
    }

    private func scoringFace() {
        typealias B=Board
        let ivory=rgb(0xe4c18f),ebony=rgb(0x242325)
        let red=rgb(0xbf352f),jade=rgb(0x146746),rim=rgb(0x191f22),silver=rgb(0xadad9e)
        let nz = -t.z
        func point(_ a:Float,_ r:Float,_ z:Float=0)->V3 {
            let q=B.at(a,r)
            return t.at(V3(q.x,q.y,z))
        }
        func arc(_ l:Float,_ r:Float,_ inner:Float,_ outer:Float,_ colour:V3,_ z:Float=0) {
            let p=point(l,inner,z),q=point(l,outer,z),s=point(r,outer,z)
            if inner==0 {tri(p,q,s,colour,.matte,normal:nz)}
            else {quad(p,q,s,point(r,inner,z),colour,.matte,normal:nz)}
        }
        for (i,value) in B.wedges.enumerated() {
            let a=Float(i)*B.sector,even=i.isMultiple(of:2)
            let large=even ? ebony:ivory,small=even ? red:jade
            for j in 0..<4 {
                let first=a+B.sector*(Float(j)/4-0.5)
                let last=first+B.sector/4
                arc(first,last,0,B.bull,red)
                arc(first,last,B.bull,B.outer,jade)
                arc(first,last,B.outer,B.treble,large)
                arc(first,last,B.treble,B.trebleOut,small)
                arc(first,last,B.trebleOut,B.double,large)
                arc(first,last,B.double,B.rim,small)
                arc(first,last,B.rim,B.edge,rim)
                let p=point(first,B.edge),q=point(last,B.edge),inside=t.z*0.047
                quad(p,p+inside,q+inside,q,rim,.rubber,normal:unit((p+q)*0.5-t.p))
                for x in [B.bull,B.outer,B.treble,B.trebleOut,B.double,B.rim] {
                    arc(first,last,x-0.00046,x+0.00046,silver,-0.00062)
                }
            }
            let edge=a-B.sector*0.5
            let r=V3(cos(edge),-sin(edge),0)*0.00051
            let start=B.at(edge,B.outer),end=B.at(edge,B.rim)
            let p=V3(start.x,start.y,-0.00091),q=V3(end.x,end.y,-0.00091)
            quad(t.at(p-r),t.at(q-r),t.at(q+r),t.at(p+r),silver,.metal,normal:nz)
            let n=B.at(a,0.197)
            label(String(value),V3(n.x,n.y,-0.0015),V2(0.046,0.029),0xebe3c9,0,back:true)
        }
    }

    func roomLife(_ s:Run,_ eye:V2) {
        typealias P=OldFerry
        let landlord=P.point(-3.55,-2.94),d=s.pos-landlord
        let turn=clamp(angle(yawOf(d)-P.yaw),-0.92,0.92)*(1-ease(3,7,length(d)))
        let glance=0.169*sin(s.clock*0.91)+turn*0.51
        human(v3(landlord,P.level),P.yaw+turn*0.37,0,0,3,1.041,detail:distance_squared(eye,landlord)<sq(31),
              time:s.clock,glance:glance)
        let boardTurn=yawOf(P.stand-P.isla)
        let look=clamp(angle(yawOf(s.pos-P.isla)-boardTurn),-1.0,1.0)
        let playing=s.darts?.playing==true
        if playing,let leg=s.darts,leg.away {
            let at=P.target.at(V3(-0.072,-P.bull,-2.625))
            human(at,P.yaw+pi/2,0,0,5,1.0,detail:true,time:s.clock,glance:0.033,throwing:leg,isla:true)
            let spectator=P.point(2.97,-2.98)
            human(v3(spectator,P.level),yawOf(P.stand-spectator),0,0,0,1.02,hero:true,time:s.clock,glance:-0.18)
        } else {
            human(v3(P.isla,P.level),boardTurn+0.21*look,0,0,5,0.992,detail:distance_squared(eye,P.isla)<sq(31),
                  time:s.clock,glance:0.611*look+0.07*sin(s.clock*1.7),isla:true)
        }
        let seat=P.point(P.stools[1],P.seatZ)
        human(v3(seat,P.level),P.yaw+pi+0.043,0,0,6,1,detail:distance_squared(eye,seat)<sq(29),time:s.clock,
              glance:-0.54+0.337*sin(s.clock*0.83),perched:true)
        t=P.target
        for i:Float in [-1,1] {
            label(i<0 ? "YOU":"ISLA",V3(i*0.57,0.154,-0.051),V2(0.274,0.059),0xede0aa,0,back:true)
            let match=s.darts
            let solo=match?.practice==true
            let next=i<0 ? match?.player:match?.opponent
            let digits=solo ? (i<0 ? String(match?.visit ?? 0):"–"):String(next ?? 301)
            label(digits,V3(i*0.57,0.024,-0.051),V2(0.31,0.136),0xf1f0e6,0,back:true)
            if let d=match,playing || !d.over {
                let score=i<0 ? d.previous:d.rival
                if score>0 && !(solo && i>0) {
                    label("LAST  "+String(score),V3(i*0.57,-0.134,-0.051),V2(0.298,0.053),0xe5cf92,0,back:true)
                }
            }
        }
        if let d=s.darts,playing,let item=ArtLibrary.shared?["brassdart",0] {
            let ink=ArtPaint(paint:rgb(d.away ? 0x20c5a9:0xf37028))
            for (i,p) in d.marks.enumerated() {
                drawModel(item,d.dartBasis(p,i,1),ink)
            }
            if d.phase == .flight {
                drawModel(item,d.dartBasis(d.landing,d.marks.count,d.elapsed/DartLeg.airTime),ink)
            }
        }
        t = .identity
    }
}

extension DartLeg {
    var handPose:Basis {
        let rest=V3(0.221,1.08,0.386),hold=V3(0.259,1.563,0.196)
        let launch=V3(0.204,1.647,0.395),follow=V3(0.187,1.377,0.653)
        switch phase {
        case .aim:
            let dt=elapsed-windupTime
            let lifted=ease(-0.763,-0.348,dt),power=ease(-0.145,0,dt)
            let p=lerp(lerp(rest,hold,lifted),launch,power)
            return Basis(p,0.031,0.297*lifted-0.154*power)
        case .flight:
            let u=ease(0,0.177,elapsed)
            return Basis(lerp(launch,follow,u))
        default:return Basis(lerp(follow,rest,ease(0.124,0.519,elapsed)))
        }
    }

    // Interpolate in the board's frame. The derivative sets the nose
    // angle in flight, then the tip sinks 13 mm into the cork.
    func dartBasis(_ point:V2,_ index:Int,_ u:Float)->Basis {
        let start=V3(0.132,-0.083,-2.171),hit=V3(point.x,point.y,0.013)
        let gravity=4.905*Self.airTime*Self.airTime
        let tangent=hit-start+up*(gravity*(1-2*u))
        let centre=lerp(start,hit,u)+up*(gravity*u*(1-u))
        // Separate the flights when two darts land in the same bed.
        let roll=Float(index)*1.359+u*1.943
        let yaw=yawOf(xz(tangent))+Float(index-1)*0.177*u*u
        let pitch=atan2(tangent.y,length(xz(tangent)))-0.113*u*u
        return OldFerry.target.moved(centre,yaw,pitch,roll)
    }
}
