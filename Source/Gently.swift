import Foundation
import simd

/// The Lot 47 cold store. Positions are map x/z, and all vertical values
/// except deckY are measured from the concrete floor. No Game state is
/// read or written by the lift truck.
struct Gently:Codable {
    static let deckY:Float=4.55
    static let publicStrip:ClosedRange<Float>=431.5...433.0
    static let roomX:ClosedRange<Float>=433.0...454.5
    static let roomZ:ClosedRange<Float>=982.5...1004.5
    static let eastDoorZ:ClosedRange<Float>=995.75...1000.85
    static let southDoorX:ClosedRange<Float>=447...453
    static let lipGapX:ClosedRange<Float>=448.5...451.5
    static let lipZ:Float=969
    static let dockZ:Float=998.30
    static let rearSill:Float=457.09
    static let vanFront:Float=459.73+5.35*0.5
    static let vanBody=OBB(V2((rearSill+vanFront)*0.5,dockZ),V2(2.08,vanFront-rearSill),pi/2)
    static let socket=V2(458.20,dockZ)
    static let bed:Float=0.640
    static let spawn=V2(435.20,1000.80)
    static let spawnYaw:Float=pi/2
    static let charger=V2(434.25,1002.5)

    static let columns:[Float]=[438.35,443.55,448.75]
    static let rows:[Float]=[987.30,989.02,990.74]
    static let tubYaw:Float = -pi/2
    static let tubSize=V2(1.240,1.000)
    static let tubTop:Float=0.928
    static let loadReach:Float=1.520
    static let latchHeight:Float=0.048
    static let maxLift:Float=1.000

    static let axleFront:Float=0.571
    static let axleTail:Float = -0.797
    static let axleWidth:Float=0.424
    static let frontRadius:Float=0.268
    static let rearRadius:Float=0.227
    static let wheelbase=axleFront-axleTail
    static let mountTread=V3(-0.424,0.236,0.139)
    static let mountHandle=V3(-0.495,1.200,0.495)

    struct Input {
        var throttle:Float=0
        var steering:Float=0
        var lift:Float=0
        var brake=false
        /// Signed manual effort. The caller decides when Jo is pushing.
        var push:Float=0
    }

    struct Obstacle {
        let box:OBB
        var low:Float=0
        var high:Float=2.6
    }

    struct Scene {
        var eastOpen=true
        var southOpen=false
        var vanPresent=true
        var vanReady=true
        var hold=false
        var autoRecover=true
        var obstacles:[Obstacle]=[]
    }

    enum Support:String,Codable {case floor,carried,parcel}

    struct Tub:Codable {
        let id:Int
        fileprivate(set) var p:V2
        fileprivate(set) var yaw:Float
        fileprivate(set) var elevation:Float=0
        fileprivate(set) var pitch:Float=0
        fileprivate(set) var support:Support = .floor
        fileprivate(set) var scuff:Float=0
        var box:OBB {OBB(p,Gently.tubSize,yaw)}
    }

    enum Phase:String,Codable {case working,falling,waiting}
    enum Surface:String,Equatable {
        case wall,curtain,sill,tub,van,fixture,kerb,floor
    }
    enum Event:Equatable {
        case picked(Int), putDown(Int), wrong(Int), loading(Int), loaded(Int)
        case hit(Surface,Float), batteryEmpty, dockFall, recovered
    }

    enum Advice:String,Equatable {
        case nearby, straighten, lowerForks, inchForward, stopToLift, raise
        case raiseToBed, lowerToBed, reverse, groundDrop, clearSpace, charge, done
    }
    struct Hint {
        let advice:Advice
        let index:Int?
        let lateral,longitudinal,yawError,heightError:Float
    }
    struct Output {
        var events:[Event]=[]
        var hint:Hint?
    }

    struct Wheels:Codable {
        fileprivate(set) var left:Float=0
        fileprivate(set) var right:Float=0
        fileprivate(set) var tail:Float=0
        fileprivate(set) var steer:Float=0
        var handwheel:Float {steer * -3.9}
    }

    private struct Pose {
        var p:V2
        var yaw:Float
        var f:V2 {dir(yaw)}
        /// Catalogue coordinates are rooted at the floor under the guard,
        /// not at the axle which constrains the kinematic model.
        var body:OBB {OBB(p-f*0.09,V2(1.11,2.06),yaw)}
        var forks:OBB {OBB(p+f*1.535,V2(0.825,1.038),yaw)}
        var loadPoint:V2 {p+f*Gently.loadReach}
        var front:V2 {p+f*Gently.axleFront}
    }

    private struct Placement:Codable {
        let id:Int
        let from:V2
        let yaw:Float
        var age:Float=0
        static let duration:Float=0.41
    }

    private struct Alignment {
        let id:Int?
        let axis:V2
        let depth,side,yawError,height:Float
        var square:Bool {abs(side)<0.20 && abs(yawError)<0.22}
        var pickup:Bool {square && abs(depth)<0.205}
    }

    let correct:Int
    private(set) var p=spawn
    private(set) var yaw=spawnYaw
    private(set) var speed:Float=0
    private(set) var lift:Float=0
    private(set) var battery:Float
    private(set) var truckY:Float=0
    private(set) var pitch:Float=0
    private(set) var wheels=Wheels()
    private(set) var phase:Phase = .working
    private(set) var tubs:[Tub]
    private(set) var carried:Int?
    private(set) var delivered:Int?
    private(set) var power:Float=0
    private(set) var braking=false
    private var emptyReported=false
    private var transfer:Placement?
    private var lastHit:Float=0
    private var wrongHold=false
    private var gather:Float=0
    private var shift=V2.zero
    private var spin:Float=0
    private var loadBackwards=true
    private var fall:Float=0
    private var savedFallSpeed:Float=0

    init(correct:Int,charge:Float=0.72) {
        self.correct=clamp(correct,0,8)
        battery=charge.isFinite ? sat(charge):0.72
        tubs=Self.bank()
    }

    static func tubPoint(_ id:Int)->V2 {V2(columns[id%3],rows[id/3])}
    private static func bank()->[Tub] {(0..<9).map{Tub(id:$0,p:tubPoint($0),yaw:tubYaw)}}

    var direction:V2 {dir(yaw)}
    var body:OBB {pose.body}
    var forks:OBB {pose.forks}
    var loadHeight:Float {max(0,lift-Self.latchHeight)}
    var carryPoint:V2 {pose.loadPoint}
    var moving:Bool {abs(speed)>0.04 || phase == .falling}
    var loading:Bool {transfer != nil}
    var solved:Bool {delivered==correct}
    var parcelLoaded:Bool {solved && transfer==nil}
    var canCharge:Bool {phase == .working && !moving && distance_squared(p,Self.charger)<sq(2.56)}
    private var pose:Pose {Pose(p:p,yaw:yaw)}

    /// The mission supplies the actual switch/tea-urn decision. Charge
    /// is never granted merely because Jo releases the throttle.
    @discardableResult mutating func charge(_ dt:Float)->Bool {
        guard canCharge,dt.isFinite,dt>0 else {return false}
        battery=sat(battery+min(dt,0.18)*0.071)
        if battery>0.02 {emptyReported=false}
        return true
    }

    /// An explicit rehearsal/recovery action. Undelivered bins return to
    /// their own clear rack, including a dropped bin in the return aisle.
    @discardableResult mutating func recover()->Event {
        if let delivered {
            var parcel=tubs[delivered]
            parcel.p=Self.socket;parcel.yaw=Self.tubYaw;parcel.elevation=Self.bed;parcel.pitch=0
            tubs=Self.bank();tubs[delivered]=parcel
        } else {tubs=Self.bank()}
        phase = .working;p=Self.spawn;yaw=Self.spawnYaw
        speed=0;lift=0;truckY=0;pitch=0;wheels=Wheels();carried=nil
        transfer=nil;fall=0;lastHit=0.55;wrongHold=false;power=0;braking=false
        gather=0;shift = .zero;spin=0
        return .recovered
    }

    func valid()->Bool {
        guard (0..<9).contains(correct),tubs.count==9,
            zip(tubs.indices,tubs).allSatisfy({$0==$1.id}),
            landscape(p),yaw.isFinite,speed.isFinite,abs(speed)<5,battery.isFinite,
            (0...1).contains(battery),(0...1).contains(lift),
            truckY.isFinite,pitch.isFinite,
            [wheels.left,wheels.right,wheels.tail,wheels.steer].allSatisfy(\.isFinite),
            tubs.allSatisfy({landscape($0.p) && $0.yaw.isFinite && $0.pitch.isFinite &&
                (-6.8...1.1).contains($0.elevation) && (0...1).contains($0.scuff)}) else {return false}
        guard let carried else {
            if tubs.contains(where:{$0.support == .carried}) {return false}
            if let delivered {
                return tubs.indices.contains(delivered) && delivered==correct && tubs[delivered].support == .parcel &&
                    tubs.filter{$0.support == .parcel}.count==1 && (transfer?.id ?? correct)==correct
            }
            return tubs.allSatisfy{$0.support == .floor} && transfer==nil
        }
        return tubs.indices.contains(carried) && tubs[carried].support == .carried &&
            tubs.filter{$0.support == .carried}.count==1 && delivered==nil && transfer==nil
    }

    private func landscape(_ p:V2)->Bool {
        length_squared(p).isFinite && (427...471).contains(p.x) && (962...1008).contains(p.y)
    }

    mutating func step(_ delta:Float,_ input:Input,in scene:Scene=Scene())->Output {
        var result=Output()
        guard delta.isFinite,delta>0 else {return result}
        let dt=min(delta,1/15)
        let slices=max(1,Int(ceil(dt*120-0.00001)))
        for _ in 0..<slices {
            tick(dt/Float(slices),input,scene,&result.events)
        }
        result.hint=guidance(in:scene)
        return result
    }

    func guidance(in scene:Scene=Scene())->Hint? {
        if phase != .working {return nil}
        if solved {return Hint(advice:.done,index:correct,lateral:0,longitudinal:0,yawError:0,heightError:0)}
        if battery<0.002 {
            return Hint(advice:.charge,index:carried,lateral:0,longitudinal:0,yawError:0,heightError:0)
        }
        if let carried {
            if let a=dockAlignment(scene) {
                let advice:Advice
                if abs(a.side)>0.11 || abs(a.yawError)>0.12 {advice = .straighten}
                else if loadHeight<Self.bed-0.028 {advice = .raiseToBed}
                else if a.depth>0.560 {advice = .inchForward}
                else if carried != correct && wrongHold {advice = .reverse}
                else {advice=abs(speed)>0.29 ? .stopToLift:.lowerToBed}
                return hint(advice,a)
            }
            let down=OBB(carryPoint,Self.tubSize,tubs[carried].yaw)
            let advice:Advice=loadHeight<0.16 && !clearDrop(down,carried,scene) ? .clearSpace:.groundDrop
            return Hint(advice:advice,index:carried,lateral:0,longitudinal:0,yawError:0,heightError:loadHeight)
        }
        guard let a=nearestTub() else {return nil}
        let advice:Advice
        if !a.square {advice = .straighten}
        else if a.height>0.073 {advice = .lowerForks}
        else if !a.pickup {advice = a.depth<(-0.205) ? .reverse:.inchForward}
        else {advice=abs(speed)>0.54 ? .stopToLift:.raise}
        return hint(advice,a)
    }

    private func hint(_ advice:Advice,_ a:Alignment)->Hint {
        Hint(advice:advice,index:a.id,lateral:a.side,longitudinal:a.depth,yawError:a.yawError,heightError:a.height)
    }

    private func alignment(_ tub:Tub,_ at:Pose)->Alignment {
        let f=dir(tub.yaw),axis=dot(at.f,f)<0 ? -f:f
        let error=tub.p-at.loadPoint
        return Alignment(id:tub.id,axis:axis,depth:dot(error,axis),side:dot(error,right(axis)),
                         yawError:angle(yawOf(axis)-at.yaw),height:lift-tub.elevation)
    }

    private func nearestTub()->Alignment? {
        guard carried==nil,delivered==nil else {return nil}
        let at=pose
        var nearest:Alignment?,best:Float=3.0
        for tub in tubs where tub.support == .floor {
            if dot(tub.p-at.p,at.f)<0.48 {continue}
            let a=alignment(tub,at)
            let cost=abs(a.depth)*0.78+abs(a.side)*1.78+abs(a.yawError)*0.32
            if abs(a.depth)<2.15,abs(a.side)<0.83,cost<best {nearest=a;best=cost}
        }
        return nearest
    }

    private func dockAlignment(_ scene:Scene)->Alignment? {
        guard scene.vanReady,scene.vanPresent,carried != nil,abs(p.y-Self.dockZ)<1.65,
              (452.9...457.1).contains(p.x),dot(direction,V2(1,0))>0.72 else {return nil}
        let d=Self.socket-carryPoint
        return Alignment(id:carried,axis:V2(1,0),depth:d.x,side:-d.y,
                         yawError:angle(pi/2-yaw),height:loadHeight-Self.bed)
    }

    private func dockReach(_ a:Alignment)->Bool {
        a.depth>=0 && a.depth<=0.563 && abs(a.side)<0.13 &&
            abs(a.yawError)<0.115 && abs(speed)<0.30
    }

    private func assistance(_ request:Float,_ input:Float,_ scene:Scene)->(Float,Float) {
        guard request>0.018,abs(input)<0.65 else {return (request,input)}
        let dock=dockAlignment(scene)
        guard let a=dock ?? nearestTub(), abs(a.yawError)<0.42,abs(a.side)<0.48,
              a.depth>0.075 || (dock != nil && a.depth>0.54) else {return (request,input)}
        if dock==nil && (a.height>0.105 || a.depth>1.75) {return (request,input)}
        let remaining=dock==nil ? a.depth:a.depth-0.52
        let look=max(0.91,remaining+0.60)
        let correction=angle(a.yawError+atan2(a.side,look))
        let assist=clamp(correction*0.95,-0.29,0.29)*(1-ease(0.05,0.65,abs(input)))
        var cap:Float=1
        if dock != nil && abs(a.side)<0.34 {cap=mix(0.13,0.42,ease(0.05,0.95,remaining))}
        if dock==nil && abs(a.side)<0.23 {cap=mix(0.22,0.60,ease(0.05,1.20,remaining))}
        return (min(request,cap),clamp(input+assist,-1,1))
    }

    private mutating func tick(_ dt:Float,_ input:Input,_ scene:Scene,_ events:inout [Event]) {
        lastHit=max(0,lastHit-dt)
        if phase == .falling {
            fall+=dt;truckY = -min(4.4,4.9*fall*fall)
            pitch = -min(0.99,fall*1.25)
            p+=direction*(savedFallSpeed*max(0,1-fall*1.8)*dt)
            setCarried(dt)
            if fall>1.48 {phase = .waiting}
            return
        }
        if phase == .waiting {
            fall+=dt
            if scene.autoRecover && fall>2.38 {events.append(recover())}
            return
        }
        if var q=transfer {
            q.age+=dt
            let t=ease(0,Placement.duration,q.age)
            tubs[q.id].p=lerp(q.from,Self.socket,t)
            tubs[q.id].yaw=angle(q.yaw+angle(Self.tubYaw-q.yaw)*t)
            if q.age>=Placement.duration {
                transfer=nil;events.append(.loaded(q.id))
            } else {transfer=q}
        }
        if scene.hold {speed=0;power=0;braking=true;setCarried(dt);return}

        let powered=battery>0.001
        let asking=finiteAxis(input.throttle),push=finiteAxis(input.push),steering=finiteAxis(input.steering)
        let request=powered ? asking:0
        let (gas,turn)=assistance(request,steering,scene)
        let liftAxis=finiteAxis(input.lift)
        let liftRequest=liftAxis>0 && !powered ? 0:liftAxis
        let work=abs(gas)+abs(liftRequest)*(powered ? 1:0)
        if powered && work>0.016 {
            battery=max(0,battery-dt*(0.0005+abs(gas)*0.0045+max(0,liftRequest)*0.009
                                    + (carried != nil ? 0.0007:0)))
        }
        if battery<=0.001 && !emptyReported {
            emptyReported=true;events.append(.batteryEmpty)
        }

        hydraulic(dt,liftRequest,scene,&events)
        let loaded=carried != nil
        let top=gas>=0 ? Float(3.40):2.72
        let weight:Float=loaded ? mix(0.90,0.69,ease(0.25,0.82,lift)):1
        let manual=abs(push)>0.025 && abs(gas)<0.025
        let goal=input.brake ? 0:manual ? push*0.76:gas*top*weight
        let reversing=goal*speed<0
        let drag:Float=input.brake ? 7.45:reversing ? 4.85:abs(goal)<0.016 ? 2.55:abs(goal)<abs(speed) ? 3.0:loaded ? 1.95:2.7
        let nextSpeed=speed+clamp(goal-speed,-drag*dt,drag*dt)
        power=abs(gas);braking=input.brake || reversing || (abs(nextSpeed)<abs(speed)-0.008)
        let angleLimit=mix(1.11,0.760,ease(1.37,3.35,abs(nextSpeed)))
        let steerWant = -turn*angleLimit
        wheels.steer+=clamp(steerWant-wheels.steer,-3.8*dt,3.8*dt)
        let d=(speed+nextSpeed)*0.5*dt
        let k = -tan(wheels.steer)/Self.wheelbase
        let spin=d*k
        let half=spin*0.5
        let sinc=abs(half)<0.00001 ? 1:sin(half)/half
        let nextYaw=angle(yaw+spin)
        let nextFront=pose.front+dir(yaw+half)*(d*sinc)
        let candidate=Pose(p:nextFront-dir(nextYaw)*Self.axleFront,yaw:nextYaw)
        if abs(d)>0.000001 {
            if let obstacle=blocked(candidate,scene) {
                let severity=abs(nextSpeed)+abs(spin)*23
                if severity>0.14 && lastHit==0 {
                    lastHit=0.37
                    events.append(.hit(obstacle,min(4.9,severity)))
                    if let carried {
                        tubs[carried].scuff=sat(tubs[carried].scuff+ease(0.55,3.4,severity)*0.11)
                    }
                }
                speed=0;braking=true
            } else {
                p=candidate.p;yaw=nextYaw;speed=nextSpeed
                wheels.left=angle(wheels.left+(d+spin*Self.axleWidth)/Self.frontRadius)
                wheels.right=angle(wheels.right+(d-spin*Self.axleWidth)/Self.frontRadius)
                wheels.tail=angle(wheels.tail+d/(cos(wheels.steer)*Self.rearRadius))
                if candidate.front.y<Self.lipZ-0.07 &&
                    Self.lipGapX.contains(candidate.front.x) {
                    phase = .falling;fall=0;savedFallSpeed=speed;speed=0
                    if let carried {tubs[carried].scuff=sat(tubs[carried].scuff+0.24)}
                    events.append(.dockFall)
                }
            }
        } else {speed=nextSpeed}
        setCarried(dt)
    }

    private func finiteAxis(_ x:Float)->Float {x.isFinite ? clamp(x,-1,1):0}

    private mutating func hydraulic(_ dt:Float,_ request:Float,_ scene:Scene,_ events:inout [Event]) {
        guard abs(request)>0.001 else {return}
        let before=lift
        let rate:Float=request>0 ? (carried==nil ? 0.68:0.53):0.64
        var proposed=clamp(lift+request*rate*dt,0,Self.maxLift)
        if let carried {
            let bedAt=Self.bed+Self.latchHeight
            if request<0,let a=dockAlignment(scene),dockReach(a),before>=bedAt-0.004 && proposed<=bedAt {
                proposed=bedAt
                if carried==correct {
                    lift=proposed
                    var tub=tubs[carried]
                    tub.support = .parcel;tub.elevation=Self.bed
                    transfer=Placement(id:carried,from:tub.p,yaw:tub.yaw)
                    tubs[carried]=tub
                    delivered=carried;self.carried=nil;wrongHold=false
                    events.append(.loading(carried))
                } else if !wrongHold {
                    wrongHold=true;events.append(.wrong(carried))
                }
            } else if request<0,let a=dockAlignment(scene),a.depth<1.0 && abs(a.side)<0.81 {
                // The tub cannot be put down in the Parcel's rear footwell.
                // Keep the hydraulics above the bed so reverse stays available.
                proposed=max(proposed,min(before,bedAt))
            } else if request<0 && proposed<=Self.latchHeight {
                let tub=tubs[carried]
                let shape=OBB(pose.loadPoint,Self.tubSize,tub.yaw)
                if clearDrop(shape,carried,scene) && abs(speed)<0.38 {
                    tubs[carried].p=shape.p
                    tubs[carried].elevation=0;tubs[carried].support = .floor
                    self.carried=nil;wrongHold=false
                    events.append(.putDown(carried))
                } else {proposed=Self.latchHeight+0.003}
            }
            if request>0 && proposed>bedAt+0.115 {wrongHold=false}
            if dockAlignment(scene)==nil {wrongHold=false}
        } else if request>0 && delivered==nil,let a=nearestTub(),let id=a.id,a.pickup && abs(speed)<0.68,
                  before<=tubs[id].elevation+Self.latchHeight+0.005,
                  proposed>=tubs[id].elevation+Self.latchHeight {
            let bin=tubs[id]
            let f=pose.f
            shift=V2(dot(bin.p-carryPoint,right(f)),dot(bin.p-carryPoint,f))
            loadBackwards=dot(dir(bin.yaw),f)<0
            let root=angle(yaw+(loadBackwards ? pi:0))
            spin=angle(bin.yaw-root)
            gather=0;carried=id;tubs[id].support = .carried
            events.append(.picked(id))
        }
        if request<0 && scene.vanPresent && Self.vanBody.penetration(pose.forks)>0.003 {
            proposed=max(proposed,min(before,Self.bed+Self.latchHeight-0.014))
        }
        lift=proposed
    }

    private mutating func setCarried(_ dt:Float) {
        guard let carried else {return}
        gather=min(0.29,gather+dt)
        let f=direction,remain=1-ease(0,0.29,gather)
        let run=Self.loadReach+shift.y*remain+0.59*ease(0.14,0.73,fall)
        let forward=run*cos(pitch)-loadHeight*sin(pitch)
        tubs[carried].p=p+f*forward+right(f)*(shift.x*remain)
        tubs[carried].yaw=angle(yaw+(loadBackwards ? pi:0)+spin*remain)
        tubs[carried].pitch=loadBackwards ? -pitch:pitch
        tubs[carried].elevation=truckY+loadHeight*cos(pitch)+run*sin(pitch)
    }

    private func clearDrop(_ box:OBB,_ id:Int,_ scene:Scene)->Bool {
        if floorBound(box) != nil || staticBlock(box,0,Self.tubTop,scene) != nil {return false}
        if scene.vanPresent && Self.vanBody.penetration(box)>0 {return false}
        return !tubs.contains{$0.id != id && $0.support == .floor && $0.box.penetration(box)>0}
    }

    private func blocked(_ at:Pose,_ scene:Scene)->Surface? {
        let old=pose,body=at.body,forks=at.forks
        if let solid=staticBlock(body,0,2.125,scene,previous:old.body) {return solid}
        if let edge=floorBound(body) {return edge}
        if scene.vanPresent && enters(body,Self.vanBody,previous:old.body) {return .van}
        if let block=staticBlock(forks,lift+0.032,lift+0.071,scene,previous:old.forks) {return block}
        if scene.vanPresent && Self.vanBody.penetration(forks)>0.003 && !vanChannel(at,forks,true,scene) {return .sill}
        for tub in tubs where tub.support == .floor {
            if body.penetration(tub.box)>0.010 {return .tub}
            if lift<tub.elevation+Self.tubTop-0.014 && forks.penetration(tub.box)>0.008 {
                let a=alignment(tub,at)
                if lift>tub.elevation+0.075 || !a.square {return .tub}
            }
        }
        if let carried {
            let remain=1-ease(0,0.29,gather)
            let centre=at.loadPoint+(right(at.f)*shift.x+at.f*shift.y)*remain
            let tubYaw=angle(at.yaw+(loadBackwards ? pi:0)+spin*remain)
            let body=OBB(centre,Self.tubSize,tubYaw)
            if let block=staticBlock(body,loadHeight,loadHeight+Self.tubTop,scene,previous:tubs[carried].box) {
                return block
            }
            if scene.vanPresent && Self.vanBody.penetration(body)>0.005 && !vanChannel(at,body,false,scene) {
                return .sill
            }
            if loadHeight<Self.tubTop-0.022 &&
                tubs.contains(where:{$0.support == .floor && $0.box.penetration(body)>0.010}) {return .tub}
        }
        return nil
    }

    private func vanChannel(_ truck:Pose,_ body:OBB,_ blades:Bool,_ scene:Scene)->Bool {
        guard scene.vanReady,carried != nil || loading || solved,
              truck.p.x<Self.rearSill,abs(angle(truck.yaw-pi/2))<0.24,
              abs(body.p.y-Self.dockZ)+(blades ? 0.445:0.646)<0.955 else {return false}
        return blades ? lift+0.070>Self.bed-0.035:loadHeight>Self.bed-0.038
    }

    /// Clearance of a bumper or tyre on the usable work surface. The
    /// curtain/roller walls below also cover the overhanging fork tips.
    private func floorBound(_ box:OBB)->Surface? {
        let x=box.r*box.half.x,z = -right(box.r)*box.half.y
        for p in [box.p-x-z,box.p+x-z,box.p-x+z,box.p+x+z] {
            if Self.roomX.contains(p.x) && Self.roomZ.contains(p.y) {continue}
            if (454.49...465.8).contains(p.x) && Self.eastDoorZ.contains(p.y) {continue}
            if Self.southDoorX.contains(p.x) && (967.7...982.51).contains(p.y) {
                if p.y>=Self.lipZ+0.15 || Self.lipGapX.contains(p.x) {continue}
                return .kerb
            }
            return p.x<Self.roomX.lowerBound ? .floor:.wall
        }
        return nil
    }

    private func enters(_ box:OBB,_ solid:OBB,previous:OBB?)->Bool {
        let depth=solid.penetration(box)
        if depth<=0.006 {return false}
        // A scripted shutter or another actor may contact the forklift
        // before this frame. Preserve a direction that unwinds the contact.
        return depth>=(previous.map{solid.penetration($0)-0.00005} ?? 0)
    }

    private func staticBlock(_ box:OBB,_ low:Float,_ high:Float,_ scene:Scene,previous:OBB?=nil)->Surface? {
        for (wall,mat) in Self.rim(scene.eastOpen,scene.southOpen) {
            if enters(box,wall,previous:previous) {return mat}
        }
        for item in scene.obstacles where low<item.high && high>item.low {
            if enters(box,item.box,previous:previous) {return .fixture}
        }
        return nil
    }

    private static func rim(_ east:Bool,_ south:Bool)->[(OBB,Surface)] {
        // The pedestrian strip is an operating boundary for the truck.
        // There is no rendered divider or obstacle for a person on foot.
        var walls:[(OBB,Surface)]=[
            (OBB(V2(443.75,1004.58),V2(21.5,0.16)),.wall),
            (OBB(V2(432.93,993.5),V2(0.14,22.0)),.floor)
        ]
        func edge(_ a:Float,_ b:Float,_ width:Float)->(OBB,Surface) {
            (OBB(V2(454.58,(a+b)*0.5),V2(width,b-a)),.wall)
        }
        if east {
            walls.append(edge(982.5,eastDoorZ.lowerBound,0.16))
            walls.append(edge(eastDoorZ.upperBound,1004.5,0.16))
        } else {
            walls.append((OBB(V2(454.58,993.5),V2(0.16,22.0)),.curtain))
        }
        if south {
            walls.append((OBB(V2(440.0,982.42),V2(14.0,0.16)),.wall))
            walls.append((OBB(V2(453.75,982.42),V2(1.5,0.16)),.wall))
        } else {
            walls.append((OBB(V2(443.75,982.42),V2(21.5,0.16)),.curtain))
        }
        return walls
    }
}
