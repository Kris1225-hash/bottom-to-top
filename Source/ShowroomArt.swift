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
        let actors=g.showroomActors
        // The return card belongs in the window only when the booth
        // is empty. Reg's cap must read clearly from the driver's seat.
        let gate=MultiStorey.at(11.6,28.2)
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
        for actor in actors {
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
