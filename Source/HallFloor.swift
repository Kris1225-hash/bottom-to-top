import Foundation
import simd

/// One per renderer. No floor or character poses are carried by streamed
/// map meshes. A road-book reload picks up the bar currently being heard.
final class HallFloor {
    private var scene:UInt?
    private var clock:Float=0
    private var floor=DanceFloor()
    private var after:Float?
    private var again=false
    private var playing=false
    private var left=[V2](repeating:.zero,count:DanceFloor.cast.count)

    private func follow(_ g:Game,_ s:Run) {
        let b=s.boxOffice
        let repeatNight=b?.reunion ?? ((s.hallBook?.gigs ?? 0)>0)
        let delta=s.clock-clock
        if scene != g.sceneNumber || repeatNight != again || delta<0 || delta>0.7 {
            scene=g.sceneNumber;again=repeatNight
            floor=DanceFloor(again:again)
            for i in left.indices {left[i] = .zero}
            after=nil
        }
        clock=s.clock
        let dt=clamp(delta,0,0.1)
        let rate=HallDesk.tempo
        let part:DanceFloor.Part
        let energy:Float
        let beat:Double
        floor.focus=V2(0,-4.41)
        floor.attention=0
        if let b,b.stage == .song {
            part = .song;beat=b.panel.beat
            energy=b.panel.energy
            after=nil
        } else if let b,b.stage == .breaktime,b.firstHits>0 && !b.panel.encore {
            part = .more;beat=Double(b.age)*rate
            energy=0.94;after=nil
        } else if let b,b.stage.rawValue>=BoxStage.breaktime.rawValue && b.panel.encore {
            if after==nil {after=clock-b.age}
            part = .after;beat=Double(clock-(after ?? clock))*rate
            energy=b.panel.energy
            floor.focus=V2(0,3.51)
            floor.attention=b.stage == .answer ? 0.89:0.21
        } else {
            part = .waiting;beat=Double(s.clock)*rate;after=nil
            energy=0.26
            if b?.stage == .check || b?.stage == .breaktime {
                floor.focus=V2(0,3.51);floor.attention=0.48
            }
        }
        playing=s.atGig
        floor.follow(part,beat:beat,energy:energy,dt:dt)
    }

    /// In free roam the locals make way for Jo. Keep the clear approach
    /// to the mixing desk and never drive a dancing pair into the stage.
    private func shift(_ i:Int,_ body:V2,_ jo:V2,_ dt:Float)->V2 {
        if playing {left[i] = .zero;return .zero}
        let desired=body-jo
        let d=length(desired)
        var push=V2.zero
        if d<1.06 {
            let normal=d>0.02 ? desired/d:V2(i%2==0 ? 1:-1,0)
            push=normal*(0.717*(1-ease(0.06,1.06,d)))
            push.y=max(-2.45-body.y,push.y)
            if abs(body.y+push.y-Platers.panel)<0.91 {
                if body.x>1.4 {push.x=max(1.43-body.x,push.x)}
                if body.x < -1.4 {push.x=min(-1.43-body.x,push.x)}
            }
        }
        let delta=push-left[i]
        left[i]+=delta*min(1,dt*3.9/max(0.047,length(delta)))
        return left[i]
    }

    func draw(_ mesh:Mesh,_ g:Game,_ cam:Viewpoint) {
        guard let pack=ArtLibrary.shared else {return}
        let eye=Platers.local(xz(cam.eye))
        guard abs(eye.x)<16 && eye.y > -9.8 && eye.y<17.5 && cam.eye.y<Platers.level+7.5 else {return}
        let state=g.visible,jo=Platers.local(state.pos)
        let dt=clamp(state.clock-clock,0,1)
        follow(g,state)
        let old=mesh.t
        defer {mesh.t=old}
        for i in DanceFloor.cast.indices {
            let person=DanceFloor.cast[i],p=floor.pose(i)
            let sidestep=shift(i,xz(p.body.p),jo,dt)
            let root=Platers.basis.moved(v3(sidestep)+up*0.006)
            let body=root.at(p.head.p)
            let d=distance_squared(cam.eye,body)
            if d<sq(0.461) && !playing {continue}
            let far=d>sq(12)
            guard let asset=pack["walker"+String(person.skin%4),far ? 1:0] else {continue}
            let colors=Mesh.fabrics(person.skin)
            for joint in DanceFloor.joints {
                let transform=root.applied(to:p[joint])
                let piece=asset[joint:joint.rawValue]
                if joint == .head && d<sq(5.8) {
                    mesh.drawHead(piece,transform,colors,Portrait.local(person.skin),person.skin,state.clock)
                } else {mesh.drawPart(piece,transform,colors)}
            }
            if p.prop == .none {continue}
            mesh.t=root.applied(to:p.hand)
            switch p.prop {
            case .ticket:
                mesh.box(V3(0,-0.032,0.004),V3(0.113,0.057,0.006),rgb(0xfce0b4),.matte)
                mesh.box(V3(-0.042,-0.032,0.004),V3(0.016,0.058,0.007),rgb(0xbc3233),.paint)
                if !far {mesh.label(String(person.ticket),V3(0.008,-0.03,0.01),V2(0.062,0.026),0x661e2c)}
            case .torch:
                mesh.box(.zero,V3(0.044,0.16,0.043),rgb(0x302432),.paint)
                mesh.box(V3(0,-0.074,0),V3(0.058,0.033,0.056),rgb(0xffdc95),.lit)
            case .ring:
                mesh.cylinder(.zero,0.029,0.012,rgb(0xf9bf46),9,.metal)
            case .none:break
            }
        }
    }
}
