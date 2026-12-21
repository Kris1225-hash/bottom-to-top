import Foundation
import simd

extension GullPose {
    var frame:Basis {
        var result=Basis(p,yaw,pitch,bank)
        // The planted feet stay put while the legs load up for takeoff.
        if standing {result.y*=1-fold}
        return result
    }
    func wing(_ joint:String,_ pivot:V3)->Basis {
        let root=frame
        switch joint {
        case "body":return root
        case "head":return root.moved(pivot,look,nod,standing ? -look*0.19:-bank*0.74)
        default:
            let sign:Float=pivot.x<0 ? -1:1
            let shoulder=GullRig.shoulder*V3(sign,1,1)
            let arm=root.moved(shoulder,0,0,sign*stroke)
            if joint=="armR" || joint=="armL" {return arm}
            return arm.moved(pivot-shoulder,0,twist,sign*flex)
        }
    }
}

extension Mesh {
    func seagulls(_ flock:Seabirds,_ cam:Viewpoint) {
        guard !flock.hidden,!flock.birds.isEmpty,let models=ArtLibrary.shared else {return}
        for bird in flock.birds {
            let d=distance_squared(cam.eye,bird.p)
            if d>sq(139) || (bird.standing && d>sq(46)) {continue}
            // Keep birds behind us for their shadows and reflections.
            let near=d<sq(10.8),level=near ? 0:bird.standing || d<sq(40) ? 1:2
            guard let model=models[bird.standing ? "quaygull":"gull",level] else {continue}
            for part in model.parts {
                drawPart(part,bird.wing(part.name,part.pivot),ArtPaint())
            }
        }
    }
}

extension GullMic {
    init(_ g:Game,_ view:Viewpoint?) {
        self.init()
        let flock=g.gulls
        guard !flock.hidden,let i=flock.caller,flock.birds.indices.contains(i),
              g.littleLight==nil else {return}
        let bird=flock.birds[i],s=g.state
        let point:V3,v:V3
        if let trip=g.passage {
            point=v3(trip.boat,5.31)
            // These birds keep up with the ferry.
            v = .zero
        } else {
            point=v3(s.pos,g.catalog.contactY(s.pos)+1.57+s.lift)
            v=s.motoring ? v3(s.direction*s.speed+right(s.direction)*s.slide):v3(s.velocity)
        }
        let delta=bird.head-point,r=length(delta)
        guard r<124 else {return}
        let aim=unit(delta)
        let d=dot(bird.velocity-v,aim)
        pan=dot(aim,view?.horizontal ?? v3(right(s.direction)))*0.93
        bend=clamp(343/(343+d),0.87,1.15)
        gain=(1-ease(65,122,r))*pow(9/max(9,r),0.7)*(g.passage==nil && s.driving ? 0.56:0.73)
        kind=flock.kind;serial=flock.serial
    }
}
