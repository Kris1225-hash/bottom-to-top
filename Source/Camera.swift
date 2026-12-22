import Foundation
import simd

struct Viewpoint {
    var eye:V3
    var target:V3
    var fov:Float=1.06
    var bank:Float=0
    var seat:DrivingSeat?
    var filmShift=V2.zero
    var salesInsert=false
    var streetInsert=false
    var skipper:Skipper.Display?
    var forward:V3 {unit(target-eye)}
    var cameraUp:V3 {let x=unit(cross(up,forward));return up*cos(bank)+x*sin(bank)}
    var horizontal:V3 {unit(cross(cameraUp,forward))}
    var vertical:V3 {cross(forward,horizontal)}
    func vp(_ aspect:Float)->simd_float4x4 {
        let v=look(eye,target,cameraUp)
        // Reversed infinite Z keeps fine road paint stable 36 km from the origin.
        let y=1/tan(fov*0.5)
        let p=simd_float4x4(V4(y/aspect,0,0,0),V4(0,y,0,0),V4(filmShift.x,filmShift.y,0,1),V4(0,0,0.105,0))
        return p*v
    }
    func project(_ p:V3,_ aspect:Float=16/9)->V3? {
        let q=p-eye
        let d=dot(q,forward)
        if d<0.2 {return nil}
        let v=d*tan(fov*0.5)
        return V3(dot(q,horizontal)/(v*aspect)+filmShift.x,dot(q,vertical)/v+filmShift.y,d)
    }
}
final class Camera {
    var yaw:Float=0
    var lift:Float=0
    var orbit:Float=0
    var recent:Float=0
    var cam:Int=0
    var back=false
    var smoothed:Float=0
    var last:V2?
    var footYaw:Float=0
    private var coastSeconds:Float=0
    private var lookAround:Float=0
    private var atDoor:Viewpoint?
    private var doorElapsed:Float=0
    private var gettingIn=false
    var viewpoint=Viewpoint(eye:V3(0,5,0),target:V3(0,5,10))
    var photoYaw:Float=0
    var photoDist:Float=8
    var photoLift:Float=0.28
    var photoLens:Float=0.83
    var photoHour:Float?
    var photoRain:Float?
    func startPhoto(_ g:Game) {
        photoYaw=yaw+pi
        photoDist=g.state.aboard ? 8.7:g.state.driving ? max(6.5,(g.state.car?.model.length ?? 4)*1.65):4.6
        photoLift=0.22
        photoHour=nil;photoRain=nil;photoLens=0.83
    }
    func previewLight(_ game:Game) {
        var pose=game.state
        if let photoHour {pose.hours=photoHour}
        if let photoRain {pose.wet=photoRain;pose.precipitation=photoRain}
        game.displayed=pose
    }
    func spin(_ dx:Float,_ dy:Float,_ driving:Bool){
        if abs(dx)+abs(dy)>0.00004 {lookAround=5.5}
        if driving {orbit=angle(orbit+dx);recent=1.8}
        else {yaw=angle(yaw+dx)}
        lift=clamp(lift+dy,-0.28,0.84)
    }
    func recenter(_ g:Game) {coastSeconds=0;yaw=g.state.yaw;orbit=0;last=nil;lift=0;recent=0}
    @discardableResult func update(_ g:Game,_ dt:Float)->Viewpoint {
        lookAround=max(0,lookAround-dt)
        if g.mode == .street,let visit=g.visible.february?.visit,let post=g.catalog.wickPost,g.nearWick != nil {
            var shot=post.view(visit,g.catalog)
            shot.streetInsert=true
            viewpoint=shot;last=nil
            return shot
        }
        if lookAround==0,!back,cam==0,let p=g.visible.morning,p.handedOver,var shot=PipStage.cutaway(g,p) {
            shot.streetInsert=true
            viewpoint=shot
            return shot
        }
        if g.mode == .street,let p=g.visible.morning,let shot=PipStage.view(p,g.catalog) {
            last=nil;yaw=p.slid ? 0:PipCar.endYaw
            viewpoint=shot
            return shot
        }
        if g.mode == .arrived {
            last=nil
            coastSeconds=min(coastSeconds+dt,22)
            let p=v3(SmallLight.post(g.catalog),g.catalog.contactY(SmallLight.post(g.catalog)))
            let t=ease(-0.25,22,coastSeconds)
            // The old lamp and the last patch of tarmac stay in the right
            // hand part of the frame, beyond the reader's entry in the book.
            viewpoint=Viewpoint(eye:p+V3(-7-5*t,30+9*t,-48+t),
                                target:p+V3(3.4+t*0.8,7,22+4*t),fov:0.77)
            return viewpoint
        }
        coastSeconds=0
        if g.mode == .street,let visit=g.fitting {
            last=nil
            let root=Basis(v3(visit.stall.spot,visit.stall.spotY),visit.stall.yaw)
            viewpoint=Viewpoint(eye:root.at(V3(0.49,1.268,2.578)),target:root.at(V3(-0.648,0.944,0.018)),fov:0.858)
            return viewpoint
        }
        if g.mode == .street,let visit=g.biscuitVisit,!visit.closing,let site=g.biscuitNearby {
            let rack=Basis(v3(site.p,site.h),site.yaw)
            let u=ease(0,1,visit.lift)
            // Look down over the hinge. Offset the aim towards screen right
            // so the note and an entire tin have separate room in a 16:9 frame.
            let eye=V3(0.223,0.584-0.09*u,0.637-0.124*u)
            let aim=V3(-0.141,0.091+0.047*u,0.080)
            last=nil;viewpoint=Viewpoint(eye:rack.at(eye),target:rack.at(aim),fov:0.787)
            return viewpoint
        }
        if g.mode == .street,let paper=g.reader,let id=paper.source,
           let place=g.catalog.paperPlaces.first(where:{$0.id==id}) {
            let rack=place.pressRoot
            let isShop=place.kind == .kiosk
            let u=ease(0,0.57,paper.age)
            let eye=isShop ? V3(0.21,1.595,2.05):V3(0.29,1.421-u*0.132,1.507)
            let look=isShop ? V3(-0.13,1.46-u*0.21,0.10):V3(0,0.889,0.257+u*0.181)
            last=nil;viewpoint=Viewpoint(eye:rack.at(eye),target:rack.at(look),fov:0.827)
            return viewpoint
        }
        if g.mode == .street,g.state.seatedAtDesk {
            let o=v3(ComfortZone.desk.p,ComfortZone.level)
            last=nil
            viewpoint=Viewpoint(eye:o+V3(0,1.48,-0.73),target:o+V3(0,0.862,0.166),fov:0.577)
            return viewpoint
        }
        if g.mode == .street,g.state.demo != nil,var close=g.salesConversation() {
            last=nil;close.salesInsert=true;viewpoint=close
            return viewpoint
        }
        if g.mode == .street,let flight=g.loft.round {
            last=nil
            viewpoint=Doocot.view(g,flight)
            return viewpoint
        }
        if g.mode == .street,let light=g.littleLight,let frame=coastView(g,light) {
            last=nil
            viewpoint=frame
            return viewpoint
        }
        if g.mode == .street,let show=g.saleCamera(back:back,angle:cam) {
            last=nil;yaw=yawOf(xz(show.forward))
            viewpoint=show
            return viewpoint
        }
        if g.mode == .street,let b=g.state.boxOffice,let show=Platers.shot(g.state,b,g.catalog) {
            last=nil;yaw=g.state.yaw
            viewpoint=show
            return viewpoint
        }
        if let b=g.state.penny,g.mode == .street {
            if b.playing {
                last=nil
                viewpoint=PennyBank.tableView(g.change.recoil*0.021*cos(30*g.change.recoil))
                return viewpoint
            }
            if b.page != nil {
                last=nil;viewpoint=PennyBank.view(V3(-1.36,1.54,-0.415),V3(-2.547,1.14,-2.13),0.84)
                return viewpoint
            }
            if b.stage == .ending,let lane=g.catalog.keastLane,let actors=g.keastEndingPose(b) {
                last=nil
                viewpoint=Camera.blueGate(b,lane,actors)
                return viewpoint
            }
            if b.stage == .safe,g.state.answering>0.03,recent<=0,length_squared(g.state.velocity)<0.14 {
                last=nil
                let drift=ease(0,15,b.waited)
                viewpoint=PennyBank.view(V3(-1.655+0.328*drift,1.514,1.936),V3(-1.91,1.369,0.461),0.927)
                return viewpoint
            }
            if b.stage == .ledger || b.stage == .keys,
               distance_squared(g.state.pos,PennyBank.strongroom)<sq(1.18),
               recent<=0,length_squared(g.state.velocity)<0.34 {
                last=nil
                let q=b.stage == .ledger ? ease(0.4,3.5,b.waited):1
                viewpoint=PennyBank.view(V3(-1.378-q*0.611,1.591,-1.168-q*0.082),V3(-2.461,1.355,-2.43),1.047-q*0.171)
                return viewpoint
            }
        }
        if let page=g.visible.tow?.page,g.mode == .street {
            last=nil
            viewpoint=carbonView(g,page)
            return viewpoint
        }
        if let t=g.visible.shift?.insert,g.mode == .street {
            last=nil
            viewpoint=StaffInsert(t).view
            return viewpoint
        }
        if let lamp=g.state.show,g.mode == .street {
            last=nil
            let p=v3(Redway.screen,Redway.hall+3.3)
            let active=lamp.started
            let wide=active ? (lamp.replay ? Float(0.361):0.463):0.489
            let pitch:Float=active && lamp.replay ? -0.003:-0.222
            viewpoint=Viewpoint(eye:p+V3(0,-0.508,11.24),target:p+up*pitch,fov:wide)
            return viewpoint
        }
        if let match=g.state.darts,match.playing,g.mode == .street {
            last=nil
            let face=OldFerry.target
            if match.away && !match.over {
                // A shoulder view keeps the player, the throw and the
                // board in frame throughout Isla's visit.
                viewpoint=Viewpoint(eye:face.at(V3(-0.754,0.072,-3.704)),target:face.at(V3(0.013,-0.114,-1.957)),fov:0.781)
                return viewpoint
            }
            let wide=match.phase == .invite
            viewpoint=Viewpoint(eye:face.at(V3(0,0.016,-2.37)),target:face.p,fov:wide ? 0.563:0.384)
            return viewpoint
        }
        if g.state.atDeck && g.mode == .street {
            last=nil
            let spindle=v3(Trader.recordfair.point(1.12,0),Coinage.level+1.121)
            viewpoint=Viewpoint(eye:spindle+V3(0.042,0.744,0.309),target:spindle+V3(0.086,0.005,0.029),fov:0.753)
            return viewpoint
        }
        if g.state.atScope {
            last=nil
            let face=v3(SoundWatch.cabinet,SoundWatch.level+1.407)-V3(0,0,0.28)
            viewpoint=Viewpoint(eye:face-V3(0,0,0.958),target:face,fov:0.846)
            return viewpoint
        }
        if let trip=g.passage {last=nil;return trip.view}
        if g.flightView {last=nil;return g.visible.flight.tower}
        if g.crane != nil {
            last=nil
            let floor=g.catalog.kelham.origin
            return Viewpoint(eye:floor+V3(0,7.15,-10.96),target:floor+V3(0,1.60,4.42),fov:0.862)
        }
        if let tape=g.recorder {
            last=nil
            let p=tape.site.p,root=Basis(v3(p,g.catalog.contactY(p)),tape.site.yaw+pi)
            // Look past the recorder toward the wheel or rose window.
            // The right third of the screen is reserved for the meters.
            let eye=root.at(tape.iron ? V3(-0.83,1.48,3.62):V3(1.73,1.16,5.72))
            let target=root.at(tape.iron ? V3(-0.47,1.89,0):V3(-1.54,3.34,0))
            return Viewpoint(eye:eye,target:target,fov:tape.iron ? 1.09:1.31)
        }
        let s=g.visible,p=s.pos,drive=s.motoring
        let jump=last==nil || distance_squared(last ?? p,p)>sq(32)
        let carrier=s.carrierPose
        let base=s.aboard ? 0:(carrier?.y ?? g.catalog.standingY(p,s.storey))
        let deck=MultiStorey.near(p,17),covered=s.storey?.sheltered == true
        if jump {smoothed=base;yaw=s.yaw}
        if deck && abs(smoothed-base)>0.9 {smoothed=base}
        smoothed=mix(smoothed,base,1-exp(-dt*15))
        last=p
        recent-=dt
        let speed=abs(s.speed)
        if drive {
            if recent<0 {orbit*=exp(-dt*4);lift*=exp(-dt*3)}
            let direction=s.yaw+atan2(s.slide*0.29,max(7,speed))
            yaw=angle(yaw+angle(direction-yaw)*(1-exp(-dt*(7.1+sat(speed/25)*2.4))))
        }
        if s.aboard {
            viewpoint=launchView(g,s)
            return viewpoint
        }
        if cam==0,!back,recent<=0,s.tow?.step == .lower {
            let bay=g.catalog.haul
            viewpoint=Viewpoint(eye:g.world.groundPoint(bay.at(9.55,-10.62),2.83),
                                target:g.world.groundPoint(bay.at(0,-3.72),1.03),fov:0.82)
            return viewpoint
        }
        if cam==0,!back,recent<=0,abs(orbit)<0.11,let ride=s.ride,ride.stopping {
            // Catch the passenger from the kerb. The right stick and all
            // other camera modes remain under the player's control.
            if let view=kerbView(g.catalog,s,ride) {viewpoint=view;return view}
        }
        let entering=g.transfer
        if let t=entering?.time ?? g.mounting?.time {
            let on=entering?.entering ?? g.mounting?.entering ?? false
            if atDoor==nil || t<doorElapsed || gettingIn != on {
                atDoor=viewpoint;gettingIn=on
            }
            doorElapsed=t
        } else {atDoor=nil}
        let climbing=entering.map{$0.entering && $0.seated<0.79} ?? false
        // The interlock gives the driver a few seconds to check the kerb.
        // A manual orbit, reversing the view or changing the camera wins.
        var checkDoors:Float=0
        if !back,!climbing,recent<=0,abs(orbit)<0.11,let trip=s.shift,let t=trip.dwell {
            checkDoors=ease(0.018,0.574,t)*(1-ease(trip.closing,trip.duration,t))
            if cam==0 && t>0.15 && t<trip.duration-0.2 {
                viewpoint=busStopView(g.catalog,s,trip)
                return viewpoint
            }
        }
        if cam==3,let car=s.car,!back,!climbing {
            orbit=clamp(orbit,-1.236,1.236)
            lift=clamp(lift,-0.427,0.375)
            let seat=DrivingSeat(g,car.model,mix(orbit,-1.215,checkDoors),mix(lift,0.103,checkDoors))
            viewpoint=seat.windshield
            return viewpoint
        }
        let rotation=yaw+(drive ? orbit:0)+(back ? pi:0)
        let f=dir(rotation),r=right(f)
        let carHeight=s.car?.model.height ?? 0
        let height=drive ? max(1.03,carHeight*0.74):1.24+s.lift*0.57
        let basePos=v3(p,smoothed+height)
        let moving=sat(speed/49)
        let close=drive && !s.cycling && cam==2 && !climbing
        var radius:Float=drive ? (cam==1 ? 11.8:close ? 1.06:6.96)+moving*0.93+max(0,carHeight-1.6)*0.82:(cam==1 ? 5.67:cam==2 ? 2.61:3.85)
        if s.cycling {radius=cam==1 ? 7.4:cam==2 ? 2.41:4.27}
        let room=drive ? nil:g.catalog.studio(p)
        let indoors=room?.inside(p)==true || MeltShop.inside(p) || SoundWatch.inside(p) || Coinage.inside(p) || OldFerry.inside(p) || PennyBank.inside(p) || Platers.inside(p) || ComfortZone.inside(p) || SaleRoom.inside(p)
        if indoors {radius=min(radius,cam==2 ? 1.72:2.44)}
        if covered && !close {radius=min(radius,drive ? (s.cycling ? 3.65:cam==1 ? 6.18:5.72):3.61)}
        let offset:Float=s.cycling && cam==2 ? 0.54:drive ? 0:indoors ? 0.52:0.43
        let cycleHeight:Float=cam==1 ? 3.24:cam==2 ? 1.02:1.52
        let heightOffset:Float=s.cycling ? cycleHeight:indoors ? 0.68:drive ? (cam==1 ? 4.61:close ? 0.71:2.11)+moving*0.17:(cam==1 ? 1.74:0.88)
        let extra=clamp(lift,-0.32,0.92)
        let upT=heightOffset+sin(extra)*radius
        let shoulder=v3(r*offset)
        var grade=gradeSlope(p.y)*f.y
        if let carrier {grade=sin(carrier.pitch)*0.42}
        else if s.storey != nil {
            grade=clamp((g.catalog.floorProbe(p+f,p,s.storey)-g.catalog.floorProbe(p-f,p,s.storey))*0.5,-0.24,0.24)
        }
        var eye=basePos-v3(f*(radius*cos(extra)))+up*(upT-grade*radius)+shoulder
        var target=basePos+v3(f*(drive ? 4.3:2.7))+up*(drive ? 0.12+grade*4.3:0.075)+shoulder
        if covered && !close {
            let lookBack=xz(eye)
            let floor=g.catalog.floorProbe(lookBack,p,s.storey,walking:!drive)
            // Follow the slope behind the axle. The same camera height
            // fits beneath a landing and looks over the estate's roof.
            let liftLimit:Float=drive ? (cam==1 ? 2.75:2.38):2.17
            eye.y=min(eye.y,floor+liftLimit+clamp(extra*2,-1.01,0.30))
            eye.y=max(eye.y,floor+0.56)
            if drive {target.y=smoothed+1.02+grade*4.3}
        }
        if close && (s.car?.model == .wren || s.car?.model == .truck),let model=s.car?.model {
            // The roof of the commercial vehicles extends over the cab.
            // Mount the camera just behind its lip, including in reverse.
            let front=model.length*0.5-0.94
            eye=basePos+up*(carHeight*0.28+0.14+grade*front)+v3(f*front)
            target=eye+v3(f*10,grade*10-1.56)
        } else if close && !back && s.car?.model == .cairn {
            let base=carrier?.frame(at:p,yaw:s.yaw) ?? Chassis.frame(g.catalog,p,s.yaw,.cairn,true,s.storey)
            let shell=Chassis(base,V2(g.pitch,g.lean),s.steer,0).shell
            eye=shell.at(V3(0,1.44,0.836))
            target=eye+shell.rotate(v3(dir(angle(rotation-s.yaw))*10,-1.13+10*sin(extra)))
        } else if close && !back {
            eye=basePos+up*(carHeight*0.28+0.14)+v3(f*0.63)
            target=eye+v3(f*10,grade*10-0.87)
        }
        if !close {
            let origin=basePos+up*0.39
            for j in 1...16 {
                let t=Float(j)/16
                let b=lerp(origin,eye,t)
                if LongStay.inCabin(b) || CodShop.blockedCamera(b) || ComfortZone.blockedCamera(b) || Platers.blockedCamera(b) || Coinage.overhang(b) || OldFerry.blockedCamera(b) || PennyBank.blockedCamera(b) || length_squared(g.change.obstacle(xz(b),0.14))>0 {
                    eye=lerp(origin,eye,max(0.04,t-0.092));break
                }
                if MeltShop.inside(xz(b)) && b.y>g.catalog.kelham.level+8.88 {
                    eye=lerp(origin,eye,max(0.075,t-0.08));break
                }
                if let room,room.inside(xz(b)),b.y>room.level+3.88 {
                    eye=lerp(origin,eye,max(0.075,t-0.08));break
                }
                if let a=g.catalog.walls[Tile(xz(b),32)],a.contains(where:{($0.screensCamera) && $0.base+$0.maxHeight+0.51>b.y && $0.shape.distanceTo(xz(b))<0.18}) {
                    eye=lerp(origin,eye,max(indoors ? 0.038:0.17,t-0.08));break
                }
            }
            eye.y=max(eye.y,g.catalog.contactY(xz(eye))+0.49)
        }
        let fov:Float=covered && !close ? (drive ? 1.19:1.12):indoors ? 1.16:drive ? (close ? 1.22:1.022+moving*0.14):(cam==2 ? 1.12:1.003)
        if g.camShake>0 {
            eye+=V3(sin(s.clock*57),cos(s.clock*79),sin(s.clock*83))*(g.camShake*0.135)
        }
        if deck && !close {
            let pivot=v3(p,base+min(2.41,height+0.43))
            eye=MultiStorey.camera(pivot,eye)
            if drive && !s.cycling && distance_squared(xz(eye),p)<sq((s.car?.model.length ?? 4)*0.59) {
                // A wall occupies the normal chase position. Raise the
                // eyeline above the car before the boom gets that short.
                let high=v3(p,base+min(2.67,carHeight+0.47))
                eye=MultiStorey.camera(high,V3(eye.x,high.y,eye.z))
                target.y=base+1.06+grade*4.3
            }
        }
        if s.cabJump != nil && !close {
            let pivot=v3(p,base+min(2.41,height+0.43))
            eye=CabJump.clipCamera(from:pivot,to:eye)
        }
        if drive && !close {eye=SaleRoom.apronView(p,eye)}
        let bank=drive ? -g.lean*0.34-(carrier?.roll ?? 0)*0.33:0
        let final=Viewpoint(eye:eye,target:target,fov:fov,bank:bank)
        if let pose=entering,let start=atDoor,!back,!close {
            viewpoint=doorCamera(g,pose,start,final)
        } else if let step=g.mounting,let first=atDoor,!back {
            viewpoint=tyreCamera(g,step,first,final)
        } else {viewpoint=final}
        return viewpoint
    }
    func orbitView(_ g:Game)->Viewpoint {
        let p=v3(g.state.pos,g.state.aboard ? 1.12:g.catalog.standingY(g.state.pos,g.state.storey)+(g.state.car.map{max(0.72,$0.model.height*0.54)} ?? 1.07+g.state.lift))
        let f=dir(photoYaw)
        var eye=p+v3(f*photoDist*cos(photoLift),photoDist*sin(photoLift))
        if OldFerry.inside(g.state.pos) {
            // Clip the photo orbit at the walls, the low central oak
            // beams and the hung canopy. Avoid looking under the floor.
            for j in 1...148 {
                let t=Float(j)/148,q=lerp(p,eye,t)
                if OldFerry.blockedCamera(q) || !OldFerry.inside(xz(q)) {
                    eye=lerp(p,eye,max(0.003,t-0.008));break
                }
            }
        }
        if ComfortZone.inside(g.state.pos) {
            for j in 1...38 {
                let u=Float(j)/38,q=lerp(p,eye,u)
                if ComfortZone.blockedCamera(q) || !ComfortZone.inside(xz(q)) {
                    eye=lerp(p,eye,max(0.02,u-0.038));break
                }
            }
        }
        if PennyBank.inside(g.state.pos) {
            for j in 1...148 {
                let t=Float(j)/148,q=lerp(p,eye,t)
                if PennyBank.blockedCamera(q) || !PennyBank.inside(xz(q)) {
                    eye=lerp(p,eye,max(0.003,t-0.008));break
                }
            }
        }
        if Coinage.inside(g.state.pos) {
            for j in 1...128 {
                let t=Float(j)/128,q=lerp(p,eye,t)
                let at=Coinage.local(xz(q))
                if abs(at.x)>6.85 || abs(at.y)>7.26 || Coinage.overhang(q) {
                    eye=lerp(p,eye,max(0.002,t-0.009));break
                }
            }
        }
        if MeltShop.inside(g.state.pos) {
            for j in 1...100 {
                let t=Float(j)/100,q=lerp(p,eye,t)
                let local=xz(q)-MeltShop.center
                if abs(local.x)>9.8 || abs(local.y)>12.21 || q.y>g.catalog.kelham.level+8.8 {
                    eye=lerp(p,eye,max(0,t-0.011));break
                }
            }
        }
        if let room=g.catalog.studio(g.state.pos),room.inside(g.state.pos) {
            // Keep the orbit inside the sound booth. A long landscape
            // orbit would otherwise be hidden by a slab of outside wall.
            for j in 1...72 {
                let t=Float(j)/72,q=lerp(p,eye,t)
                let local=room.local(xz(q))
                if !room.inside(xz(q)) || abs(local.x)>7.03 || abs(local.y)>4.02 || q.y>room.level+3.90 {
                    eye=lerp(p,eye,max(0,t-1.05/72));break
                }
            }
        }
        eye.y=max(eye.y,g.catalog.contactY(xz(eye))+0.25)
        return Viewpoint(eye:MultiStorey.camera(p,eye),target:p,fov:photoLens)
    }
}
struct FrameUniforms {
    var vp:simd_float4x4
    var lightVP:simd_float4x4
    var eyeTime,lookFov,viewX,viewY:V4
    var sun,weather,car,forward,patrol,info:V4
    // Centre in world XZ, followed by the direction of travel scaled by
    // the underway blend. This is negative astern when backing into port.
    var wake=V4.zero
    var lantern=V4.zero
    var studio=V4.zero
    // Twelve packed positions and fades, matching float4 lamps[12] in Metal.
    var lamps=(V4.zero,V4.zero,V4.zero,V4.zero,V4.zero,V4.zero,
               V4.zero,V4.zero,V4.zero,V4.zero,V4.zero,V4.zero)
    // Left and right headlamp positions. Their w values encode intensity
    // and tint. The local X axis carries separation for the rear lamps.
    var beamL=V4.zero,beamR=V4.zero,across=V4.zero,rear=V4.zero
    var trafficLamps=(V4.zero,V4.zero,V4.zero,V4.zero,V4.zero,V4.zero,
                      V4.zero,V4.zero,V4.zero,V4.zero,V4.zero,V4.zero)
    var storm=V4.zero
    var arcade=(V4.zero,V4.zero,V4.zero)
    var blades=(V4.zero,V4.zero,V4.zero)
    var responding=(V4.zero,V4.zero)
    var spot=V4.zero,cone=V4.zero
    var lampPower:Float {max(1-sun.w,0.25*ease(0.35,0.76,storm.x))}
    mutating func lightTraffic(_ nearby:[TrafficPool]) {
        if nearby.isEmpty {return}
        let cars=nearby.sorted{$0.distance<$1.distance}
        let range=cars.count>4 ? cars[4].distance:58
        withUnsafeMutableBytes(of:&trafficLamps){ storage in
            let list=storage.bindMemory(to:V4.self)
            for (index,car) in cars.prefix(4).enumerated() {
                let fade=1-ease(0.68*range,range,car.distance)
                list[index*3]=V4(car.front,car.power*fade)
                list[index*3+1]=V4(car.rear,car.red*fade)
                list[index*3+2]=V4(car.forward,1)
            }
        }
    }
    mutating func lightStreet(_ tiles:[Batch],_ game:Game?=nil,_ moving:ArraySlice<V3>=[]){
        // The cage casts a shadow. Place the finite light under its lower
        // rim, just beyond the face, to illuminate the pages from above.
        var reader:V3?
        if eyeTime.z>36186,let game,game.littleLight?.lit != false,let book=game.catalog.keeper {
            let point=book.lamp+V3(0,-0.093,-0.311)
            if distance_squared(point,V3(eyeTime.x,eyeTime.y,eyeTime.z))<sq(118) {reader=point}
        }
        var courtesy:V3?
        var power:Float=0
        if let game,let pose=BoxSeat.pose(game.visible.boxOffice),pose.lamp>0,
           let cab=game.visible.redCab {
            let shell=Chassis.frame(game.catalog,cab.p,cab.yaw,.taxi,true,cab.storey)
            courtesy=shell.at(BoxSeat.courtesy)
            power=pose.lamp*mix(1.19,0.61,sun.w)
        }
        let eye=V3(eyeTime.x,eyeTime.y,eyeTime.z)
        let ahead=V3(lookFov.x,lookFov.y,lookFov.z)
        let arcade=CodShop.near(xz(eye))
        let sales=distance_squared(xz(eye),ComfortZone.office.p)<sq(18)
        let local=MultiStorey.near(xz(eye),18) && eye.y<MultiStorey.level(2)+2
        let vendor=game?.catalog.paperPlaces.first{ $0.kind == .kiosk && distance_squared($0.p,xz(eye))<sq(18) }
        guard sun.w<0.97 || reader != nil || courtesy != nil || local || sales || arcade || vendor != nil else {return}
        var close=[(Float,V3)]()
        if let booth=vendor?.pressRoot {
            close.append((-59.5,booth.at(V3(-0.536,2.013,0.543))))
            close.append((-59.0,booth.at(V3(0.467,2.012,0.508))))
        }
        if arcade {
            for i in -1...1 {
                let pos=V3(CodShop.site.x+Float(i)*5.86,CodShop.soffit-0.225,CodShop.opening)
                close.append((Float(-33+i),pos))
            }
        }
        if sales {
            let o=v3(ComfortZone.office.p,ComfortZone.level+2.676)
            close.append((-39.5,o+V3(-2.50,0,0)))
            close.append((-39,o+V3(2.50,0,0)))
        }
        if local {
            // Each fitting is a real finite shadow emitter on Metal RT.
            // Keep the handful around the camera and the next bend,
            // including when the sky is bright outside the garage.
            var nearby=[(Float,V3,Bool)]()
            for tube in MultiStorey.tubes {
                let d=tube.emission-eye
                guard d.y > -1.32,d.y<4.2,abs(d.x)<24,abs(d.z)<24 else {continue}
                let q=length_squared(d-ahead*5.3)
                if q<sq(19.4) {nearby.append((q,tube.emission,tube.sodium))}
            }
            nearby.sort{$0.0<$1.0}
            for (i,fixture) in nearby.prefix(9).enumerated() {
                close.append((Float(-40+i)+(fixture.2 ? 0.5:0),fixture.1))
            }
        }
        if sun.w<0.97 {
            func add(_ bulb:V3) {
                let d=bulb-eye
                let dist=length_squared(d)
                if dist<sq(144) && dot(d,ahead) > -24 {close.append((dist,bulb))}
            }
            for tile in tiles where !tile.lamps.isEmpty {tile.lamps.forEach(add)}
            moving.forEach(add)
        }
        if let courtesy {close.append((-2,courtesy))}
        if let reader {close.append((-1,reader))}
        guard !close.isEmpty else {return}
        close.sort{$0.0<$1.0}
        let range=close.count>12 ? sqrt(close[12].0):144
        withUnsafeMutableBytes(of:&lamps) { storage in
            let list=storage.bindMemory(to:V4.self)
            for (index,item) in close.prefix(12).enumerated() {
                if item.0 < -50 {
                    // Press kiosks have a shallow canopy, open on three sides.
                    list[index]=V4(item.1,8)
                    continue
                }
                if item.0 < -10 {
                    // w=4 cool white, w=6 sodium. These stay outside the
                    // courtesy-light power range of 2 to 3.19.
                    list[index]=V4(item.1,item.0.rounded()==item.0 ? 4:6)
                    continue
                }
                let fade=item.0<0 ? mix(1.07,0.31,sun.w)*(1-ease(90,118,distance(item.1,eye))):
                    (1-ease(range*0.69,range,sqrt(item.0)))*(1-sun.w)
                // w ≥ 2 designates a short-range interior lamp.
                list[index]=V4(item.1,item.0 == -2 ? 2+power:fade)
            }
        }
    }
    init(_ g:Game,_ view:Viewpoint,_ quality:Quality,_ aspect:Float,_ testMode:Float=0){
        let s=g.visible
        let hour=s.hours
        let sunPitch=sin((hour-6)*pi/12)
        let azimuth=(hour-12)*pi/12
        let sunDir=unit(V3(-sin(azimuth)*0.94+0.19,max(0.16,abs(sunPitch)*0.87),-cos(azimuth)*0.67+0.28))
        let daylight=ease(-0.14,0.22,sunPitch)
        let amber=1-ease(0.09,0.67,sunPitch)
        let range:Float=quality.width>=1920 ? 112:91
        let focus=view.eye+v3(unit(xz(view.forward))*29)
        let origin=focus+sunDir*246
        let ortho=simd_float4x4(V4(1/range,0,0,0),V4(0,1/range,0,0),V4(0,0,1/512,0),V4(0,0,0,1))
        vp=view.vp(aspect)
        lightVP=ortho*look(origin,focus)
        eyeTime=V4(view.eye,s.clock)
        if distance_squared(xz(view.eye),Platers.centre)<sq(38) {
            let desk=s.boxOffice
            let energy=desk?.stage == .song ? desk?.panel.energy ?? 0:0
            studio=V4(v3(Platers.centre,Platers.level),-6-energy)
            if !quality.ray && Platers.sheltered(view.eye) {
                // Use the raster shadow map for the downstage light while
                // inside. Clip the roof, grid and lamps above the cast.
                let origin=Platers.xyz(0,0,-1.3)
                let proj=simd_float4x4(V4(1/18,0,0,0),V4(0.19/18,0.52/13,-1/7,0),
                                      V4(0,1/13,0,0),V4(0,0,5.4/7,1))
                var offset=matrix_identity_float4x4
                offset.columns.3=V4(-origin,1)
                lightVP=proj*offset
            }
        } else if distance_squared(xz(view.eye),PennyBank.centre)<sq(26) {
            studio=V4(v3(PennyBank.centre,PennyBank.level),g.change.current ? -4:-5)
        } else if let room=g.catalog.studio(xz(view.eye),134) {
            studio=V4(v3(room.origin,room.level),room.scale.x)
        } else if distance_squared(xz(view.eye),MeltShop.center)<sq(130) {
            studio=V4(g.catalog.kelham.origin,-1)
        } else if distance_squared(xz(view.eye),OldFerry.centre)<sq(134) {
            studio=V4(v3(OldFerry.centre,OldFerry.level),-3)
        } else if distance_squared(xz(view.eye),Coinage.centre)<sq(131) {
            studio=V4(v3(Coinage.centre,Coinage.level),-2)
        }
        lookFov=V4(view.forward,tan(view.fov/2))
        viewX=V4(view.horizontal,aspect)
        viewY=V4(view.vertical,quality.far)
        sun=V4(sunDir,daylight)
        weather=V4(amber,s.wet,hour,testMode)
        storm.x=s.rain
        car=V4(s.storey==nil ? g.world.groundPoint(s.pos,s.driving ? 0.79:0.16):v3(s.pos,g.catalog.standingY(s.pos,s.storey)+(s.driving ? 0.79:0.16)),s.driving ? 1:0)
        forward=V4(v3(s.direction),s.car?.model.length ?? 0)
        if let trip=g.passage {
            let motion=trip.direction*trip.underway*(trip.docking ? -1:1)
            wake=V4(trip.boat.x,trip.boat.y,motion.x,motion.y)
            car.w=0
        }
        if let h=s.helm {
            let motion=unit(s.direction*s.speed+right(s.direction)*s.slide)*ease(0.48,12,abs(s.speed))
            wake=V4(s.pos.x,s.pos.y,motion.x,motion.y)
            storm.y=h.turn/max(5.2,abs(s.speed))
            storm.z=1
        }
        if daylight<0.96 {
            for source in g.catalog.lanterns {
                let d=distance(source,view.eye)
                if d<quality.far*0.8 {
                    lantern=V4(source,(1-daylight)*(1-ease(quality.far*0.51,quality.far*0.8,d)))
                    break
                }
            }
        }
        // Attach each pool to the roof of its own car, including the unit
        // behind the player when looking through the rear-view mirror.
        func blue(_ index:Int)->V4 {
            guard index<s.law.cops.count else {return .zero}
            let cop=s.law.cops[index]
            let base=cop.p-dir(cop.yaw)*0.20
            let power:Float=0.77+0.23*cos((s.clock+Float(index)*0.427)*6.5*pi)
            return V4(v3(base,g.catalog.contactY(base)+1.55),power)
        }
        patrol=blue(0)
        if s.law.cops.count>1 {responding=(blue(1),blue(2))}
        if let aircraft=g.observer {
            spot=V4(aircraft.emitter,aircraft.intensity)
            cone=V4(aircraft.axis,Kite.aperture)
        }
        info=V4(Float(quality.shadows),Float(quality.width),Float(quality.height),s.speed)
    }
}
struct TrafficPool {
    let front,rear,forward:V3
    let power,red,distance:Float
}

extension Mesh {
    func animated(_ g:Game,_ cam:Viewpoint,_ fr:inout FrameUniforms,_ panes:Mesh?=nil,_ crowd:HallFloor?=nil,_ water:PipWater?=nil) {
        reset()
        eyeForPortraits=cam.eye
        joRig=g.dressed
        let s=g.visible,eye=xz(cam.eye)
        rackStock(g.catalog,eye)
        penrynSale(g,cam.eye)
        penrynBoat(g,cam.eye,panes)
        if let sale=s.sale {
            fishTraffic(g,sale,eye,dark:fr.lampPower>0.015)
            lastCoach(g,sale,cam,panes)
        }
        cairnCity(g.catalog,g.sheetPresentation,g.sheetMotion,cam,aspect:fr.info.y/max(1,fr.info.z),daylight:fr.sun.w)
        if let aircraft=g.observer {kite(aircraft,cam.eye,panes)}
        showroomPeople(g,cam)
        if LongStay.near(eye,248) {longStay(s,cam.eye);familyOnWater(s.clock,cam.eye)}
        if eye.y>35850 {littleLamp(g,eye)}
        if Redway.near(eye,246) {pictureShow(s,eye)}
        ferries(g,eye)
        seagulls(g.gulls,cam)
        if Canting.near(eye,335) {dancingBelle(s,cam.eye,panes);loftFlock(g,cam)}
        if TramWorks.near(eye,182) {
            let b=s.boxOffice,entry=b?.entry ?? 0
            tramMachine(b?.angle ?? pi,b?.carriage ?? 0,b?.front==true ? entry:0,b?.front==false ? entry:0,b?.shutters ?? 0,TramWorks.near(eye,54))
        }
        if distance_squared(eye,Platers.centre)<sq(30) {
            houseShow(s,cam)
            ayeRights(s,cam)
            crowd?.draw(self,g,cam)
        }
        if distance_squared(eye,PennyBank.centre)<sq(160) {liveArcade(g,cam)}
        if eye.y<2890 {harbourLife(g,eye,panes)}
        if FirthBank.near(eye,338) {
            creelFleet(s,eye)
            if distance_squared(eye,OldFerry.centre)<sq(52) {roomLife(s,eye)}
        }
        if g.passage != nil {return}
        equipment(g,eye)
        islandMarket(g,eye)
        if Scilly.owns(eye) {airTraffic(g,cam)}
        splitClub(g,eye)
        meltShop(g,eye)
        if SteelEnd.near(eye,246) {branchTrain(s,eye)}
        if s.shift != nil || s.railAge != nil {lateShift(s,g.catalog,eye,V2(g.pitch,g.lean),cam.seat != nil)}
        if SteelValley.nearby(eye,64) {stationClock(g.catalog,s.hours,eye)}
        if distance_squared(eye,Coinage.centre)<sq(124) {marketLife(g,eye)}
        peopleOnCall(g,eye)
        liftPeople(g,eye)
        let bank=BankPassengers(g,s)
        pennyPeople(g,cam,bank)
        let power=fr.lampPower
        let dark=power>0.015
        if s.tow != nil {recoveryVehicle(g,eye,dark,panes)}
        if s.cabJump != nil {cabJumpTruck(eye,s,dark,panes)}
        if let service=s.visitor {visitorMechanisms(service,eye,dark)}
        else if s.demoBook?.chair==true && distance_squared(VisitorPass.chairByBooth,eye)<sq(93) {
            var keepsake=VisitorPass()
            keepsake.chair = .byBooth
            visitorMechanisms(keepsake,eye,dark)
        }
        var pools=[TrafficPool]()
        var driverVisible=false
        if s.february != nil,let sign=g.catalog.wickPost {wickDetails(s,sign,g.catalog,cam,panes)}
        if let p=s.morning,let panes,let water {pipYard(g,p,cam,panes,water,&pools,power)}
        func drawCar(_ model:Vehicle,_ pos:V2,_ yaw:Float,_ color:Int,_ id:Int,_ owner:Bool,_ brake:Bool,_ hp:Float=100,travel:Float=0,wheelTurn:Float=0,running:Bool=true,rim:Int=0,wear:PanelWear?=nil,liveryTime:Float=0,support:MultiStorey.Support?=nil) {
            let d=distance(eye,pos)
            if d>219 && !owner {return}
            if !owner && !running,let p=s.morning,p.left==nil,!p.taken,id==p.midge,distance_squared(pos,PipCar.bay)<0.04,
               panes != nil,water != nil,distance_squared(eye,PipCar.bay)<sq(128) {return}
            let behind:Float=cam.seat==nil ? (running && dark ? 27:11):154
            if !owner && dot(pos-eye,xz(cam.forward)) < -behind {return}
            let carrier=owner ? s.carrierPose:nil
            var root=carrier?.frame(at:pos,yaw:yaw) ??
                Chassis.frame(g.catalog,pos,yaw,model,owner || d<42,owner ? s.storey:support)
            if id==Platers.cabID && distance_squared(pos,TramWorks.axle)<sq(9) {
                let radial=distance(pos,TramWorks.axle)
                root.p.y+=0.105*(1-ease(2.9,6.14,radial))
            } else if id==Platers.truckID {root.p.y+=0.125}
            let movement=owner ? V2(g.pitch,g.lean):.zero
            let display=model == .van && cam.skipper?.id==id ? cam.skipper:nil
            let skipper=display?.drawPose ?? (id==SaleRoom.vanID ? s.deliveryPose:nil)
            let driverParcel=owner && cam.seat != nil && skipper?.cab != nil
            let parcelLevel=driverParcel ? 0:Skipper.Cab.level(d)
            if !owner || cam.seat==nil || driverParcel {
                let win = id==PennyBank.car && model == .classic ? bank.rider:nil
                let cargo = id==PennyBank.van && model == .van && bank.cargo &&
                    d<29 && dot(eye-pos,dir(yaw)) < -2.57
                let close=owner || d<(model == .wren ? 31:15) || ((win != nil || s.buyer(id) != nil) && d<54) || cargo
                let lod=skipper?.cab != nil ? parcelLevel:close ? 0:d<54 ? 1:2
                let hasTrim=skipper?.cab != nil ? lod<2:close
                var trim:CarTrim?
                if hasTrim,let panes,let cut=cargo ? BodySkin.pennyVan:BodySkin.fleet[model.rawValue] {
                    let previous=owner ? g.displacedDrivers.first{$0.car.id==id && $0.exitTransfer != nil}:nil
                    let between=owner && previous==nil && g.displacementBlocksEntry
                    let change=previous?.exitTransfer ?? g.transfer.flatMap{a in
                        a.car.id==id && a.entering==owner && (owner || (!running && distance_squared(a.car.p,pos)<0.01)) ? a:nil
                    }
                    if change != nil {driverVisible=true}
                    trim=CarTrim(cut,panes,s,between ? nil:change,owner,running && !between,id,previous?.driverID,
                                 win:win,pennyLoad:cargo,detail:skipper?.cab != nil ? lod:d<19 ? 0:1)
                    trim?.skipperDriver=driverParcel
                }
                let evidence=model == .cairn ? CarEvidence(s,id):nil
                if trim?.change==nil && !owner {trim?.exam=evidence?.angle ?? 0}
                motor(model,color,root,detail:lod,steer:owner ? s.steer:wheelTurn,spin:owner ? g.tireSpin:travel/0.35,stop:brake,lights:running && dark && !(owner && s.quietCairn),time:s.clock+liveryTime,hp:hp,number:id,suspension:movement,cab:trim,rim:rim,wear:wear,skipper:skipper)
                if id==SaleRoom.vanID && d<90 {
                    marketCargo(g,Chassis(root,movement,0,0).shell,cam.eye,d<21 ? 0:d<50 ? 1:2,
                                cab:skipper?.cab,drawBirds:display?.birds==nil)
                }
                if let evidence,let trim {
                    telltales(Chassis(root,movement,0,0).shell,evidence,trim,d)
                }
                if model == .cairn && d<61 && CairnSheets.saleBit(id) != nil {
                    cairnSaleCard(Chassis(root,movement,0,0).shell)
                }
                if model == .hatch,id == VisitorPass.loanID,let service=s.visitor,service.chair != .absent {
                    visitorRack(Chassis(root,movement,0,0).shell,service,eye)
                }
                if let box=s.job?.flowers,owner || trim?.change?.entering==false {
                    flowerRack(root,model,box,movement)
                }
            }
            if id==s.ladyCar && (owner || !running) && d<35 {
                pipLadySeat(Chassis(root,movement,0,0).shell,panes:panes,detail:d<17 ? 0:1)
            }
            if let flock=display?.birds {
                lotGulls(flock,shell:Chassis(root,movement,0,0).shell,eye:cam.eye)
            }
            guard running && ((dark && !(owner && s.quietCairn)) || brake) && (owner || d<58),let rig=LampRig.fleet[model.rawValue] else {return}
            let shell=Chassis(root,movement,0,0).shell
            let (left,rightLamp,rear)=rig.emitters(shell,model.length)
            let red:Float=brake ? 0.38+0.62*power:0.27*power
            if owner {
                fr.beamL=V4(left,s.quietCairn ? 0:power)
                let warmth:Float=model == .rally || model == .classic ? 1:model == .coupe || model == .patrol ? 0:0.54
                fr.beamR=V4(rightLamp,warmth)
                fr.across=V4(shell.x,rig.back.x)
                fr.rear=V4(rear,red)
                fr.forward=V4(shell.z,model.length)
            } else {
                pools.append(TrafficPool(front:(left+rightLamp)*0.5,rear:rear,forward:shell.z,power:power,red:red,distance:d))
            }
        }
        for c in s.parked where abs(c.p.y-eye.y)<214 && abs(c.p.x-eye.x)<214 {drawCar(c.model,c.p,c.yaw,c.color,c.id,false,false,c.hp,running:false,rim:c.rimID,wear:c.wear,support:c.storey)}
        for c in g.traffic where c.cairnSaleID==nil || g.sheetScene.mode == .comfort {
            drawCar(c.model,c.p,c.yaw,c.color,c.cairnSaleID ?? Int((c.wanted-0.8)*1300)+530,
                    false,c.braking,travel:c.travelled,wheelTurn:c.wheelTurn)
        }
        for (i,c) in s.law.cops.enumerated() {
            drawCar(.patrol,c.p,c.yaw,0xe3e9e7,0,false,false,travel:c.travelled ?? 0,
                    wheelTurn:c.wheelTurn ?? 0,liveryTime:Float(i)*0.427)
        }
        fr.lightTraffic(pools)
        let press=SellerLife.localPlaces(g.catalog.paperPlaces,eye:eye)
        paperPrint(g,cam,press)
        drawBiscuitTins(g,cam)
        paperSellers(g,cam,press)
        let reader=s.law.level==0 ? SellerLife.reader(g.catalog,places:press,people:g.people,eye:eye) { i in
            g.cornerGlance(g.people[i]) != nil
        }:nil
        for (i,ped) in g.people.enumerated() {
            let d=distance_squared(ped.p,eye)
            if d>sq(86) || dot(ped.p-eye,xz(cam.forward)) < (cam.seat==nil ? -6 : -63) {continue}
            // Passing pedestrians glance at the player without changing
            // their walking direction, gait, collision or navigation.
            var glance:Float=0
            let toward=s.pos-ped.p
            if d<sq(25) && length_squared(toward)<sq(9) {
                let turn=angle(yawOf(toward)-ped.yaw)
                let interest=(1-ease(3,9,length(toward)))*(1-ease(1.78,2.46,abs(turn)))
                let glancePeriod=sin(1.16*s.clock+Float(ped.clothing)*1.415)
                let attention=ped.panic>0 ? 1:ease(0.52,0.93,glancePeriod)
                glance=clamp(turn,-0.68,0.68)*interest*attention
            }
            if let talk=g.cornerGlance(ped) {glance=mix(glance,talk.angle,talk.weight)}
            let paper=reader.flatMap{ $0.walker==i ? OpeHand.newspaper($0.hands):nil }
            human(v3(ped.p,g.catalog.contactY(ped.p)+0.006),ped.yaw,ped.phase,ped.strideSpeed,ped.clothing,ped.height,
                  detail:d<sq(28),time:s.clock,glance:paper==nil ? glance:0,prop:paper)
        }
        if g.displacementBlocksEntry,let waiting=g.transfer,
           distance_squared(eye,waiting.person)>sq(0.43) {
            let p=waiting.person
            human(v3(p,g.catalog.contactY(p)+0.008),waiting.yaw,0,0,0,1.02,hero:true,time:s.clock)
        }
        for former in g.displacedDrivers {
            guard let a=former.pose else {continue}
            let d=distance_squared(a.p,eye)
            guard d<sq(86),dot(a.p-eye,xz(cam.forward)) > -6 else {continue}
            let kind=abs(a.driverID)%4
            guard let actor=ArtLibrary.shared?["walker"+String(kind),d<sq(28) ? 0:1] else {continue}
            let root=Basis(v3(a.p,g.catalog.contactY(a.p)+0.006),a.yaw)
            pose(actor,root,a.phase,a.pace,0,CarTrim.wardrobe(a.driverID,a.model),s.clock,
                 a.glance,nil,nil,false,nil,Portrait.local(kind),abs(a.driverID))
        }
        plover(s,g.catalog,eye,&fr,power,g.mounting)
        if s.aboard {pilotLaunch(s,panes)}
        else if let player=s.car {drawCar(player.model,s.pos,s.yaw,player.color,player.id,true,g.brakeLights && g.littleLight==nil,player.hp,running:g.littleLight==nil,rim:player.rimID,wear:player.wear)}
        else if let fit=g.fitting {
            joFitting=fit.duration
            human(v3(fit.stall.spot,fit.stall.spotY+0.008),fit.stall.yaw+fit.yaw,0,0,0,1.02,
                  hero:true,time:s.clock+fit.duration,glance:0.22*sin(1.34*fit.duration))
            joFitting=nil
        }
        else if let title=s.morning,title.holding,let actor=ArtLibrary.shared?[joRig.coat.asset,0] {
            let grip=PipLadder.braceMarks(PipStage.steps(g.catalog))
            let ground=v3(s.pos,g.catalog.contactY(s.pos)+0.008)
            let base=Basis(ground,s.yaw).scaled(V3(repeating:1.02))
            let w=ease(0.01,0.92,title.support)
            let hands=(left:lerp(base.at(V3(-0.3,0.86,0.04)),grip.leftHand,w),
                       right:lerp(base.at(V3(0.3,0.86,0.04)),grip.rightHand,w))
            pose(actor,base,0,0,0,joRig.fabric,s.clock,0,nil,nil,false,nil,.courier,0,palms:hands)
        }
        else if let p=s.morning,let subject=p.subject(s,g.catalog),
                let actor=ArtLibrary.shared?[joRig.coat.asset,0],g.lens==nil,g.reader==nil,
                s.answering<0.01 && !driverVisible {
            // An insert from Jo's eyes must not look out through the coat.
            if distance_squared(s.pos,eye)>0.155 || abs(cam.eye.y-subject.neck.p.y)>0.72 {
                pose(actor,subject.feet,0,0,0,joRig.fabric,s.clock,quiet:subject)
            }
        }
        else if s.morning?.waking != true && !(s.february?.visit != nil && cam.streetInsert) && !cam.salesInsert && s.sale?.hidden != true && g.reader?.source==nil && g.biscuitPage==nil && !s.cycling && !s.seatedAtDesk && !s.atGig && (!PennyBank.inside(s.pos) || distance_squared(s.pos,eye)>sq(0.78)) && s.shift?.insert==nil && g.mounting==nil && !s.atDeck && !s.atScope && !s.atOche && !g.change.viewing && g.recorder==nil && g.lens==nil && !driverVisible && (distance_squared(s.pos,eye)>0.1521 || abs(cam.eye.y-g.catalog.standingY(s.pos,s.storey))>2.24) {human(v3(s.pos,g.catalog.standingY(s.pos,s.storey)+s.lift+0.008),s.yaw,s.stepPhase,length(s.velocity),0,1.02,hero:true,jump:s.lift,time:s.clock,carry:s.job?.flowers,staff:s.shift != nil && s.job?.stage==2,prop:s.answering>0.01 ? .handset(s.answering):nil)}
        t = .identity
        for d in g.dust {
            crown(d.p,V3(repeating:d.size*min(1,d.life*4)),d.color,4,d.luminous ? .glow:.matte)
        }
    }
}

extension Camera {
    private func tyreCamera(_ g:Game,_ step:Mounting,_ from:Viewpoint,_ last:Viewpoint)->Viewpoint {
        let s=g.visible
        let point=s.plover.stand ?? s.pos,axis=s.cycling ? s.yaw:s.plover.parkedYaw
        let pivot=v3(point,g.catalog.standingY(point,s.plover.storey)+0.94)
        guard distance_squared(from.eye,pivot)<sq(10) else {return last}
        // If the camera was pressed against a shop window, start with
        // the rear view. A short orbit here cuts through the rider.
        let blocked=distance_squared(xz(from.eye),point)<sq(2.3)
        let first=blocked ? last:from
        let a=xz(first.eye-pivot),b=xz(last.eye-pivot)
        let start=yawOf(a)
        let arc=ease(0,1,step.time)
        let focus=sq(sin(pi*step.time))
        let angle=start+angle(yawOf(b)-start)*arc
        let side=right(dir(axis))*step.side
        let inside=g.catalog.clearForFoot(point+side*1.721,0.412)
        let aim=unit(dir(angle)+side*focus*(inside ? 0.51:-0.35))
        let r=mix(length(a),length(b),arc)
        var eye=pivot+v3(aim*mix(r,min(3.35,r),focus))
        eye.y=mix(mix(first.eye.y,last.eye.y,arc),pivot.y+0.923,focus)
        for i in 1...21 {
            let u=Float(i)/21
            let q=lerp(pivot,eye,u)
            if let walls=g.catalog.walls[Tile(xz(q),32)],walls.contains(where:{($0.screensCamera) && $0.base+$0.maxHeight>q.y && $0.shape.distanceTo(xz(q))<0.15}) {
                eye=lerp(pivot,eye,max(0.096,u-0.07))
                break
            }
        }
        let centre=lerp(first.target,last.target,arc)
        let target=lerp(centre,pivot+v3(side*0.21),max(focus,blocked ? 1-arc:0))
        return Viewpoint(eye:MultiStorey.camera(pivot,eye),target:target,fov:mix(mix(first.fov,last.fov,arc),0.844,focus))
    }
    // Interpolate around the car to avoid cutting straight through the
    // roof when the player approaches from an opposing direction.
    private func doorCamera(_ g:Game,_ move:VehicleTransfer,_ first:Viewpoint,_ last:Viewpoint)->Viewpoint {
        let s=g.visible,car=move.car
        let p=move.entering ? s.pos:car.p,yaw=move.entering ? s.yaw:car.yaw
        let frame=Chassis.frame(g.catalog,p,yaw,car.model,true,car.storey)
        let d=DoorShape(car.model)
        if car.model == .wren && !move.walking {
            return busDoorCamera(g,move,frame,last)
        }
        let shoulder=frame.at(V3(move.side*0.62,d.hip.y+0.273,d.hip.z))
        let centre=frame.at(V3(0,d.hip.y+0.324,d.hip.z))
        let t=move.time
        let start=first.seat==nil && distance_squared(first.eye,centre)<sq(14) && distance_squared(xz(first.eye-centre),.zero)>sq(1.5) ? first:last
        let a=xz(start.eye-centre),b=xz(last.eye-centre)
        let begin=yawOf(a),end=yawOf(b)
        let u=ease(0.008,1,t)
        let focus=ease(0.008,0.32,move.seated)*(1-ease(0.54,1,move.seated))
        let arc=begin+angle(end-begin)*u
        // A modest shoulder offset keeps the opening visible from the
        // default chase view. Large manual orbits retain their side.
        let lateral=dot(dir(arc),right(dir(yaw)))*move.side
        let arm=move.side*focus*clamp(0.41-lateral,0,0.5)
        let heading=dir(arc)+right(dir(yaw))*arm
        let radius=mix(length(a),length(b),u)
        let boom=mix(radius,min(radius,d.tall ? 5.5:4.45),focus)
        var eye=centre+v3(unit(heading)*boom)
        let normalY=mix(start.eye.y,last.eye.y,u)
        eye.y=mix(normalY,centre.y+(d.tall ? 1.33:1.1),focus)
        let forward=lerp(start.target,last.target,u)
        let follow=move.walking ? ease(0,0.32,move.metres)*(1-ease(move.walk.total-0.5,move.walk.total,move.metres)):0
        let walker=frame.at(v3(move.walk.point(move.metres),1.06))
        let target=lerp(lerp(forward,walker,follow*0.63),shoulder,focus)
        for j in 1...16 {
            let a=Float(j)/16
            let hit=lerp(centre,eye,a)
            if let walls=g.catalog.walls[Tile(xz(hit),32)],walls.contains(where:{($0.screensCamera) && $0.base+$0.maxHeight+0.51>hit.y && $0.shape.distanceTo(xz(hit))<0.18}) {
                eye=lerp(centre,eye,max(0.09,a-0.09))
                break
            }
        }
        eye.y=max(eye.y,g.catalog.contactY(xz(eye))+0.49)
        let fov=mix(start.fov,last.fov,u)
        return Viewpoint(eye:MultiStorey.camera(centre,eye),target:target,fov:mix(fov,0.939,focus),bank:mix(start.bank,last.bank,u))
    }
}

extension Camera {
    // A pivot at the vehicle centre can travel through the high roof of
    // the saloon. Stay on the pavement side of the sill while it opens.
    private func busDoorCamera(_ g:Game,_ action:VehicleTransfer,_ frame:Basis,_ last:Viewpoint)->Viewpoint {
        let s=action.side
        let near=action.sliding
        let z:Float=near ? WrenCab.threshold.z:2.17
        let focus=ease(0.06,0.46,action.seated)
        let target=frame.at(V3(s*mix(1.61,0.92,focus),mix(1.12,1.37,focus),z))
        let from=frame.at(V3(s*1.67,1.42,z))
        let aim=frame.at(V3(s*mix(3.73,3.98,focus),mix(1.84,1.96,focus),z-(near ? 2.88:3.04)))
        // Shorten the camera arm from the step if there is a bench or post.
        var eye=aim
        for i in 1...24 {
            let u=Float(i)/24,q=lerp(from,aim,u)
            if g.catalog.walls[Tile(xz(q),32)]?.contains(where:{
                $0.screensCamera && $0.base+$0.maxHeight+0.27>q.y && $0.shape.distanceTo(xz(q))<0.24
            })==true {
                eye=lerp(from,aim,max(0.12,u-0.086))
                break
            }
        }
        let step=action.entering ? ease(0.78,1,action.seated):1-ease(0,0.184,action.seated)
        if step>0 {
            // Lift the view before swinging over the roof into chase mode.
            let raise:Float=action.entering ? 1.73*sin(pi*step):0
            eye=lerp(eye,last.eye,step)+up*raise
        }
        let at=lerp(target,last.target,step)
        let fov=mix(near ? 0.809:0.822,last.fov,step)
        return Viewpoint(eye:eye,target:at,fov:fov,bank:last.bank*step)
    }
}

extension Camera {
    // A second pip turns the lens round. Stay broadside when Jo uses the
    // rubber horn on foot. A car further away can fill the other half of
    // the frame with a much smaller offset from the lamp.
    func coastView(_ g:Game,_ shot:SmallLight)->Viewpoint? {
        let c=g.catalog,post=SmallLight.post(c)
        let pos=shot.start,range=distance(post,pos)
        let f=range<0.01 ? V2(0,1):unit(post-pos)
        let h=c.contactY(post),lamp=v3(post,h+1.39)
        let subject=v3(pos,c.contactY(pos)+(shot.driving ? 0.96:1.08))
        let long=shot.driving && g.state.car?.model == .wren
        let t=shot.age/shot.end
        let away=(shot.driving ? mix(1.35,3.38,ease(2,11,range)):0.29)-0.21*t
        let side:Float=long ? 5.20:shot.driving ? mix(3.92,2.55,ease(2,11,range)):3.28
        let floor=0.24*ease(3.7,15,range)
        let height:Float=(long ? 2.75:shot.driving ? 1.71:1.39)+floor
        func open(_ eye:V3,_ point:V3)->Bool {
            let count=Int(ceil(distance(eye,point)*1.55))
            for i in 0..<count {
                let q=lerp(eye,point,Float(i)/Float(count)),p=xz(q)
                if c.contactY(p)>q.y-0.115 {return false}
                if let walls=c.walls[Tile(p,32)],walls.contains(where:{
                    $0.type != 14 && ($0.screensCamera || $0.maxHeight>1.3) &&
                    $0.base+$0.maxHeight>q.y && $0.shape.distanceTo(p)<0.12
                }) {return false}
                for car in g.state.parked where distance_squared(car.p,p)<64 {
                    if car.box.distanceTo(p)<0.17 && c.contactY(car.p)+1.58>q.y {return false}
                }
            }
            return true
        }
        for sign:Float in [1,-1] {
            let place=post+away*f+right(f)*(side*sign)
            let eye=v3(place,h+height)
            if !open(eye,lamp) || !open(eye,subject) {continue}
            let between=unit(lamp-eye)+unit(subject-eye)
            let fov:Float=long ? 0.91:shot.driving ? 0.788:0.871
            return Viewpoint(eye:eye,target:eye+between*3.4,fov:fov)
        }
        return nil
    }
}

extension Camera {
    // Three sight lines clear the parked getaway car, the hedge and the
    // crossing sign. Cuts follow the two actors, including a wait for traffic.
    static func blueGate(_ b:ChangeRun,_ lane:KeastLane,_ actors:KeastCrossing.Pose)->Viewpoint {
        let frame=lane.frame,clock=b.curtain
        let host=frame.local(v3(actors.keast.p)),hx=host.x
        func take(_ eye:V3,_ target:V3,_ fov:Float)->Viewpoint {
            Viewpoint(eye:frame.world(eye),target:frame.world(target),fov:fov)
        }
        if let win=actors.win {
            let wx=frame.local(v3(win.p)).x
            if clock<3.1 {
                let drift=ease(0,3.1,clock)
                return take(V3(-1.747,1.39,2.77-drift*0.482),V3(wx,1.045,0.41),0.738)
            }
            if clock<6.16 {
                return take(V3(hx-3.422,1.318,2.622),V3(hx,1.125,-0.544),0.704)
            }
            if clock<14.55 {
                let middle=(wx+hx)*0.5
                let apart=abs(wx-hx)
                return take(V3(middle-0.78,1.529+apart*0.12,4.52+apart*0.53),V3(middle,1.094,0),0.839)
            }
            let drift=ease(14.55,19.4,clock)
            return take(V3(4.161+drift*0.47,1.456,1.184),V3(6.524,1.271,-0.047),0.721)
        }
        if clock<5.72 {
            return take(V3(3.464,1.597,3.573),V3(5.71,1.087,-0.23),0.731)
        }
        let pan=ease(5.72,16,clock)
        return take(V3(5.668,1.624,2.853-pan*0.825),V3(6.526,1.321,-0.324),0.796)
    }
}
