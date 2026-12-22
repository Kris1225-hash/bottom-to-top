import Foundation
import simd

extension Chassis {
    // One suspension and road frame for the outside, bonnet, lamp emitters
    // and seat. Sample each contact on the same surface as the wheels.
    static func frame(_ catalog:Catalog,_ p:V2,_ yaw:Float,_ car:Vehicle,_ full:Bool,_ support:MultiStorey.Support?=nil)->Basis {
        let f=dir(yaw),r=right(f)
        var ground=catalog.standingY(p,support)
        var pitch=atan(gradeSlope(p.y)*f.y)
        var roll=atan(gradeSlope(p.y)*r.y)
        if full || support != nil {
            let axle=car.length*0.34
            let nose=car == .cairn ? CairnSix.frontAxle:axle
            let tail=car == .cairn ? -CairnSix.rearAxle:axle
            let halfTrack=car == .cairn ? CairnSix.track:1
            let front=catalog.floorProbe(p+f*nose,p,support),back=catalog.floorProbe(p-f*tail,p,support)
            ground=max(ground-0.05,(front+back)*0.5)
            pitch=clamp(atan((front-back)/(nose+tail)),-0.5,0.5)
            let crown=catalog.floorProbe(p+r*halfTrack,p,support)-catalog.floorProbe(p-r*halfTrack,p,support)
            roll=clamp(atan(crown/(halfTrack*2)),-0.35,0.35)
        }
        return Basis(v3(p,ground+0.008),yaw,pitch,roll)
    }
}

extension Vehicle {
    var cabin:String {
        switch self {
        case .coupe,.rally,.cairn:return "cabin_sport"
        case .classic:return "cabin_classic"
        case .truck,.van:return "cabin_work"
        case .wren:return "cabin_wren"
        default:return "cabin_road"
        }
    }
    var eye:V3 {
        // In the commercial vehicles the cab sits above the front axle.
        if self == .wren {return V3(0.546,1.803,2.391)}
        if self == .cairn {return CairnSix.eye}
        let x=width*0.195
        let heights:[Float]=[1.258,1.046,1.829,1.241,1.312,1.131,1.174,2.393]
        let seat:[Float]=[-0.173,-0.239,0.867,-0.120,0.041,-0.482,-0.094,2.37]
        return V3(x,heights[rawValue],seat[rawValue])
    }
    var bonnetLength:Float {length*0.5-eye.z}
}

// Represent a 615 mm dial distance directly. Placing a 1 mm needle at
// 36 km north in a world-space vertex buffer would quantise its motion.
struct DrivingSeat {
    let shell:Basis
    let model:Vehicle
    let offset:V3
    let gaze:V3
    let field:Float
    let phase:Float
    let wet:Float
    static let screenBase=WiperSweep.standard.base
    static let screenUp=WiperSweep.standard.up
    static let hubs=[WiperSweep.standard.hubs.x,WiperSweep.standard.hubs.y]
    static let start=WiperSweep.standard.start
    static let sweep=WiperSweep.standard.arc
    static let period:Float=1.54
    static let inner=WiperSweep.standard.inner,outer=WiperSweep.standard.outer
    var wipers:WiperSweep {model == .cairn ? .cairn:.standard}
    var blade:Float {wipers.angle(phase)}
    var active:Bool {wet>0.032}
    var local:Viewpoint {Viewpoint(eye:offset,target:offset+gaze,fov:field)}
    var eye:V3 {shell.at(model.eye+offset)}
    var rear:Viewpoint {
        // A rear-facing camera at the back glass. The small mirror flips
        // horizontal handedness once when mapped to its surface.
        let p=shell.at(V3(0,model.eye.y+0.037,-model.length*0.42))
        return Viewpoint(eye:p,target:p-shell.z*24-shell.y*1.72,fov:0.467)
    }
    var windshield:Viewpoint {
        let f=shell.rotate(gaze)
        let top=shell.rotate(local.cameraUp)
        let bank=atan2(dot(top,unit(cross(up,f))),top.y)
        return Viewpoint(eye:eye,target:eye+f*64,fov:field,bank:bank,seat:self)
    }
    init(_ game:Game,_ vehicle:Vehicle,_ orbit:Float,_ lift:Float) {
        let s=game.visible
        model=vehicle
        let root=s.carrierPose?.frame(at:s.pos,yaw:s.yaw) ?? Chassis.frame(game.catalog,s.pos,s.yaw,vehicle,true,s.storey)
        shell=Chassis(root,V2(game.pitch,game.lean),s.steer,game.tireSpin*0.35).shell
        let head=clamp(orbit,-1.236,1.236)
        let look=clamp(-0.125-lift,-0.501,0.307)
        let kick=game.camShake*0.023
        // Let the driver lean slightly into a bend, keeping the gauges
        // readable even with the steering at full lock.
        let x=clamp(game.lean*0.27,-0.033,0.033)+kick*sin(s.clock*49)
        let y=clamp(game.pitch*0.18,-0.017,0.017)+kick*cos(s.clock*67)
        offset=V3(x,y+0.003*sin(s.clock*3.1),0)
        gaze=v3(dir(head)*cos(look),sin(look))
        field=1.153+0.047*sat(abs(s.speed)/44)
        wet=MultiStorey.underCover(root.at(vehicle.eye)) ? 0:s.rain
        let t=s.clock/Self.period
        phase=wet>0.032 ? t-floor(t):0
    }
}

enum CairnBonnet {
    static let part=ArtLibrary.shared?[Vehicle.cairn.asset,0].map {
        BodySkin.bonnet($0[joint:"body"],start:CairnSix.door.hinge-0.009,height:0.545...(CairnSix.door.belt+0.105))
    }
}

extension DrivingSeat {
    static let wheel=V3(0,-0.252,0.42)
    static func wheelBasis(_ steer:Float)->Basis {
        Basis(wheel,0,-0.244).moved(.zero,0,0,-steer*1.241)
    }
    static func arm(_ hub:Float,_ theta:Float,_ radius:Float)->V3 {
        WiperSweep.standard.point(hub,theta,radius)
    }
    static func ratio(_ s:Run)->Float {
        MotorReading.ratio(s)
    }
    static func gear(_ s:Run)->String {MotorReading(s).indicator}
}


extension Mesh {
    func driverCabin(_ seat:DrivingSeat,_ s:Run,_ asset:ArtModel,parcel:Bool=false) {
        reset()
        guard let car=s.car else {return}
        let ink=rgb(0x111b22),trim=rgb(0x293640),color=rgb(car.color)
        let palette=ArtPaint(paint:color)
        let sport=car.model.cabin=="cabin_sport"
        let classic=car.model == .classic
        let warm=classic || car.model == .hatch
        let glow=car.model == .cairn ? 0xf7cc92:warm ? 0xffc273:sport ? 0x9ce9fc:0x8af5c9
        drawPart(asset[joint:"body"],.identity,palette)
        let wheel=asset[joint:"wheel"]
        drawPart(wheel,DrivingSeat.wheelBasis(s.steer),palette)
        driver(s,s.clothes.wearing.fabric)
        if car.model == .wren {
            driverPod(s,palette)
        } else if !parcel {
            roadTrim(seat,s,trim,ink,color,classic)
            s.pillion?.cabin(self,seat,s.clock)
        }
        let sweep=seat.wipers
        for x in (!parcel || seat.active) ? [sweep.hubs.x,sweep.hubs.y]:[] {
            let angle=seat.active ? seat.blade:0.012
            let a=sweep.point(x,angle,sweep.inner)
            let b=sweep.point(x,angle,sweep.outer)
            let mid=lerp(a,b,0.54)
            let tab=V3(0,0.009,0.011)
            segment(a,b,0.0095,ink,.rubber,0.011)
            segment(lerp(a,mid,0.22)+tab,mid+tab*2,0.006,trim,.matte)
            segment(lerp(b,mid,0.19)+tab,mid+tab*2,0.006,trim,.matte)
            segment(sweep.point(x,angle,0),mid+tab*2,0.012,ink,.matte)
            box(mid+tab,V3(0.018,0.023,0.023),trim)
        }
        mirrorAssembly(seat)
        if parcel {Skipper.Cab.mirrors(self,seat.model.eye)}
        else {
            for side:Float in [-1,1] {
                let start=v.count
                wingMirror(side,seat,color)
                if side<0 {s.pillion?.swingCabinPanel(self,from:start,seat:seat)}
            }
        }
        instrument(s,false,glow)
        instrument(s,true,glow)
        label(stations[clamp(s.station,0,stations.count-1)].uppercased(),V3(-0.392,-0.26,0.587),V2(0.201,0.021),glow,back:true)
        t = .identity
    }
    private func roadTrim(_ seat:DrivingSeat,_ s:Run,_ trim:V3,_ ink:V3,_ color:V3,_ classic:Bool) {
        let cairn=seat.model == .cairn
        let eye=seat.model.eye,door=CairnSix.door
        // Join the scuttle to the hinges below the visible sweep.
        if cairn {
            box(V3(0,door.belt-0.206,door.hinge-0.091)-eye,V3(1.64,0.395,0.235),ink)
        } else {
            box(V3(-0.37,-0.432,0.839),V3(1.65,0.405,0.212),ink)
        }
        footwell(s,trim,ink,classic)
        for side:Float in [-1,1] {
            let x:Float=cairn ? side*(door.x-0.067)-eye.x:side<0 ? -1.172:0.455
            let top=cairn ? V3(side*0.672,door.roof-0.041,door.top)-eye:V3(x-side*0.108,0.292,0.48)
            let base=cairn ? V3(side*0.842,door.belt,door.hinge)-eye:V3(x,-0.235,0.859)
            let edge=cairn ? V3(side*0.691,door.roof-0.048,door.back)-eye:V3(x,0.275,-0.48)
            let centre=cairn ? (door.hinge+door.back)/2-eye.z:Float(-0.007)
            let span=cairn ? door.hinge-door.back:Float(1.79)
            segment(edge,V3(x,-0.41,edge.z),0.097,trim,.matte,0.104)
            let card=v.count
            box(V3(x,-0.688,centre),V3(0.11,0.491,span),ink)
            box(V3(x-side*0.066,-0.434,0.013),V3(0.118,0.053,0.459),trim)
            box(V3(x-side*0.07,-0.405,0.119),V3(0.107,0.011,0.108),ink)
            for w:Float in [-0.021,0.021] {
                box(V3(x-side*0.08+w,-0.397,0.127),V3(0.029,0.011,0.04),rgb(0x415363))
            }
            if side<0 {s.pillion?.swingCabinPanel(self,from:card,seat:seat)}
            segment(base,top,0.072,trim,.matte,0.086)
            segment(base+V3(-side*0.032,0,-0.023),top+V3(-side*0.026,0,-0.02),0.021,ink,.rubber,0.062)
            segment(base+V3(side*0.032,0,0.016),top+V3(side*0.025,0,0.013),0.034,color,.auto,0.088)
            segment(edge,top,0.101,ink,.matte,0.081)
            // The door tops are visible during shoulder checks.
            let grip=v.count
            let pull=V3(x,cairn ? door.belt-eye.y-0.035:-0.284,cairn ? centre:0.02)
            box(pull-up*0.136,V3(0.10,0.378,span),trim)
            box(pull+up*0.062,V3(0.095,0.035,span-0.04),ink,.rubber)
            box(pull+V3(-side*0.053,-0.028,0.31),V3(0.022,0.026,0.51),classic ? rgb(0xad764c):rgb(0x617281),.metal)
            box(pull+V3(-side*0.06,-0.092,0.29),V3(0.028,0.045,0.19),ink)
            box(pull+V3(-side*0.078,-0.1,0.274),V3(0.024,0.014,0.138),rgb(0x889498),.metal)
            if side<0 {s.pillion?.swingCabinPanel(self,from:grip,seat:seat)}
        }
        if cairn {
            let edge=V3(0,door.roof-0.045,door.top)-eye
            box(edge+V3(0,0.014,-0.636),V3(1.314,0.062,1.28),trim)
            box(edge,V3(1.349,0.051,0.069),ink,.rubber)
        } else {
            box(V3(-0.367,0.372,0.05),V3(1.51,0.187,0.926),trim)
            box(V3(-0.36,0.293,0.463),V3(1.449,0.058,0.068),ink,.rubber)
        }
        for x:Float in [-0.79,0.068] {
            box(V3(x,0.306,0.337),V3(0.482,0.068,0.194),rgb(0x2d373a))
            box(V3(x,0.269,0.32),V3(0.41,0.012,0.014),rgb(0x19232a))
        }
        bonnet(seat,color)
    }
    private func bonnet(_ seat:DrivingSeat,_ color:V3) {
        let vehicle=seat.model
        guard vehicle != .truck && vehicle != .wren else {return}
        if vehicle == .cairn {
            if let hood=CairnBonnet.part {drawPart(hood,Basis(-vehicle.eye),ArtPaint(paint:color))}
            return
        }
        // Match the nose length, shoulder lines and current respray.
        let sports=vehicle == .coupe || vehicle == .rally
        let left = -seat.model.eye.x
        let half=vehicle.width*0.468
        let end=seat.model.bonnetLength
        let fall:Float=vehicle == .classic ? 0.31:vehicle == .van ? 0.68:vehicle == .coupe ? 0.354:0.444
        func section(_ x:Float,_ z:Float)->V3 {
            let side=abs(x)
            let swell=ease(0.55,0.83,side)*(1-ease(0.87,1,side))*0.038
            let arc=sq(z)*(sports ? Float(0.185):0.103)
            return V3(left+x*half*(1-0.08*z),-fall+0.076+swell-arc-side*0.026,mix(0.878,end,z))
        }
        let xs:[Float]=[-1,-0.86,-0.73,-0.62,0,0.62,0.73,0.86,1]
        for z:Float in [0,0.25,0.5,0.75] {for i in 0..<xs.count-1 {
            let x=xs[i],xx=xs[i+1]
            quad(section(x,z),section(x,z+0.25),section(xx,z+0.25),section(xx,z),color,.auto)
        }}
        if vehicle == .rally {
            let p=section(0,0.47)
            box(p+up*0.04,V3(0.52,0.095,0.314),color,.auto)
            box(p+V3(0,0.032,-0.158),V3(0.435,0.056,0.009),rgb(0x182432))
        }
        if vehicle == .classic {
            for s:Float in [-0.14,0.14] {
                let offset=V3(0,0.003,0)
                for z:Float in [0,0.25,0.5,0.75] {
                    quad(section(s-0.11,z)+offset,section(s-0.11,z+0.25)+offset,
                         section(s+0.11,z+0.25)+offset,section(s+0.11,z)+offset,rgb(0x253039),.auto)
                }
            }
        }
    }
    private func mirrorAssembly(_ seat:DrivingSeat) {
        let ink=rgb(0x101823)
        // Right-hand drive. The mirror belongs over the console. Keep
        // its bracket and glass well away from the sightline over the lane.
        let centre=seat.model == .cairn ? V3(0,1.333,0.219)-seat.model.eye:V3(-0.364,0.171,0.543)
        let arm=centre+V3(0,0.034,0.048)
        segment(centre+V3(0,0.004,0.033),arm,0.018,ink,.rubber)
        let mount=seat.model == .cairn ? V3(0,CairnSix.height-0.058,CairnSix.door.top-0.027)-seat.model.eye:
            V3(centre.x,0.284,0.472)
        segment(arm,mount,0.018,ink,.rubber,0.018)
        box(mount+V3(0,-0.011,0.011),V3(0.079,0.041,0.053),ink)
        box(centre+V3(0,0,0.019),V3(0.226,0.071,0.028),ink)
        box(centre+V3(0,-0.039,0.008),V3(0.041,0.011,0.022),ink)
        box(centre+V3(0,0,0.0058),V3(0.216,0.060,0.013),rgb(0x495057),.trim)
        let x=V3(0.105,0,0),y=V3(0,0.0275,0),p=centre-V3(0,0,0.002)
        // The material uses vertex XY as texture coordinates, including
        // the mirror flip. Source image and road are from the same tick.
        let a=Vertex(p-x-y,up,V3(1,1,0),Paint.mirror.rawValue)
        let b=Vertex(p-x+y,up,V3(1,0,0),Paint.mirror.rawValue)
        let c=Vertex(p+x+y,up,.zero,Paint.mirror.rawValue)
        let d=Vertex(p+x-y,up,V3(0,1,0),Paint.mirror.rawValue)
        v.append(a);v.append(b);v.append(c);v.append(a);v.append(c);v.append(d)
    }
    private func instrument(_ s:Run,_ speed:Bool,_ glow:Int) {
        let cx:Float=speed ? 0.076:-0.076
        let mount=V3(cx,-0.223,0.6123)
        let off=V3(0,0,0.002)
        let tick=rgb(0xe1e6db)
        func sweep(_ x:Float)->V3 {
            let a=(x-0.5)*pi*1.464
            return V3(sin(a),cos(a),0)
        }
        let motor=MotorReading(s)
        let commercial=s.car?.model == .wren
        let mphRange:Float=commercial ? 100:200
        let revRange:Float=commercial ? 4000:8000
        let ticks=speed ? 40:(commercial ? 16:32)
        for i in 0...ticks {
            let frac=Float(i)/Float(ticks)
            let f=sweep(frac),t=V3(f.y,-f.x,0)
            let big=i.isMultiple(of:4)
            let length:Float=big ? 0.05:0.054
            let color=(!speed && frac*revRange>motor.limit*0.91) ? 0xff552e:0xeee7ce
            let width:Float=big ? 0.0011:0.0006
            let a=mount+f*length,b=mount+f*0.058
            quad(a-t*width,b-t*width,b+t*width,a+t*width,rgb(color),.instrument)
            if big {
                let text=String((speed ? (commercial ? 10:20):1)*i/4)
                label(text,mount+f*0.041+V3(0,0,0.006),V2(0.0168,0.0097),color,back:true)
            }
        }
        let frac=speed ? min(1,Float(s.mph)/mphRange):motor.rpm/revRange
        let f=sweep(frac),t=V3(f.y,-f.x,0)
        let tip=mount+f*0.05-off*1.3
        let back=mount-f*0.009-off*1.3
        quad(tip-t*0.0006,back-t*0.0023,back+t*0.0023,tip+t*0.0006,rgb(0xff5f29),.instrument)
        tube(mount-off,mount-off*2.65,V3(1,0,0),up,0.0065,0.0059,tick*0.34,12,.matte,true)
        let labelBase=mount+V3(0,-0.024,0.006)
        label(speed ? String(s.mph):DrivingSeat.gear(s),labelBase,V2(0.038,0.022),glow,back:true)
        label(speed ? "MPH":"RPM x1K",mount+V3(0,0.0175,0.006),V2(0.038,0.0077),0xcedfe0,back:true)
    }
}

extension Mesh {
    private func footwell(_ s:Run,_ trim:V3,_ ink:V3,_ classic:Bool) {
        box(V3(-0.371,-0.926,0.063),V3(1.63,0.118,1.64),ink,.rubber)
        box(V3(-0.371,-0.712,0.752),V3(1.63,0.427,0.251),ink)
        box(V3(-0.372,-0.654,0.112),V3(0.274,0.471,0.986),ink)
        let alloy=rgb(0x7f909b),shadow=rgb(0x0b1117)
        let accent=classic ? rgb(0x91542d):trim
        box(V3(-0.372,-0.453,0.153),V3(0.279,0.059,0.918),accent)
        // Short gear lever with a gaiter wider than its mounting ring.
        let origin=V3(-0.372,-0.426,0.332)
        box(origin,V3(0.183,0.018,0.193),alloy,.metal)
        box(origin+up*0.009,V3(0.171,0.018,0.181),shadow)
        let gear=MotorReading(s).selection
        let f:Float=gear==0 ? 0:gear.isMultiple(of:2) || gear<0 ? -0.023:0.023
        let x:Float=gear<0 ? 0.042:gear==0 ? 0:Float((gear-1)/2-1)*0.026
        let top=origin+V3(x,0.141,f)
        tube(origin+up*0.014,top-up*0.082,V3(1,0,0),V3(0,0,1),0.081,0.021,ink,9,.rubber,true)
        tube(origin+up*0.036,top,V3(1,0,0),V3(0,0,1),0.014,0.012,alloy,10,.metal,true)
        cylinder(top,0.031,0.048,classic ? accent:trim,10,.matte,top:0.039)
        cylinder(top+up*0.025,0.034,0.006,alloy,10,.metal)
        cylinder(top+up*0.029,0.028,0.004,shadow)
        // Left passenger seat and pad are visible on a deep shoulder check.
        let chair=V3(-0.768,-0.534,0.012)
        box(chair,V3(0.477,0.146,0.541),trim)
        box(chair+up*0.073,V3(0.326,0.022,0.493),ink)
        for side:Float in [-1,1] {
            box(chair+V3(side*0.2,0.073,-0.02),V3(0.103,0.077,0.497),trim)
            box(chair+V3(side*0.164,0.087,-0.02),V3(0.012,0.023,0.499),accent)
        }
        box(chair+V3(0,0.28,-0.253),V3(0.485,0.687,0.153),trim)
        box(chair+V3(0,0.297,-0.172),V3(0.316,0.578,0.024),ink)
        for side:Float in [-1,1] {
            cylinder(chair+V3(side*0.066,0.636,-0.25),0.011,0.103,alloy,8,.metal)
        }
        box(chair+V3(0,0.726,-0.25),V3(0.272,0.161,0.137),trim)
    }
}

// Same layout as Glass in Finish.metal. Clearing the entire record for
// an exterior camera disables rain on the glass immediately on exit.
struct Glass {
    var horizontal=V4.zero,vertical=V4.zero,forward=V4.zero,eye=V4.zero
    var base=V4.zero,up=V4.zero,sweep=V4.zero
    var lizard=V4.zero
    init(_ seat:DrivingSeat?,_ aspect:Float,_ speed:Float) {
        guard let seat else {return}
        let local=seat.local
        let scale=tan(local.fov*0.5)
        horizontal=V4(local.horizontal*scale*aspect,1)
        vertical=V4(local.vertical*scale,seat.phase)
        forward=V4(local.forward,seat.wet)
        eye=V4(seat.offset,abs(speed))
        let wipers=seat.wipers
        base=V4(wipers.base,wipers.hubs.x)
        up=V4(wipers.up,wipers.hubs.y)
        sweep=V4(wipers.start,wipers.arc,wipers.inner,wipers.outer)
    }
}

// Closed-chain two-bone solve. The grip follows a point on the actual
// tilted rim. Bending at the elbow lets the cuff stay sewn to the glove
// through the full steering arc, including on the mirrored left side.
struct DrivingArm {
    let grip:Basis
    let wrist,shoulder,elbow:V3
    static let cuffAxis=unit(V3(0.015,-0.013,-0.033))
    static let wrist=V3(0.031,-0.043,-0.073)+cuffAxis*0.020
    static let upper:Float=0.308
    static let lower:Float=0.30
    init(_ side:Float,_ steer:Float) {
        let wheel=DrivingSeat.wheelBasis(steer)
        // The higher glove lets the rim feed through as the other hand
        // pulls down. Preserve a locked grip for small corrections.
        let excess=max(0,-side*steer*1.241-0.33)
        let feed=excess-0.264*(1-exp(-excess/0.264))
        let radial=wheel.moved(.zero,0,0,side*(0.143-feed))
        grip=radial.moved(V3(side*0.172,0,0)).scaled(V3(side,1,1))
        wrist=grip.at(Self.wrist)
        shoulder=V3(side*0.194,-0.212,-0.089)
        let d=length(wrist-shoulder),f=(wrist-shoulder)/d
        let c=(sq(Self.upper)-sq(Self.lower)+sq(d))/(2*d)
        let r=sqrt(max(0,sq(Self.upper)-sq(c)))
        let pole=V3(side*0.64,-1,0.06)
        let u=unit(pole-f*dot(pole,f))
        elbow=shoulder+f*c+u*r
    }
}
extension Mesh {
    func driver(_ s:Run,_ palette:ArtPaint) {
        guard let glove=ArtLibrary.shared?["grip",0] else {return}
        for side:Float in [-1,1] {
            let arm=DrivingArm(side,s.steer)
            drawPart(glove[joint:"body"],arm.grip,palette)
            let axis=unit(arm.elbow-arm.wrist)
            let u=unit(cross(axis,abs(axis.x)<0.8 ? V3(1,0,0):up))
            let v=cross(axis,u)
            let style=s.clothes.wearing.coat.cut
            let wool=style==1 ? rgb(0xddd0b4):style==0 ? rgb(0x19283b):palette.accent
            let gold=palette.coat
            let start=arm.wrist
            // Ribbed inner cuff, elastic binding, weatherproof canvas and
            // the same dark stripe as the courier's jacket. All in metres.
            func band(_ from:Float,_ end:Float,_ a:Float,_ b:Float,_ colour:V3,_ cap:Bool=false) {
                tube(start+axis*from,start+axis*end,u,v,a,b,colour,12,.matte,cap)
            }
            band(-0.019,0.017,0.0345,0.037,wool,true)
            band(0.014,0.022,0.038,0.044,0.78*gold)
            band(0.022,0.037,0.044,0.046,gold)
            band(0.037,0.044,0.046,0.0455,0.74*gold)
            band(0.044,0.078,0.0455,0.054,style==1 || style==3 ? palette.accent:gold)
            band(0.078,0.085,0.054,0.056,0.78*gold)
            band(0.085,0.103,0.056,0.056,wool)
            band(0.103,0.107,0.056,0.057,rgb(0xb9c9cb))
            if style==2 {
                for k in 0..<4 {
                    let begin=0.107+Float(k)*0.00425
                    band(begin,begin+0.00425,0.057,0.057,k%2==0 ? rgb(0xfdf6e4):rgb(0x161828))
                }
            } else {band(0.107,0.124,0.057,0.054,style==3 ? rgb(0xb18b48):gold*0.87)}
            band(0.124,0.19,0.054,0.061,gold)
            band(0.19,0.305,0.061,0.065,gold*0.95,true)
            let ua=unit(arm.shoulder-arm.elbow)
            let a=unit(cross(ua,V3(0,0,1)))
            tube(arm.elbow,arm.shoulder,a,cross(ua,a),0.064,0.082,0.94*gold,10,.matte,true)
        }
    }
}

extension DrivingSeat {
    static func wingPoint(_ side:Float)->V3 {
        V3(side>0 ? 0.666:-1.384,-0.12,0.74)
    }
    func wingLocation(_ side:Float)->V3 {
        if model == .wren {return V3(side>0 ? 0.777:-1.894,-0.044,1.094)}
        if model == .cairn {return V3(CairnSix.mirror.x*side,CairnSix.mirror.y,CairnSix.mirror.z)-model.eye}
        return Self.wingPoint(side)
    }
    func wingVisible(_ side:Float,_ aspect:Float,parcel:Bool=false)->Bool {
        let centre=parcel ? Skipper.Cab.mirrorPoint(side)-model.eye:wingLocation(side)
        let cam=local,q=centre-offset
        let f=dot(cam.forward,q)
        let height=f*tan(field/2)
        return f > -0.08 && abs(dot(cam.horizontal,q))<height*aspect+0.26 && abs(dot(cam.vertical,q))<height+0.2
    }
    func wing(_ side:Float,parcel:Bool=false)->Viewpoint {
        let glass=parcel ? Skipper.Cab.mirrorPoint(side)-model.eye:wingLocation(side)
        let outside=parcel ? 1.142:model == .cairn ? CairnSix.mirror.x+0.052:model.width*0.5+0.191
        let p=shell.at(V3(side*outside,model.eye.y+glass.y,model.eye.z+glass.z))
        let direction=shell.rotate(V3(side*0.244,-0.145,-1))
        return Viewpoint(eye:p,target:p+direction*28,fov:0.674)
    }
}

extension Mesh {
    private func wingMirror(_ side:Float,_ seat:DrivingSeat,_ paint:V3) {
        let centre=seat.wingLocation(side)
        let root=Basis(centre,side*(side>0 ? 0.47:0.74),-0.075)
        let ink=rgb(0x141d26)
        let bus=seat.model == .wren
        let hinge=seat.model == .cairn ? V3(side*0.892,0.947,0.672)-seat.model.eye:
            bus ? V3(side>0 ? 0.521:-1.575,0.243,0.931):V3(side>0 ? 0.481:-1.2,-0.207,0.762)
        let ball=root.at(V3(-side*0.045,-0.018,0.048))
        segment(hinge,ball,0.034,ink,.rubber,0.047)
        segment(hinge-up*0.014,ball,0.03,paint,.auto,0.044)
        let height:Float=bus ? 0.135:seat.model.cabin=="cabin_work" ? 0.069:0.047
        let width:Float=bus ? 0.077:seat.model.cabin=="cabin_work" ? 0.102:0.086
        // Build concentric, bevelled rings so the glass has real corners
        // and a painted rear shell. UVs include exactly one lateral flip.
        let rim:[V2]=[V2(-0.98,-0.68),V2(-0.83,-0.98),V2(0.68,-0.98),V2(0.94,-0.74),
                      V2(1,-0.31),V2(1,0.52),V2(0.73,0.94),V2(0.23,1),
                      V2(-0.81,0.97),V2(-0.975,0.74),V2(-1,0.22)]
        func pos(_ i:Int,_ scale:Float,_ z:Float)->V3 {
            let pt=rim[i]
            return root.at(V3(pt.x*width*scale*side,pt.y*height*scale,z))
        }
        func vertex(_ i:Int)->Vertex {
            let pt=rim[i]
            let uv=V3(0.5-pt.x*side*0.5,0.5-pt.y*0.5,side>0 ? 1:0.5)
            return Vertex(pos(i,1,0.003),up,uv,Paint.mirror.rawValue)
        }
        let mid=Vertex(root.at(V3(0,0,0.003)),up,V3(0.5,0.5,side>0 ? 1:0.5),Paint.mirror.rawValue)
        for i in rim.indices {
            let j=(i+1)%rim.count
            v.append(mid);v.append(vertex(i));v.append(vertex(j))
            quad(pos(i,1,0.003),pos(i,1.09,0),pos(j,1.09,0),pos(j,1,0.003),ink,.rubber)
            quad(pos(i,1.09,0),pos(i,1.145,0.007),pos(j,1.145,0.007),pos(j,1.09,0),rgb(0x4c5658),.trim)
            quad(pos(i,1.145,0.007),pos(i,1.108,0.037),pos(j,1.108,0.037),pos(j,1.145,0.007),paint,.auto)
            quad(pos(i,1.108,0.037),pos(i,0.84,0.061),pos(j,0.84,0.061),pos(j,1.108,0.037),paint,.auto)
            tri(pos(i,0.84,0.061),pos(j,0.84,0.061),centre+root.z*0.071,paint,.auto)
        }
    }
}
