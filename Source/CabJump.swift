import Foundation
import simd

/// The temporary Blackbird transporter at Meridian's V8 exit. World
/// positions are planar; the profile and airborne state carry actual y.
struct CabJump:Codable,Equatable {
    enum Phase:String,Codable {case ready,climbing,airborne,landing,finished}
    enum Grade:String,Codable {case clean,rough}
    enum Event:Equatable {case misaligned(Float),shortRun,takeoff,touchdown(Grade,Float)}

    struct Pose:Codable,Equatable {
        var y,pitch,roll:Float
        var valid:Bool {
            (12...27).contains(y) && abs(pitch)<=0.87 && abs(roll)<=0.45
        }
        func blended(from old:Pose,_ t:Float)->Pose {
            Pose(y:mix(old.y,y,t),pitch:mix(old.pitch,pitch,t),roll:mix(old.roll,roll,t))
        }
    }
    struct Motion {
        var p:V2
        var yaw,speed,slide:Float
        var forward:V2 {dir(yaw)}
        var velocity:V2 {forward*speed+right(forward)*slide}
    }
    struct Flight:Codable,Equatable {
        let launchSpeed:Float
        var along,across,up:Float
        var elapsed:Float=0
        var grazed=false
        var gravity:Float {CabJump.flightGravity(launchSpeed)}
        var valid:Bool {
            (9...85).contains(launchSpeed) && (8...19).contains(along) && abs(across)<=4 &&
                abs(up)<=19 && (0...3.8).contains(elapsed)
        }
    }
    struct Output {
        var motion:Motion
        var event:Event?
    }

    let carID:Int
    var phase:Phase = .ready
    var pose:Pose?
    var flight:Flight?
    var result:Grade?
    var rollout:Float=0
    var needsSpace=false
    var launchMPH:Float?
    var landingMPH:Float?

    static let centre=V2(5846.35,MultiStorey.centre.y)
    static let yaw=pi*0.5
    static let heading=V2(1,0),side=V2(0,-1)
    static let hinge:Float = -3.55,bedHeight:Float=1.12,skidLength:Float=4.40
    static let hingeY=MultiStorey.datum+(15.104-MultiStorey.datum)*(centre.x+hinge-MultiStorey.opening(.east).x)/19.3
    static let grade:Float=0.70
    static let crest:Float=0.32,cabStart:Float=0.69,cabEnd:Float=3.64,cabTop:Float=3.17
    static let railHalf:Float=1.23
    static let minimum:Float=10.93
    static let cleanSpeed:ClosedRange<Float> = 28...36
    static let gravity:Float=13.0
    static func clean(_ mph:Float)->Bool {cleanSpeed.contains(mph.rounded())}
    static func flightGravity(_ speed:Float)->Float {speed*2.23694<27.5 ? 11.65:gravity}

    /// The skid toe rests on the same graded east apron as the truck.
    static let rampPitch:Float={
        let spot=centre.x+hinge-skidLength-MultiStorey.opening(.east).x
        let footY=MultiStorey.datum+(15.104-MultiStorey.datum)*spot/19.3
        return asin((bedHeight+hingeY-footY)/skidLength)
    }()
    static let toe=hinge-skidLength*cos(rampPitch)
    static let toeY=hingeY+bedHeight-skidLength*sin(rampPitch)
    static let landingBand:ClosedRange<Float> = 5867.8...5869.8
    static let barriers:[OBB]=[-1 as Float,1].map { s in
        OBB(at(s*3.39,-4.89),V2(2.28,3.65),yaw)
    }
    static let truckBox=OBB(centre,V2(2.37,7.25),yaw)
    static let skidBox=OBB(at(0,(toe+hinge)*0.5),V2(2.42,hinge-toe),yaw)
    static let footBoxes=[truckBox,skidBox]+barriers

    static func at(_ across:Float,_ along:Float)->V2 {centre+side*across+heading*along}
    static func local(_ p:V2)->V2 {V2(centre.y-p.y,p.x-centre.x)}
    @inline(__always) static func near(_ p:V2,_ margin:Float=0)->Bool {
        abs(p.x-centre.x-7.6)<16+margin && abs(p.y-centre.y)<5+margin
    }

    static func surface(_ z:Float,_ ground:Float)->Float {
        if z<=toe {return ground}
        if z<=hinge {return toeY+(z-toe)*tan(rampPitch)}
        let metres=z-hinge,blend:Float=0.67
        let transition=min(metres,blend)
        let initial=tan(rampPitch),rise=initial*transition+(grade-initial)*sq(transition)/(2*blend)
        return hingeY+bedHeight+rise+grade*max(0,metres-blend)
    }

    // The axle line keeps the wheels planted through the change of
    // gradient. Correct for rolling radius and projected wheelbase.
    static func supported(_ p:V2,_ yaw:Float,_ ground:(V2)->Float)->Pose {
        let longitudinal=dir(yaw)
        let axle=CairnSix.frontAxle
        let projected=dot(longitudinal,heading)
        var pitch:Float=0,y=ground(p)
        for _ in 0..<4 {
            let reach=axle*cos(pitch)
            let front=surface(p.x-centre.x+reach*projected,ground(p+longitudinal*reach))
            let rear=surface(p.x-centre.x-reach*projected,ground(p-longitudinal*reach))
            pitch=asin(clamp((front-rear)/(2*axle),-0.71,0.71))
            y=(rear+front)*0.5+CairnSix.tyreRadius*(1-cos(pitch))
        }
        return Pose(y:y,pitch:pitch,roll:0)
    }

    /// Clearance of the underside only over the cab's actual footprint.
    /// Clip the inclined rectangle, so a raised bonnet can't conceal a
    /// low tail over the rack after the car has left the rail.
    static func cabClearance(_ motion:Motion,_ pose:Pose)->Float {
        guard abs(motion.p.y-centre.y)<4 && (cabStart-2.85...cabEnd+2.85).contains(motion.p.x-centre.x)
              else {return 99}
        let f=motion.forward,r=right(f),cp=cos(pose.pitch),sp=sin(pose.pitch)
        let cb=cos(pose.roll),sb=sin(pose.roll)
        let xAxis=v3(r*cb-f*sp*sb,cp*sb)
        let yAxis=v3(-r*sb-f*sp*cb,cp*cb)
        let zAxis=v3(f*cp,sp)
        let centre=v3(motion.p,pose.y)
        var polygon=[V3]()
        for offset in [V2(-1,-1),V2(-1,1),V2(1,1),V2(1,-1)] {
            polygon.append(centre+xAxis*(offset.x*CairnSix.width*0.47)+yAxis*0.09+zAxis*(offset.y*CairnSix.length*0.48))
        }
        func clip(_ axis:Int,_ boundary:Float,_ sign:Float) {
            guard var previous=polygon.last else {return}
            var kept=[V3]()
            var a=(previous[axis]-boundary)*sign
            for next in polygon {
                let b=(next[axis]-boundary)*sign
                if a*b<0 {kept.append(lerp(previous,next,a/(a-b)))}
                if b>=0 {kept.append(next)}
                a=b;previous=next
            }
            polygon=kept
        }
        clip(0,Self.centre.x+cabStart,1)
        clip(0,Self.centre.x+cabEnd,-1)
        clip(2,Self.centre.y-1.23,1)
        clip(2,Self.centre.y+1.23,-1)
        return (polygon.map(\.y).min() ?? 113)-hingeY-cabTop
    }

    var active:Bool {phase == .climbing || phase == .airborne || phase == .landing}
    var elevated:Bool {phase == .airborne || (phase == .climbing && (pose?.y ?? 0)>Self.hingeY+0.56)}
    var valid:Bool {
        carID>=0 && (0...0.75).contains(rollout) &&
        (pose?.valid ?? true) && (flight?.valid ?? true) &&
        (phase == .airborne)==(flight != nil) &&
        (phase == .airborne || phase == .climbing || phase == .landing)==(pose != nil) &&
        (phase == .landing || phase == .finished)==(result != nil) &&
        (launchMPH.map{(0...192).contains($0)} ?? true) && (landingMPH.map{(0...192).contains($0)} ?? true)
    }

    func shown(from old:CabJump?,_ t:Float)->CabJump {
        guard let old,old.carID==carID,let from=old.pose,let to=pose else {return self}
        var display=self
        display.pose=to.blended(from:from,t)
        return display
    }

    static func footPush(_ p:V2,_ radius:Float)->V2 {
        guard near(p,radius) else {return .zero}
        return footBoxes.reduce(.zero){ shift,shape in shift+shape.push(p+shift,radius:radius) }
    }

    static func obstruction(_ box:OBB,fullTruck:Bool=false)->Bool {
        guard near(box.p,box.half.x+box.half.y) else {return false}
        let solids=fullTruck ? footBoxes:barriers
        return solids.contains{$0.penetration(box)>0.006}
    }

    private static func carBox(_ value:Motion)->OBB {
        OBB(value.p,V2(CairnSix.width,CairnSix.length),value.yaw)
    }

    mutating func ground(from previous:Motion,to proposed:Motion,dt:Float,floor:(V2)->Float)->Output {
        if phase == .landing {
            rollout=max(0,rollout-dt)
            if rollout>0,let lift=pose {
                let y=floor(proposed.p)
                pose=Pose(y:mix(lift.y,y+0.009,min(1,dt*12)),pitch:mix(lift.pitch,0,min(1,dt*12)),roll:mix(lift.roll,0,min(1,dt*12)))
            } else {phase = .finished;pose=nil}
            return Output(motion:proposed)
        }
        if phase == .finished {
            if Self.obstruction(Self.carBox(proposed),fullTruck:true) {
                return Output(motion:Motion(p:previous.p,yaw:previous.yaw,speed:0,slide:0))
            }
            return Output(motion:proposed)
        }
        guard phase == .ready || phase == .climbing else {return Output(motion:proposed)}
        guard Self.near(proposed.p,3) || phase == .climbing else {return Output(motion:proposed)}
        let local=Self.local(proposed.p)
        let turn=angle(proposed.yaw-Self.yaw)
        let front=local.y+CairnSix.frontAxle*cos(turn)
        let funnel=local.y>Self.toe-3.2 && local.y<Self.crest+1 && abs(local.x)<2.25 && cos(turn)>0.35
        let railArrival=abs(local.x+sin(turn)*CairnSix.frontAxle)
        let linedUp=funnel && railArrival<0.58 && abs(turn)<0.28
        var move=proposed
        if Self.obstruction(Self.carBox(proposed)) ||
            (!linedUp && phase == .ready && Self.obstruction(Self.carBox(proposed),fullTruck:true)) {
            return reject(previous,proposed)
        }
        if phase == .ready {
            if front<Self.toe-0.45 {needsSpace=false}
            guard linedUp && front>Self.toe && proposed.speed>=0 else {return Output(motion:proposed)}
            phase = .climbing
        }
        if front<=Self.toe-0.12 && proposed.speed<=0 {
            phase = .ready;pose=nil;needsSpace=false
            return Output(motion:proposed)
        }
        // The bolt-on tread caps and guide lips give a little room for
        // corrections, then contain the tyres. There's no snap to centre.
        let measured=clamp(turn,-0.20,0.20)
        let railLimit=max(0.10,0.38-abs(sin(measured))*CairnSix.frontAxle)
        guard abs(local.x)<0.93 && abs(turn)<0.46 else {return reject(previous,proposed)}
        move.p=Self.at(clamp(local.x,-railLimit,railLimit),local.y)
        move.yaw=Self.yaw+measured
        move.slide*=0.62
        let support=Self.supported(move.p,move.yaw,floor)
        let projected=CairnSix.frontAxle*cos(support.pitch)*cos(measured)
        if Self.local(move.p).y+projected>=Self.crest-0.015 && move.speed>=0 {
            let forward=dot(move.velocity,Self.heading)
            let clear=Self.cabClearance(move,support)
            if forward<Self.minimum || clear<0.07 {
                move=Motion(p:previous.p,yaw:previous.yaw,speed:0,slide:0)
                pose=Self.supported(move.p,move.yaw,floor)
                let event:Event?=needsSpace ? nil:.shortRun
                needsSpace=true
                return Output(motion:move,event:event)
            }
            let style=sat((forward-Self.minimum)/7)
            let landingX=forward*2.23694<27.5 ? 5866.52:mix(Self.landingBand.lowerBound,Self.landingBand.upperBound,style)
            let along=min(forward,17.55)
            let time=(landingX-move.p.x)/along
            let rise=support.y-floor(V2(landingX,move.p.y))
            let upward=(0.5*Self.flightGravity(forward)*sq(time)-rise)/time
            flight=Flight(launchSpeed:forward,along:along,across:clamp(dot(move.velocity,Self.side),-1.15,1.15),up:upward)
            phase = .airborne
            launchMPH=forward*2.23694
            pose=support
            return Output(motion:move,event:.takeoff)
        }
        if proposed.speed<0 && front<Self.crest-0.58 {needsSpace=false}
        pose=support
        return Output(motion:move)
    }

    private mutating func reject(_ old:Motion,_ attempted:Motion)->Output {
        let speed=abs(attempted.speed)
        let event:Event?=needsSpace ? nil:.misaligned(clamp((speed-3.2)*0.62,0,9))
        needsSpace=true
        let backed=attempted.speed>0 ? -min(1.85,speed*0.17):0
        return Output(motion:Motion(p:old.p,yaw:old.yaw,speed:backed,slide:0),event:event)
    }

    mutating func fly(_ from:Motion,dt:Float,steer:Float,brake:Bool,floor:(V2)->Float)->Output {
        guard phase == .airborne,var air=flight,var here=pose else {return Output(motion:from)}
        air.elapsed+=dt
        let around=Self.local(from.p)
        let trim=clamp(steer,-1,1)*ease(0.14,0.62,air.elapsed)
        air.across+=clamp(trim*2.65-air.across,-dt*4.55,dt*4.55)
        let shift=clamp(around.x+air.across*dt,-2.22,2.22)
        air.across=(shift-around.x)/dt
        let p=Self.at(shift,around.y+air.along*dt)
        let desired=Self.yaw+trim*0.227+air.across*0.032
        let yaw=from.yaw+angle(desired-from.yaw)*min(1,dt*7.4)
        let forward=dir(yaw)
        let velocity=Self.heading*air.along+Self.side*air.across
        var output=Motion(p:p,yaw:yaw,speed:dot(velocity,forward),slide:dot(velocity,right(forward)))
        here.y+=air.up*dt-air.gravity*sq(dt)*0.5
        air.up-=air.gravity*dt
        let trimPitch=clamp(atan2(air.up,air.along)*0.65-0.07*(brake ? 1:0),-0.245,0.42)
        here.pitch=mix(here.pitch,trimPitch,min(1,dt*8.9))
        here.roll=mix(here.roll,-trim*0.105,min(1,dt*5.5))
        let clearance=Self.cabClearance(output,here)
        if clearance<0.065 {
            here.y+=0.065-clearance
            air.grazed=true
        }
        let reach=CairnSix.frontAxle*cos(here.pitch)
        let yFront=floor(p+forward*reach)-sin(here.pitch)*CairnSix.frontAxle
        let yRear=floor(p-forward*reach)+sin(here.pitch)*CairnSix.frontAxle
        if air.up<=0 && here.y<=max(yFront,yRear)+0.009 {
            let mph=air.launchSpeed*2.23694
            let grade:Grade=Self.clean(mph) && !air.grazed && abs(here.roll)<0.094 ? .clean:.rough
            let velocityLoss:Float=grade == .clean ? 0.986:0.79
            output.speed*=velocityLoss
            output.slide*=grade == .clean ? 0.53:0.78
            here.y=max(yFront,yRear)+0.009
            landingMPH=output.speed*2.23694
            result=grade;phase = .landing;rollout=0.24;flight=nil;pose=here
            let outside=max(0,28-mph,mph-36)
            let damage:Float=grade == .clean ? 0:clamp(6+outside*0.85+(air.grazed ? 5:0)+abs(here.roll)*22,6,24)
            return Output(motion:output,event:.touchdown(grade,damage))
        }
        flight=air;pose=here
        return Output(motion:output)
    }
}
