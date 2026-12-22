import Foundation
import simd

/// Blocking in the Parcel's sprung frame, in metres. The fork reverses first.
/// Dace comes round the open leaf, tugs the strap, wipes her side of the lip,
/// then slides the rack home and lets the last drops fall into her palm.
enum ByTheBoot {
    struct Mark {
        var foot:V3
        var yaw:Float
        var amount:Float
        var stride:Float
        init(_ p:V3,_ face:Float,_ metres:Float=0,_ speed:Float=0) {
            foot=p;yaw=face;amount=metres;stride=speed
        }
        func world(_ van:Basis,_ catalog:Catalog)->Basis {
            let body=van.moved(foot,yaw),here=xz(body.p)
            return Basis(v3(here,catalog.contactY(here)+0.008),yawOf(xz(body.z)))
        }
    }
    /// Arc length drives the gait, so the same walk survives time skips,
    /// saved positions and changes of rendering rate.
    static func walk(_ points:[V3],from:Float,to:Float,time:Float,arrival:Float)->Mark {
        var section=[Float](repeating:0,count:points.count)
        for i in 1..<section.count {section[i]=section[i-1]+distance(points[i-1],points[i])}
        let length=section.last ?? 0
        let u=sat((time-from)/(to-from))
        let metres=length*u*u*(3-2*u)
        let speed=length*6*u*(1-u)/(to-from)
        func locate(_ d:Float)->V3 {
            for i in 1..<points.count where d<=section[i] {
                return lerp(points[i-1],points[i],sat((d-section[i-1])/(section[i]-section[i-1])))
            }
            return points.last!
        }
        let f=xz(locate(metres+0.35)-locate(metres-0.35))
        let dir=yawOf(f)
        return Mark(locate(metres),dir+angle(arrival-dir)*ease(0.71,1,u),metres,speed)
    }
    static let visit=[V3(-1.651,0,-2.973),V3(-1.49,0,-3.79),V3(-1.09,0,-3.867),
                      V3(-0.647,0,-3.724),V3(-0.455,0,-3.242)]
    static let leave=[V3(-0.208,0,-3.12),V3(-0.387,0,-4.187),V3(-1.763,0,-4.354),
                      V3(-2.074,0,-3.48),V3(-1.48,0,-2.04),V3(-1.38,0,0.578)]
    static func pull(_ t:Float)->Float {0.812*ease(3.54,4.63,t)*(1-ease(7.28,8.85,t))}
    static func coming(_ t:Float)->Mark {
        var mark=walk(visit,from:1.52,to:3.84,time:t,arrival:0.051)
        let w=ease(3.91,4.84,t)
        let advance=ease(7.27,8.82,t)
        mark.foot.z+=0.221*advance-0.114*w
        mark.yaw+=0.44*ease(5.17,6.18,t)-0.294*advance
        mark.foot.x+=0.135*ease(4.51,6.23,t)+0.112*advance
        return mark
    }
    static func walkingBack(_ time:Float)->Mark {
        var out=walk(leave,from:0.74,to:6.19,time:time,arrival:0.939)
        let reach=1-ease(0.03,1.17,time)
        out.yaw+=angle(0.175-out.yaw)*reach
        return out
    }

    static func strapView(_ van:Basis,_ t:Float)->Viewpoint {
        if t<3.72 {
            return Viewpoint(eye:van.at(V3(2.36,2.52,-6.712)),target:van.at(V3(-0.115,1.07,-3.261)),fov:0.896)
        }
        let q=Skipper.tubFrame(van,pull:pull(t))
        if t<7.69 {
            let z=0.13*ease(3.72,7.69,t)
            return Viewpoint(eye:van.at(V3(0.83,1.875,-4.421+z)),
                             target:lerp(q.at(V3(0.129,0.719,0.302)),van.at(V3(-0.435,1.46,-3.297)),0.49),fov:0.795)
        }
        if t<9.21 {
            return Viewpoint(eye:van.at(V3(0.783,1.147,-3.75)),target:q.at(V3(-0.18,0.49,0.48)),fov:0.697)
        }
        if t<12.0 {
            return Viewpoint(eye:van.at(V3(0.664,1.075,-3.207)),target:q.at(DrainShot.bore),fov:0.462)
        }
        return Viewpoint(eye:van.at(V3(0.49,1.84,-2.18)),target:van.at(V3(-0.337,1.33,-3.541)),fov:0.737)
    }
}

extension Mesh {
    func atTheBoot(_ g:Game,_ b:LotRun,_ van:Basis,_ library:ArtLibrary,_ level:Int) {
        guard level<2 else {return}
        defer {t = .identity}
        let st=b.age,clock=g.visible.clock
        func person(_ name:String,_ face:Portrait,_ mark:ByTheBoot.Mark,_ height:Float,_ glance:Float,
                    _ down:Float=0,_ left:V3?=nil,_ right:V3?=nil) {
            guard let model=library[name,level] else {return}
            let gait=Gait(mark.stride)
            let frame=mark.world(van,g.catalog).scaled(V3(repeating:height))
            pose(model,frame,gait.advance(mark.amount,height),mark.stride,0,ArtPaint(),clock,glance,
                 nil,nil,false,nil,face,face == .dace ? 24:25,false,nil,1,down,palms:(left,right))
        }
        let sway=0.1*sin(clock*2.1)
        switch b.stage {
        case .strapping:
            let mark=ByTheBoot.coming(st)
            let tub=Skipper.tubFrame(van,pull:b.slideOut)
            let draw=ease(3.41,4.22,st)*(1-ease(7.9,8.82,st))
            let dip=ease(8.5,9.44,st)*(1-ease(11.18,12.88,st))
            let stroke=ease(5.02,5.86,st)*(1-ease(6.2,7.26,st))
            let working=mark.world(van,g.catalog)
            let rail=tub.at(V3(0.419,0.89,0.486))
            let ratchet=tub.at(V3(0.194-0.366*stroke,0.912,0.385+0.103*stroke))
            let loose=working.at(V3(-0.247,0.777,0.132))
            let hanging=working.at(V3(0.27,0.804,0.101))
            let reach=lerp(hanging,ratchet,draw)
            let near=lerp(reach,working.at(V3(0.45,0.873,0.398)),dip)
            person("dace",.dace,mark,0.952,sway+0.21*draw-0.5*ease(12.05,12.72,st),
                   draw*1.41+dip*2.12,lerp(loose,rail,draw),near)
            if level==0 {
                let tip=tub.at(DrainShot.bore+V3(0,0,0.049))
                for k in 0..<3 {
                    let p=(st*1.68+Float(k)*0.333).truncatingRemainder(dividingBy:1)
                    t=Basis(tip-up*(p*p*0.863),0)
                    if t.p.y>van.p.y+0.02 {
                        crown(.zero,V3(0.0058,0.006+0.02*p,0.0058),rgb(0xbde3e0),5,.metal)
                    }
                }
            }
        case .chance:
            person("dace",.dace,ByTheBoot.walkingBack(st),0.952,sway)
        case .keys:
            person("dace",.dace,ByTheBoot.walkingBack(6.19),0.952,sway+0.21)
        case .choice:
            let herself=ByTheBoot.Mark(V3(-1.36,0,0.79),pi-0.044)
            let away=ByTheBoot.Mark(V3(0.688,0,-3.655),pi+0.421)
            person("dace",.dace,herself,0.952,b.focus == .clock ? 0.282:sway)
            person("hedley",.hedley,away,1,b.focus == .away ? -0.48:sway)
            if let bag=library["swimbag",level] {
                let heel=away.world(van,g.catalog)
                drawModel(bag,heel.moved(V3(0.315,0,0.057),-0.35),ArtPaint())
            }
            let ring=van.at(V3(-0.813,0,-3.864))
            let point=Basis(v3(xz(ring),g.catalog.contactY(xz(ring))+0.011),yawOf(xz(van.z))+0.41)
            if let phone=library["bagphone",level] {
                drawModel(phone,point,ArtPaint())
                t=point
                if sin(st*8.78)>0 {
                    box(V3(0,0.023,-0.028),V3(0.029,0.001,0.021),rgb(0x94edc0),.beacon,base:false)
                }
            }
        default:break
        }
    }
}
