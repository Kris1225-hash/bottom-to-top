import Foundation
import simd

enum ShowroomRole:String,CaseIterable {
    case comfort,reg,imogen
    var portrait:Portrait {
        switch self {case .comfort:return .comfort;case .reg:return .reg;case .imogen:return .imogen}
    }
    var build:V3 {
        switch self {
        case .comfort:return V3(1.081,1.04,1.07)
        case .reg:return V3(0.959,1.045,0.977)
        case .imogen:return V3(0.928,0.936,0.92)
        }
    }
    var seed:Int {self == .comfort ? 18:self == .reg ? 33:24}
}

struct ShowroomActor {
    let role:ShowroomRole
    var at:V3
    var yaw:Float
    var attention:Float=1
    var pace:Float=0
    var phase:Float=0
    var seated=false
    var root:Basis {Basis(at,yaw).scaled(role.build)}

    func face(_ p:V2)->Float {
        let turn=angle(yawOf(p-xz(at))-yaw)
        let a=1-ease(0.49*pi,0.85*pi,abs(turn))
        return a*clamp(turn,-1.04,1.04)*attention*(1-ease(2.18,7.39,distance(p,xz(at))))
    }
}

extension Mesh {
    func showroomPeople(_ g:Game,_ cam:Viewpoint) {
        let s=g.visible
        guard MultiStorey.near(xz(cam.eye),390) else {return}
        let before=t
        defer {t=before}
        if distance_squared(ComfortZone.centre,xz(cam.eye))<sq(185) {
            t=Basis(v3(ComfortZone.centre,ComfortZone.level))
            let board=s.demoBook?.deal == .pitch ? "31 LEFT":"ONLY 2 LEFT"
            label(board,V3(0,3.9,-14.621),V2(7.5,0.771),0xffdb55,0,back:true,highway:true)
            t=before
        }
        if distance_squared(ComfortZone.desk.p,xz(cam.eye))<sq(27) {
            if s.seatedAtDesk,let game=s.demo?.mugs {dealKeys(game,s.clock)}
            else {
                let room=Basis(v3(ComfortZone.office.p,ComfortZone.level),pi)
                if let cups=ArtLibrary.shared?["zonecup",0] {
                    for i in -1...1 {
                        drawModel(cups,room.moved(V3(Float(i)*0.501,0.779,1.231),0.5*Float(i)),ArtPaint())
                    }
                }
                if let key=ArtLibrary.shared?["plipper",0] {
                    drawModel(key,room.moved(V3(0.459,0.779,1.016)),ArtPaint())
                }
            }
        }
        let actors=g.showroomActors
        // The return card belongs in the window only when the booth
        // is empty. Reg's cap must read clearly from the driver's seat.
        let gate=MultiStorey.at(11.6,28.2)
        if distance_squared(gate,xz(cam.eye))<sq(27),let tin=ArtLibrary.shared?["logtin",0] {
            let chest=Basis(v3(gate,MultiStorey.datum)).moved(V3(-1.54,0.9675,0.132),-pi/2-0.12)
            let open=s.demoPage == .ledger || s.demo?.stoleTin==true
            for part in tin.parts {
                let lift:Float=part.name=="lid" && open ? pi*0.583:0
                drawPart(part,chest.moved(part.pivot,0,lift),ArtPaint())
            }
            if open && s.demo?.stoleTin != true {
                t=chest.moved(V3(0,0.049,0.011),-0.21)
                box(.zero,V3(0.145,0.037,0.074),rgb(0xc49fbb))
                box(V3(0,0.019,0),V3(0.061,0.002,0.077),rgb(0xe8e1be))
                cylinder(V3(0.092,0.005,0),0.019,0.019,rgb(0xeeaa4a),12,.metal)
                t=before
            }
        }
        if distance_squared(gate,xz(cam.eye))<sq(51) &&
            !actors.contains(where:{$0.role == .reg && distance_squared(gate,xz($0.at))<sq(2.25)}) {
            t=Basis(v3(gate,MultiStorey.datum)).moved(V3(-1.718,1.826,0.008),-pi/2)
            box(.zero,V3(1.003,0.308,0.022),rgb(0xebe9d2))
            label("BACK BY SIX",V3(0,0,0.021),V2(0.932,0.183),0x142a36,0xebe9d2)
            for x:Float in [-0.386,0.386] {
                beam(V3(x,0.146,0),V3(x,0.583,0),0.014,rgb(0x142a36))
            }
            t=before
        }
        for actor in actors where !(s.seatedAtDesk && actor.role == .comfort) {
            let d=distance_squared(actor.at,cam.eye)
            guard d<sq(65),d>0.012,let body=ArtLibrary.shared?[actor.role.rawValue,d<sq(17.4) ? 0:1] else {continue}
            let glance=actor.face(s.pos)
            let fraction:Float=actor.role == .comfort ? 0.43:actor.role == .reg ? 0.338:0.191
            let root=Basis(actor.at,actor.yaw+glance*fraction).scaled(actor.role.build)
            let move=actor.pace>0 ? actor.phase:s.clock*(actor.role == .reg ? 0.83:1.08)
            pose(body,root,move,actor.pace,0,ArtPaint(),s.clock,glance*(1-fraction),
                 nil,nil,actor.seated,nil,actor.role.portrait,actor.role.seed)
        }
    }
}

extension Game {
    var showroomActors:[ShowroomActor] {
        let m=MultiStorey.self
        let s=visible,near=s.pos
        var reg=ShowroomActor(role:.reg,at:v3(m.at(10.286,28.69),m.datum+0.01),yaw:-1.985)
        var comfort=ShowroomActor(role:.comfort,at:v3(ComfortZone.host,ComfortZone.level+0.01),yaw:pi-0.225)
        var last=ShowroomActor(role:.imogen,at:v3(ComfortZone.reveal,m.level(2)+0.008),yaw:pi-0.315)
        let seatNow=s.visitor?.chair == .byBooth || (s.demo==nil && s.demoBook?.chair==true)
        if seatNow {
            let chair=VisitorPass.chairByBooth
            reg.at=v3(chair,m.datum+0.467)
            reg.yaw = -0.63;reg.seated=true
        }
        if let d=s.demo {
            if d.stage == .choice || d.stage == .settle || d.stage == .getaway {
                let dock=ComfortZone.handover+V2(-2.73,1.3)
                reg.at=v3(dock,catalog.contactY(dock)+0.008)
                reg.seated=false;reg.yaw=pi/2
                let pitch=ComfortZone.delivery+V2(2.94,-0.58)
                comfort.at=v3(pitch,catalog.contactY(pitch)+0.008)
                comfort.yaw = -pi/2
            }
            if d.stage == .settle && d.deal == .pitch && d.passenger {
                last.at=comfort.at+V3(0.12,0,1.28);last.yaw = -2.36
                last.attention=0.14;comfort.attention=0.18
                comfort.yaw+=0.39+0.19*sin(d.age*1.44)
            } else if d.stage == .settle && d.deal == .marina && d.passenger {
                last.at=reg.at+V3(-0.08,0,-1.26);last.yaw=0.78
                last.attention=0.14;reg.attention=0.23
                reg.yaw+=0.48+0.14*sin(d.age*1.37)
            } else if d.passenger || (d.letOut && d.riding>0) {
                return [reg,comfort]
            } else if let contact=d.lastKerb,d.stage == .descent {
                last.at=v3(contact,m.datum+0.008);last.yaw=pi*0.68
            } else if d.route == .roll || d.taking != nil {
                let contact=ComfortZone.collector+V2(2.62,0)
                last.at=v3(contact,catalog.contactY(contact)+0.008);last.yaw = -pi/2
            } else if d.route == .show && d.taking==nil {
                let car=ComfortZone.readyCars[1]
                let wait=Basis(v3(car.p,m.level(2)),car.yaw).at(v3(Pillion.wait(.cairn),0))
                let u=ease(0,1.05,d.age)
                last.at=lerp(last.at,wait,u)
                last.pace=sin(pi*u)*2;last.phase=d.age*11
                last.yaw=angle(-1.79+1.07*u)
            }
            if !s.motoring && s.storey == .deck(2) && d.route == .direct {
                if distance_squared(near,xz(last.at))<sq(5.8) {
                    last.yaw=yawOf(near-xz(last.at))
                }
            }
        }
        return [reg,comfort,last]
    }
}
// Painted boards use the same retroreflective letters as the road signs.
// The pitch is one static tile. Stock, sellers and the keys stay independent.
extension Mesh {
    func comfortZone(_ lod:Int) {
        typealias Z=ComfortZone
        let old=t
        defer {t=old}
        let pitch=Basis(v3(Z.centre,Z.level))
        let room=Basis(v3(Z.office.p,Z.level),pi)
        let teal=rgb(0x16616a),blue=rgb(0x102f36),ivory=rgb(0xfff5d1)
        let white=rgb(0xe5ebde),gold=rgb(0xffbc39),iron=rgb(0x545556)
        let road=rgb(0x595656),stripe=rgb(0xf4dc8b)
        let fine=lod==0
        func model(_ name:String,_ root:Basis) {
            if let part=ArtLibrary.shared?[name,lod] {drawModel(part,root,ArtPaint())}
        }
        t=pitch
        box(V3(0,-0.122,0),V3(40,0.229,30),road,.road,base:false)
        panel(V3(-4.3,0.125,-23.8),V3(-4.3,-0.0075,-15),V3(4.3,-0.0075,-15),V3(4.3,0.125,-23.8),road,.road)
        for dir:Float in [-1,1] {
            let edge=dir*19.764,post=dir*4.581
            box(V3(post,2.238,-14.52),V3(0.202,4.61,0.202),teal,.paint)
            box(V3(post,0.417,-14.52),V3(0.216,0.839,0.216),gold,.paint)
            box(V3(edge,0.257,0),V3(0.227,0.65,29.5),teal,.stone)
            box(V3(dir*12.15,0.236,-14.814),V3(15.37,0.597,0.227),ivory,.stone)
            if lod>1 {continue}
            for y:Float in [0.811,0.943] {
                box(V3(edge,y,0),V3(0.091,0.076,29.48),white,.metal)
            }
            box(V3(dir*12.15,0.572,-14.814),V3(15.59,0.102,0.248),teal,.paint)
            for z in -4...4 {
                let zz=Float(z)*3.653
                box(V3(edge,0.732,zz),V3(0.103,0.54,0.103),iron,.metal)
                if z==4 || z == -4 || z==0 {
                    box(V3(edge,2.447,zz),V3(0.113,3.95,0.113),teal,.paint)
                    let at=V3(edge-dir*0.319,4.379,zz)
                    box(at,V3(0.751,0.16,0.332),iron,.metal)
                    box(at-up*0.099,V3(0.603,0.049,0.291),ivory,.lightbox)
                    lamps.append(t.at(at-up*0.234))
                }
            }
            for i in 0..<7 {
                let z=Float(i)*4.11-12.996
                box(V3(dir*16.28,0.001,z),V3(5.55,0.009,0.089),white,.mark,base:false)
            }
            for z:Float in [-8.1,-2.28,-0.489,5.12] {
                box(V3(dir*8.53,0.002,z),V3(3.895,0.008,0.078),stripe,.mark,base:false)
            }
            for x:Float in [6.631,10.429] {
                for z:Float in [-5.19,2.315] {
                    box(V3(dir*x,0.002,z),V3(0.095,0.008,5.70),stripe,.mark,base:false)
                }
            }
            box(V3(dir*3.06,0.062,-19.26),V3(0.16,0.024,0.85),white,.mark,base:false)
            let canopy=V3(post,4.146,-14.217)
            box(canopy,V3(0.313,0.207,0.521),iron,.metal)
            box(canopy-up*0.118,V3(0.259,0.054,0.494),ivory,.lightbox)
            lamps.append(t.at(canopy-up*0.276))
            // Two sags of old PVC bunting. Never lower than 3.1 m.
            let rope=[blue,teal,gold,ivory,teal,rgb(0xe75b29)]
            for run in 0..<2 {
                let a=run==0 ? V3(post,4.50,-14.52):V3(edge,4.21,0)
                let b=run==0 ? V3(edge,4.21,0):V3(dir*5.4,3.055,13.14)
                func cord(_ u:Float)->V3 {lerp(a,b,u)-up*(4*u*(1-u)*(run==0 ? 0.73:0.36))}
                let n=run==0 ? 34:31
                for i in 0..<n {
                    let u=Float(i)/Float(n),v=Float(i+1)/Float(n)
                    let s=cord(u),e=cord(v)
                    if fine {beam(s,e,0.012,ivory)}
                    let q=lerp(s,e,0.31)-up*0.384+V3(0.015*dir,0,0.092+0.09*sin(Float(i*13)))
                    tri(t.at(lerp(s,e,0.061)),t.at(lerp(s,e,0.80)),t.at(q),rope[(i+run+1)%6],.paint)
                }
            }
        }
        box(V3(0,0.743,14.746),V3(39.68,1.743,0.223),rgb(0x775e4d),.stone)
        box(V3(0,1.615,14.746),V3(39.72,0.09,0.263),teal,.metal)
        box(V3(0,3.895,-14.52),V3(9.316,0.911,0.174),blue,.paint)
        box(V3(0,4.39,-14.52),V3(9.316,0.09,0.25),gold,.lightbox)
        label("YOU ARE NOW LEAVING THE COMFORT ZONE",V3(0,3.9,-14.414),V2(8.681,0.497),0xffe7ae,0,highway:true)
        t=room
        model("comfortzone",room)
        label("COMFORT ZONE",V3(0,3.603,3.548),V2(8.419,0.794),0xfff1b7,0,highway:true)
        guard lod<2 else {return}
        for x:Float in [-2.50,2.50] {
            box(V3(x,2.828,0),V3(1.493,0.045,0.142),x>0 ? ivory:white,.lightbox)
            lamps.append(t.at(V3(x,2.486,3.58)))
            box(V3(x,2.632,3.58),V3(1.2,0.068,0.107),ivory,.lightbox)
            box(V3(x,2.965,3.44),V3(3.84,0.059,0.139),rgb(0x3ad8cb),.neon)
        }
        box(V3(0,0.008,3.909),V3(2.498,0.024,1.233),teal,.rubber)
        for i in -8...8 {
            box(V3(Float(i)*0.133,0.023,3.909),V3(0.043,0.007,1.06),blue,.rubber,base:false)
        }
        model("salesdesk",Basis(v3(Z.desk.p,Z.level+0.003),pi))
        model("clubchair",Basis(v3(Z.chair,Z.level+0.003),pi+0.34))
        box(V3(1.68,1.8,-3.081),V3(1.272,1.427,0.048),blue,.metal)
        box(V3(1.68,1.8,-3.055),V3(1.194,1.341,0.019),teal,.paint)
        box(V3(1.68,1.582,-3.042),V3(1.193,0.023,0.011),gold,.paint)
        label("CAIRN",V3(1.68,2.196,-3.032),V2(1.048,0.306),0xffecad,0,highway:true)
        label("SIX",V3(1.68,1.38,-3.032),V2(0.516,0.204),0xffecad,0,highway:true)
        let body=[V2(0.514,0),V2(0.453,0.08),V2(0.301,0.106),V2(0.146,0.204),V2(-0.182,0.20),V2(-0.319,0.113),V2(-0.487,0.115),V2(-0.512,0)]
        func face(_ v:V2)->V3 {t.at(V3(1.68+v.x,1.698+v.y,-3.038))}
        for i in 2..<body.count {tri(face(body[0]),face(body[i-1]),face(body[i]),gold,.paint)}
        for x:Float in [1.366,1.99] {
            box(V3(x,1.694,-3.034),V3(0.107,0.127,0.018),blue,.rubber)
            box(V3(x,1.694,-3.018),V3(0.066,0.066,0.017),white,.metal)
        }
        if fine {
            label("FINANCE",V3(0,0.464,1.572),V2(1.41,0.211),0x155e66,0xfff1ba,highway:true)
            box(V3(-3.58,1.149,-3.087),V3(1.56,0.306,0.058),teal,.paint)
            label("HAVE A SEAT",V3(-3.58,1.149,-3.04),V2(1.39,0.23),0x31424b,0xf1e0b1,highway:true)
        }
    }
}

extension Mesh {
    /// A passage in a 1980s office block. West is the shop front. In the
    /// passage coordinates, +Z is across the V8 back to the car park.
    func codShop(_ lod:Int) {
        typealias P=CodShop
        let old=t
        defer {t=old}
        let white=rgb(0xe6e3cf),brick=rgb(0x965240),ox=rgb(0x5d3b33),metal=rgb(0x363539)
        let navy=rgb(0x142f42),red=rgb(0xe54d32),ice=rgb(0xe2f2df),butter=rgb(0xffc540)
        let light=rgb(0xffc98e),glass=rgb(0x314852)
        let body=Basis(v3(P.site,P.floor),-pi/2)
        let shop=Basis(v3(P.south.p,P.floor),-pi/2)
        let passage=Basis(V3(P.site.x,P.floor,P.opening),-pi/2)
        let top=P.soffit-P.floor
        let ground=rgb(0x686565)
        t = .identity
        let cuts:[Float]=[5867.73,5881.80,5891,5914]
        for (x,y) in zip(cuts,cuts.dropFirst()) {
            let a=P.height(x)+0.012,b=P.height(y)+0.012,z:Float=x>=5891 ? 8551.037:8541.91
            let paving=x>=5891
            quad(V3(x,a,z),V3(x,a,8563.27),V3(y,b,8563.27),V3(y,b,z),ground,paving ? .paving:.road)
            if lod<2 {
                for v in [P.lo+0.277,P.hi-0.277] {
                    quad(V3(x,a+0.011,v),V3(x,a+0.011,v+0.122),V3(y,b+0.011,v+0.122),V3(y,b+0.011,v),butter,.mark)
                }
                for j in 0..<3 {
                    let c=x+Float(j+1)*(y-x)*0.25
                    beam(V3(c-0.81,P.height(c-0.81)+0.021,P.opening),V3(c+0.81,P.height(c+0.81)+0.021,P.opening),0.129,white,.mark,0.014)
                }
            }
        }
        t=body
        box(V3(0,top+2.934,0),V3(20.88,5.868,16.471),brick,.redBrick)
        box(V3(0,10.336,0),V3(21.23,0.262,16.887),ox,.metal)
        box(V3(0,top+0.21,0),V3(21.17,0.421,16.779),rgb(0xbba99a),.stone)
        for f:Float in [-1,1] {
            for y:Float in [6.047,8.89] {
                box(V3(0,y,8.25*f),V3(19.611,1.555,0.126),glass,.office)
                box(V3(10.45*f,y,0),V3(0.126,1.555,15.255),glass,.office)
                if lod>0 {continue}
                box(V3(0,y-0.839,8.29*f),V3(19.807,0.148,0.25),white,.metal)
                box(V3(10.49*f,y-0.839,0),V3(0.25,0.148,15.385),white,.metal)
                for i in -8...8 {
                    let x=Float(i)*1.213
                    box(V3(x,y,8.336*f),V3(i%4==0 ? 0.162:0.064,1.584,0.094),navy,.metal)
                    if abs(i)<7 {box(V3(10.52*f,y,x*1.03),V3(0.088,1.55,0.085),navy,.metal)}
                }
            }
        }
        t=Basis(v3(P.pier.p,P.floor),-pi/2)
        box(V3(0,2.063,0),V3(1.171,4.722,16.474),brick,.redBrick)
        t=shop
        box(V3(0,2.062,-0.075),V3(9.264,4.739,16.31),brick,.redBrick)
        box(V3(0,2.353,8.194),V3(8.88,3.951,0.173),navy,.metal)
        box(V3(0,1.794,8.29),V3(8.29,1.542,0.128),light,.lightbox)
        box(V3(0,0.95,8.425),V3(8.534,0.178,0.465),white,.metal)
        box(V3(0,3.51,8.52),V3(9.285,1.231,0.913),red,.paint)
        box(V3(0,2.842,8.548),V3(9.32,0.096,0.946),white,.lightbox)
        label("COD SHOP",V3(0,3.515,8.992),V2(6.642,0.972),0xffefca,0,highway:true)
        if lod<2 {
            for x:Float in [-4.18,-2.17,-0.93,2.632,4.18] {
                box(V3(x,1.795,8.42),V3(0.103,1.57,0.126),navy,.metal)
            }
            box(V3(-1.531,1.426,8.454),V3(1.147,2.732,0.116),glass,.window)
            box(V3(-1.181,1.073,8.537),V3(0.068,0.421,0.109),white,.metal)
            box(V3(0.84,1.745,8.431),V3(3.458,1.354,0.071),rgb(0x756452),.office)
            for x:Float in [-3.18,3.397] {
                box(V3(x,1.774,8.429),V3(1.312,0.939,0.078),white,.paint)
                label(x>0 ? "FISH":"CHIPS",V3(x,1.994,8.479),V2(1.002,0.25),0xb13c31,0)
                label(x>0 ? "6.20":"3.00",V3(x,1.602,8.479),V2(0.877,0.275),0x163345,0)
                lamps.append(t.at(V3(x,2.687,8.839)))
            }
            box(V3(0.83,2.321,8.498),V3(3.449,0.167,0.144),ice,.lightbox)
            box(V3(2.023,1.266,8.489),V3(0.875,0.32,0.073),navy,.paint)
            label("OPEN",V3(2.023,1.257,8.54),V2(0.792,0.228),0xffbe46,0)
            if lod==0,let chips=ArtLibrary.shared?["codcone",0] {
                for i in 0...2 {
                    let p=V3(0.632+Float(i)*0.184,1.036,8.541)
                    cylinder(p+up*0.034,0.046,0.068,navy,8,.metal,top:0.035)
                    drawModel(chips,t.moved(p,Float(i)*1.673),ArtPaint())
                }
            }
            for i in 0..<5 {
                let x=Float(i)*0.198-0.696
                cylinder(V3(x,1.157,8.48),0.064,0.251,i%2==0 ? red:white,8,.paint,top:0.047)
                cylinder(V3(x,1.31,8.48),0.03,0.091,white,7,.matte,top:0.018)
            }
        }
        t=passage
        for f:Float in [-1,1] {
            box(V3(0,4.685,f*8.396),V3(10.45,0.494,0.083),navy,.metal)
            label("SERVICE ACCESS     4.2 m",V3(0,4.683,f*8.455),V2(7.24,0.429),0xf7e2aa,0,back:f<0,highway:true)
        }
        guard lod<2 else {return}
        for sign:Float in [-1,1] {
            box(V3(sign*5.201,1.89,0),V3(0.078,3.82,16.38),white,.stone)
            box(V3(sign*5.15,1.297,0),V3(0.045,0.331,16.38),red,.paint)
            box(V3(sign*5.14,0.52,0),V3(0.066,0.631,16.38),navy,.paint)
            for f:Float in [-1,1] {
                box(V3(sign*5.309,1.81,f*8.246),V3(0.268,3.137,0.113),butter,.paint)
                for i in 0..<6 {
                    box(V3(sign*5.309,0.61+Float(i)*0.487,f*8.31),V3(0.272,0.207,0.044),metal,.paint)
                }
            }
            box(V3(sign*4.66,top-0.127,0),V3(0.147,0.154,16.42),metal,.metal)
        }
        for z:Float in [-5.86,0,5.86] {
            box(V3(0,top-0.039,z),V3(3.402,0.095,0.351),navy,.metal)
            box(V3(0,top-0.102,z),V3(3.24,0.051,0.295),ice,.lightbox)
        }
    }
}

// The same fob sits by the finance cards and under the cups. It is modelled
// open, so isolate the three materials that turn around the two hinge points.
// Each shell keeps its own colour after the reveal, even under sodium light.
enum FoldingKey {
    static let components:[ArtPart] = {
        guard let mesh=ArtLibrary.shared?["plipper",0],let body=mesh.parts.first else {return []}
        var ring=[ArtBatch](),brass=[ArtBatch](),plastic=[ArtBatch]()
        for piece in body.pieces {
            if piece.color==rgb(0xb9c1c2) {ring.append(piece)}
            else if piece.color==rgb(0xc79c43) || piece.color==rgb(0xa57e30) {brass.append(piece)}
            else {plastic.append(piece)}
        }
        var result=[ArtPart(name:"ring",pivot:.zero,pieces:ring),ArtPart(name:"brass",pivot:.zero,pieces:brass)]
        for (bright,dark) in [(0xffb61e,0x9d4f0b),(0x99573b,0x3c241b),(0x14807f,0x0c5557)] {
            let pieces=plastic.map { piece in
                let color=piece.color==rgb(0x14807f) ? rgb(bright):piece.color==rgb(0x0c5557) ? rgb(dark):piece.color
                return ArtBatch(channel:piece.channel,material:piece.material,color:color,faces:piece.faces)
            }
            result.append(ArtPart(name:"fob",pivot:.zero,pieces:pieces))
        }
        return result
    }()
}

extension Mesh {
    func dealKeys(_ game:MugGame,_ clock:Float) {
        guard let body=ArtLibrary.shared?["comfort",0],let china=ArtLibrary.shared?["zonecup",0] else {return}
        let root=Basis(v3(ComfortZone.desk.p,ComfortZone.level),pi)
        let motion=MugMotion.frame(game),paint=ArtPaint()
        for part in body.parts {
            guard let joint=motion[part.name] else {continue}
            let basis=root.applied(to:joint)
            if part.name=="head" {drawHead(part,basis,paint,.comfort,18,clock)}
            else {drawPart(part,basis,paint)}
        }
        let pieces=FoldingKey.components
        for i in 0..<3 {
            drawModel(china,root.applied(to:motion.mugs[i]),paint)
            let key=motion.keys[i]
            if !key.covered && pieces.count==5 {
                drawPart(pieces[2+key.loan],root.applied(to:key.fob),paint)
                drawPart(pieces[0],root.applied(to:key.ring),paint)
                drawPart(pieces[1],root.applied(to:key.brass),paint)
            }
        }
    }
}
