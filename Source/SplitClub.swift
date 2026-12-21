import Foundation
import simd

extension Mesh {
    // The inside post sits on the central divide, the outside post on
    // the verge. The line remains visible while the club is off duty.
    func splitClub(_ g:Game,_ eye:V2) {
        guard abs(eye.y-8620)<750,abs(eye.x-5430)<550,
              let library=ArtLibrary.shared,let course=g.catalog.grid.first else {return}
        let s=g.visible,lap=s.trial
        let line=course.gantry
        func flag(_ p:V2,_ yaw:Float,_ side:Float,_ color:Int) {
            let dist=distance_squared(p,eye)
            guard dist<sq(184),let asset=library["pennant",dist<sq(46) ? 0:1] else {return}
            let tilt=sin(2.5*s.clock+side*1.3+p.y)*0.017
            let root=Basis(v3(p,g.catalog.contactY(p)),yaw,tilt)
            drawModel(asset,root.scaled(V3(side,1,1)),ArtPaint(accent:rgb(color)))
        }
        func stripe(_ a:V2,_ b:V2,_ f:V2,_ color:Int,_ mat:Paint) {
            func on(_ p:V2)->V3 {v3(p,g.catalog.contactY(p)+0.044)}
            quad(on(a-f),on(a+f),on(b+f),on(b-f),rgb(color),mat,normal:up)
        }
        let d=distance_squared(eye,line)
        if d<sq(246),let arch=library["timingarch",d<sq(83) ? 0:1] {
            let yaw=course.start.yaw
            let r=right(dir(yaw))
            let height=g.catalog.contactY(line)
            let span=GridCourse.halfSpan
            let basis=Basis(v3(line,height),yaw)
            let tint=(lap?.waiting==true ? coral:lap != nil ? mint:lemon)
            drawModel(arch,basis.scaled(V3(span/4.87,1,1)),ArtPaint(accent:rgb(tint)))
            t=basis
            label("GRID FIFTEEN",V3(0,5.63,-0.448),V2(3.66,0.54),parchment,tar,back:true)
            label("SPLIT CLUB",V3(0,5.63,0.448),V2(3.66,0.54),parchment)
            t = .identity
            for side:Float in [-1,1] {
                flag(line+r*(side*span)+dir(yaw)*10,yaw,side,tint)
            }
            if d<sq(106) {
                let f=dir(yaw)
                for j in 0..<18 {
                    let a=line+r*(Float(j)-9)*0.411
                    let b=a+r*0.411
                    for k in 0..<2 {
                        let v=f*(k==0 ? -0.185:0.185)
                        stripe(a+v,b+v,f*0.185,(j+k)%2==0 ? parchment:0x123133,.mark)
                    }
                }
            }
        }
        guard let lap else {return}
        let courseNow=g.catalog.course(lap.east)
        let current=lap.marks.count
        // Let a passed beam turn green and disappear in the rear-view.
        for i in max(0,current-1)...min(current+1,GridCourse.count) where i<GridCourse.count {
            let gate=courseNow.gates[i]
            guard distance_squared(eye,gate.p)<sq(194) else {continue}
            if i<current && lap.elapsed-lap.marks[i]>5 {continue}
            let tint=i<current ? mint:i==current ? lemon:orange
            let f=dir(gate.yaw),r=right(f)
            for side:Float in [-1,1] {
                flag(gate.p+r*(side*5.47),gate.yaw,side,tint)
            }
            if distance_squared(eye,gate.p)<sq(118) {
                stripe(gate.p-r*4.62,gate.p+r*4.62,f*0.13,tint,.lit)
                for side:Float in [-1,1] {
                    let a=gate.p+r*side*1.04
                    let b=gate.p+r*side*4
                    for i in 1...3 {
                        let v=f*(Float(i)*1.3)
                        stripe(a-v,b-v-f*0.64,f*0.15,tint,.mark)
                    }
                }
            }
        }
    }
    // Dedicated transparent pass. No instance, lamp or collider is created
    // for this recorded chassis, and motion follows the simulation clock.
    func timeCar(_ game:Game,_ view:Viewpoint) {
        let s=game.visible
        guard let lap=s.trial,let rival=s.rival(lap.east),
              let pose=rival.pose(lap.elapsed) else {return}
        let p=V2(pose.x,pose.y),eye=xz(view.eye)
        let dist=distance(eye,p)
        guard dist<154,dist>1.5,dot(p-eye,xz(view.forward)) > -3,
              distance_squared(p,s.pos)>sq(1.6) else {return}
        let f=dir(pose.z),r=right(f)
        let offset=rival.model.length*0.34
        let a=game.catalog.contactY(p+f*offset),b=game.catalog.contactY(p-f*offset)
        let roll=atan((game.catalog.contactY(p+r)-game.catalog.contactY(p-r))*0.5)
        let root=Basis(v3(p,(a+b)*0.5+0.012),pose.z,atan((a-b)/(2*offset)),roll)
        motor(rival.model,0xffe393,root,detail:dist<31 ? 1:2,steer:pose.w,spin:Float(lap.elapsed)*40)
    }
}
