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
        part("dartcase",P.cabinet)
        for p in P.lamps {part("greenlamp",P.floor.moved(V3(p.x,2.912,p.y)))}
        t=P.floor
        let brass=rgb(0xba8d53),walnut=rgb(0x492f28)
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
        t=P.target
        for i:Float in [-1,1] {
            label(i<0 ? "YOU":"ISLA",V3(i*0.57,0.154,-0.051),V2(0.274,0.059),0xede0aa,0,back:true)
            label("301",V3(i*0.57,0.024,-0.051),V2(0.31,0.136),0xf1f0e6,0,back:true)
        }
        t = .identity
    }
}
