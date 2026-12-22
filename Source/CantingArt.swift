import Foundation
import simd

extension TileBuilder {
    /// The two long decks run to the outside corners. The end walls
    /// between them stop at the waterline of the other two walls.
    func cantingQuay() {
        let home=Canting.centre
        if tile==Tile(home) {
            mesh.t=Basis(v3(home,Canting.deck))
            mesh.quayPool()
        }
        for s:Float in [-1,1] {
            let along=V2(0,s*26),end=V2(s*75,0)
            if tile==Tile(home+along) {mesh.gravingDock(along,87,10)}
            if tile==Tile(home+end) {mesh.gravingDock(end,26,12)}
        }
        for q in Canting.lofts where tile==Tile(home+q) {
            mesh.doocot(q)
        }
        func fitting(_ name:String,_ sites:[V2]) {
            guard let model=ArtLibrary.shared?[name,lod] else {return}
            for q in sites where tile==Tile(home+q) {
                let frame=Basis(v3(home+q,Canting.deck),Canting.inward(q))
                mesh.drawModel(model,frame,ArtPaint())
            }
        }
        fitting("swivel",Canting.rollers)
        fitting("clydebollard",Canting.smallPosts)
        fitting("quayladder",Canting.cleats)
        for q in Canting.watch where tile==Tile(home+q) {
            mesh.t=Basis(v3(home+q,Canting.deck),Canting.inward(q))
            mesh.quayWatch()
        }
        mesh.t = .identity
    }
}

extension Mesh {
    /// Vary the depth mask along the masonry. The water shader perturbs
    /// its normals for the environment and the ray-traced reflection.
    func quayPool() {
        let xs:[Float]=[-75,-72,-67,0,67,72,75]
        let zs:[Float]=[-26,-23,-19,0,19,23,26]
        func point(_ i:Int,_ j:Int)->Vertex {
            let x=xs[i],z=zs[j]
            let bank=min(75-abs(x),26-abs(z))
            let c=V3(0.09+0.088*sat(1-bank/4),0.37*sat(1-bank/4),0.28*sat(1-bank/7))
            return Vertex(t.at(V3(x,-2.4,z)),up,c,Paint.water.rawValue)
        }
        for j in 1..<zs.count {
            for i in 1..<xs.count {
                let a=point(i-1,j-1),b=point(i-1,j),c=point(i,j),d=point(i,j-1)
                v.append(a);v.append(b);v.append(c)
                v.append(a);v.append(c);v.append(d)
            }
        }
    }

    func gravingDock(_ edge:V2,_ radius:Float,_ width:Float) {
        let root=Basis(v3(Canting.centre+edge,Canting.deck),Canting.inward(edge))
        t=root
        let length=radius*2,granite=rgb(0x8b8980),gunmetal=rgb(0x374043)
        let down=rgb(0x374a44),biscuit=rgb(0xeee3ba),slate=rgb(0x6a706e)
        box(V3(0,-3.65,-width/2),V3(length,7.22,width),slate,.quayStone)
        box(V3(0,-0.045,-width/2),V3(length,0.09,width),granite,.millFloor,base:false)
        // Two wet lines, a rusty wall band, a granite cap and a drainage slot.
        box(V3(0,-2.48,0.015),V3(length,1.27,0.04),down,.quayStone)
        box(V3(0,-1.81,0.012),V3(length,0.075,0.037),rgb(0x5a483c),.stone)
        box(V3(0,-0.158,-0.27),V3(length,0.38,0.69),granite,.quayStone)
        box(V3(0,0.011,-1.08),V3(length,0.026,0.91),rgb(0x8e8c7c),.paving)
        if lod>1 {return}
        let n=Int(length/2)
        for i in 0..<n {
            let x=Float(i)*2-radius+1
            box(V3(x,0.039,-0.247),V3(1.966,0.037,0.624),granite*(i%2==0 ? 1.12:0.92),.quayStone)
            if i%2==0 {box(V3(x,0.061,-0.10),V3(1.89,0.014,0.194),i%4==2 ? biscuit:rgb(0xeeb348),.mark)}
            if i%3==1 && lod==0 {
                box(V3(x,-0.63,0.052),V3(0.28,0.21,0.146),gunmetal,.metal)
                for a in -1...1 {box(V3(x+Float(a)*0.082,-0.64,0.129),V3(0.035,0.182,0.025),slate,.metal)}
            }
            if i%5==1 && abs(x)>3.3 {
                // Fenders stand clear of both paintwork and ladders.
                let p=xz(root.at(V3(x,0,0)))-Canting.centre
                if Canting.cleats.contains(where:{distance_squared(p,$0)<2}) {continue}
                box(V3(x,-1.389,0.186),V3(0.38,2.672,0.30),rgb(0x45382c),.gravel)
                for y:Float in [-0.485,-1.771] {box(V3(x,y,0.23),V3(0.423,0.124,0.29),gunmetal,.metal)}
            }
        }
        for line:Float in [0,1] {
            // Crane rails, sunk flush with the setts.
            let z = -width+2.39+line*2.44
            box(V3(0,0.008,z),V3(length,0.019,0.24),gunmetal,.rubber)
            box(V3(0,0.021,z),V3(length,0.014,0.103),rgb(0x8a7362),.metal)
        }
        if lod==0 {
            for i in 0..<n where i%4==2 {
                let x=Float(i)*2-radius+1
                box(V3(x,0.009,-1.97),V3(1.19,0.021,0.54),rgb(0x4a4a41),.metal)
                for k in -4...4 {box(V3(x+Float(k)*0.117,0.027,-1.976),V3(0.05,0.021,0.511),slate,.metal)}
            }
        }
    }
    func quayWatch() {
        let paint=rgb(0x24423f),lamp=rgb(0xffe8b3),steel=rgb(0x454b44)
        cylinder(V3(0,0.31,0),0.187,0.62,paint,lod==0 ? 9:6,.paint,top:0.148)
        cylinder(V3(0,3.3695,0),0.113,5.511,steel,lod==0 ? 9:6,.metal,top:0.06)
        box(V3(0,6.1,0.26),V3(0.094,0.118,0.68),steel,.metal)
        box(V3(0,6.169,0.575),V3(0.813,0.233,0.429),paint,.paint)
        box(V3(0,6.035,0.595),V3(0.717,0.092,0.376),lamp,.lamp)
        if lod<2 {
            lamps.append(t.at(V3(0,5.888,0.705)))
            cylinder(V3(0,0.76,0),0.123,0.28,rgb(0xd59523),7,.paint)
            beam(V3(0,5.41,0),V3(0,6.097,0.462),0.05,steel,.metal)
        }
    }
    func doocot(_ offset:V2) {
        guard let house=ArtLibrary.shared?["doohoose",lod] else {return}
        let home=offset.y<0
        let root=Basis(v3(Canting.centre+offset,Canting.deck),Canting.inward(offset))
        var p=ArtPaint()
        p.paint=rgb(home ? 0x155d61:0x92342a)
        p.accent=rgb(home ? 0xffad37:0x3e899a)
        p.door=rgb(home ? 0xb84930:0x235451)
        p.trim=rgb(home ? 0xf0ddc4:0xd9d7bd)
        drawModel(house,root,p)
        t=root
        // The quay lanterns are out of reach of both landing boards.
        // A hood above each hatch puts a warm pool down onto the shelf.
        let hood=V3(0,3.607,1.405),bulb=hood-up*0.082
        box(hood,V3(0.207,0.122,0.149),rgb(0x263331),.paint)
        box(bulb,V3(0.147,0.047,0.095),rgb(0xffdd9f),.lamp)
        if lod<2 {
            beam(V3(0,3.637,1.228),hood,0.037,rgb(0x344743),.metal)
            lamps.append(root.at(bulb-up*0.026))
            label(home ? "SOUTH ST":"NORTH ST",V3(-0.98,1.78,1.214),V2(0.753,0.117),0x1e2a29)
            // The clerk's board and a chalk toe line face the approach
            // from the street. The birds land on the far side.
            t=root.moved(.zero,pi)
            box(V3(-1.13,1.64,1.218),V3(1.51,0.59,0.10),rgb(0x95602f),.metal)
            box(V3(-1.13,1.64,1.278),V3(1.461,0.529,0.032),rgb(0x173936),.paint)
            label(home ? "FLYING A DOO":"TAM'S LOFT",V3(-1.13,1.713,1.304),V2(1.31,0.221),0xffe3a2)
            label(home ? "SENGA   /   SOUTH":"RING OFFICE",V3(-1.13,1.507,1.304),V2(0.869,0.109),0xaedaca)
            let chalk=rgb(0xe2dbc8)
            for s:Float in [-1,1] {
                box(V3(0.413*s,0.009,2.29),V3(0.44,0.016,0.049),chalk,.mark)
                box(V3(0.612*s,0.009,2.143),V3(0.044,0.016,0.211),chalk,.mark)
            }
            t=root
        }
    }

    func dancingBelle(_ s:Run,_ view:V3,_ panes:Mesh?=nil) {
        let eye=xz(view),clock=s.clock
        let p=Canting.centre+Canting.berth
        let d=distance_squared(p,eye)
        guard d<sq(328) else {return}
        let level=d<sq(56) ? 0:d<sq(153) ? 1:2
        guard let model=ArtLibrary.shared?["puffer",level] else {return}
        let heave=0.04*sin(clock*1.51)+0.012*sin(clock*2.52)
        let bob=Basis(v3(p,Canting.water+heave),0.0023*sin(clock*0.4),
                      0.0031*cos(clock*1.028),0.016*sin(clock*1.913))
        let old=t
        defer {t=old}
        if let stock=SlipwayStock.boats[level] {
            slipwayBoat(stock,bob,view,SlipwayScenery(s),clock,panes)
        } else {
            drawModel(model,bob,ArtPaint())
        }
        if level>=2 {return}
        t = .identity
        for s:Float in [1,-1] {
            let from=bob.at(V3(2.25,1.99,s*7.36)),to=Canting.q(76.08,0.56,s*20-0.1)
            let count=level==0 ? 9:4
            var last=from
            for i in 1...count {
                let u=Float(i)/Float(count)
                let q=lerp(from,to,u)-up*(1.07*u*(1-u))
                beam(last,q,0.074,rgb(0xb99e70),.matte)
                last=q
            }
        }
        if level==0 {
            for s:Float in [1,-1] {
                t=bob.moved(V3(2.527*s,1.885,5.409),1.4848*s)
                label("DANCING BELLE",.zero,V2(1.71,0.162),0xfceace)
            }
            t=bob.moved(V3(0,1.965,-10.176),pi)
            label("DANCING BELLE",.zero,V2(1.47,0.147),0xfceace)
        }
    }
}
