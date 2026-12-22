import Foundation
import simd

/// Loveday packs up her stage and walks all her pieces to the Helston
/// bus. The action is keyed to the flash. Its saved clock can wait for Jo.
struct PipMarch:Codable {
    // The sign is nearly as wide as this footway. Passers-by use the
    // opposite pavement until the board reaches the first bus. Jo and
    // parked vehicles are never filtered out of the contact sweep.
    static func onSet(_ p:V2)->Bool {
        p.x < -3.81 && p.x > (p.y<25 ? -11.68:-8.32) && p.y>6.5 && p.y<51.5
    }
    static let begin:Float=39
    static let reachBoard:Float=45.10
    static let liftBoard:Float=45.61
    static let takeLady:Float=40.33
    static let depart:Float=47.43
    static let runs:Float=48
    static let end:Float=58
    static let height:Float=1.56/1.7562
    static let start=PipCar.bay+V2(-2.26,-0.98)
    static let sign=V2(-7.10,9)
    static let approach=V2(-7.37,9.492)
    static let scoop=V2(-7.43,14.894)
    static let turnFeet=V2(-6.947,9.924)
    static let grip=V3(-0.313,0.994,0.039)

    enum Event:Equatable {case takesLady,raisesBoard,runs,atDoor}
    struct Obstacle {
        var hull:OBB
        var velocity=V2.zero
        var footRadius:Float?=nil

        var stationaryFoot:Bool {footRadius != nil && length_squared(velocity)<sq(0.12)}

        func depth(in shape:OBB,after dt:Float=0)->Float {
            var forecast=hull
            forecast.p+=velocity*dt
            if let radius=footRadius {return radius-shape.distanceTo(forecast.p)}
            return shape.penetration(forecast)
        }
        static func foot(_ p:V2,_ speed:V2 = .zero,_ radius:Float=0.38)->Self {
            Self(hull:OBB(p,V2(repeating:radius*2)),velocity:speed,footRadius:radius)
        }
        static func car(_ p:V2,_ yaw:Float,_ model:Vehicle,_ speed:V2 = .zero)->Self {
            Self(hull:OBB(p,V2(model.width,model.length),yaw),velocity:speed)
        }
    }

    struct Frame {
        let feet:Basis
        let lady:Basis?
        let board:Basis
        let skids:Basis
        let radio,tripod:Basis
        let leftHand,rightHand:V3?
        var pace,phase:Float
        let carry,glance,sit,ladySit:Float
        let takingBoard:Bool
        let hasLiftedLady:Bool
        var sidePhase:Float=0

        /// The raw model faces Wick at +Z. Both of these frames face
        /// directly out from their actual letter planes.
        var wickFace:Basis {board.moved(V3(0,1,0.0183))}
        var titleFace:Basis {board.moved(V3(0,1,-0.0183),pi)}
        var footfalls:Int {max(0,Int(floor((phase-sidePhase)/pi)))}

        var hulls:[OBB] {movingHulls.compactMap{$0}}

        func footObstacles(near p:V2,range:Float=5)->[PavementContact.Obstacle] {
            hulls.filter{$0.distanceTo(p)<range}.map(PavementContact.Obstacle.vehicle)
        }

        func stop(_ path:PavementContact.Motion)->Float? {contact(path)?.0}

        fileprivate func contact(_ path:PavementContact.Motion)->(Float,OBB)? {
            let travel=path.travel
            var nearest:(Float,OBB)?
            for box in hulls where box.distanceTo(path.from)<travel+4.1 {
                if let t=PavementContact.stop(travel,{-path.box($0).penetration(box)}),
                   t<(nearest?.0 ?? 1) {nearest=(t,box)}
            }
            return nearest
        }

        fileprivate var movingHulls:[OBB?] {
            let actor=OBB(xz(feet.p),V2(0.51,0.49),yawOf(xz(feet.z)))
            let depth=0.072+0.80*length(xz(board.y))
            let flat=takingBoard ? OBB(xz(board.at(up)),V2(1.91,depth),yawOf(xz(board.z))):nil
            let passenger:OBB?
            if let lady,hasLiftedLady {
                let head=lady.at(V3(0,1.49,0)),p=xz(lady.p),q=xz(head)
                let direction=yawOf(q-p)
                passenger=OBB((p+q)/2,V2(0.39,max(0.33,distance(p,q)+0.24)),direction)
            } else {passenger=nil}
            return [actor,flat,passenger]
        }
    }

    struct Route {
        fileprivate let down:Track,up:Track
        fileprivate let phase:[Float]
        fileprivate let busShell:Basis
        fileprivate let map:Catalog
        fileprivate let floorBoard:Basis
        fileprivate let staticLady:Basis
        fileprivate let startYaw:Float
        fileprivate let passingWalls:[OBB]
        var distanceToBus:Float {up.length}

        init(_ map:Catalog,busShell:Basis,startYaw:Float=1.12) {
            self.map=map;self.busShell=busShell;self.startYaw=startYaw
            passingWalls=map.walls.values.flatMap{$0}.filter{
                $0.type != 3 && distance_squared($0.shape.p,V2(-7,29))<sq(28)
            }.map(\.shape)+[Morning.propFoot]
            let finish=busShell.at(PipBus.sockets(0,takingLady:true).loveday.p)
            down=Track([PipMarch.scoop,V2(-7.72,13.40),V2(-7.67,11.60),PipMarch.approach])
            up=Track([PipMarch.turnFeet,V2(-7.21,11.58),V2(-7.60,13.00),V2(-7.71,16.24),
                      V2(-7.56,18.10),V2(-6.51,20.47),V2(-6.15,22.22),V2(-6.10,26.1),
                      V2(-5.95,30.26),V2(-5.80,33.2),V2(-5.62,37.5),V2(-5.75,42.1),
                      V2(finish.x-0.19,finish.z-1.1),xz(finish)])
            floorBoard=Basis(v3(PipMarch.sign,map.contactY(PipMarch.sign)))
            let p=PipCar.boardFeet
            staticLady=Basis(v3(p,map.contactY(p)+0.047),pi-0.12)
            var gait=[Float(0)]
            for i in 1...Int((PipMarch.end-PipMarch.begin)*60) {
                let t=PipMarch.begin+(Float(i)-0.5)/60
                let v=Self.pace(t,down,up)
                gait.append(gait.last!+Gait(v).advance(v/60,PipMarch.height))
            }
            phase=gait
        }

        fileprivate static func pace(_ t:Float,_ down:Track,_ up:Track)->Float {
            if t<40.72 {return budget(t,39.11,40.60,distance(PipMarch.start,PipMarch.scoop),0.32,0.42).1}
            if t<PipMarch.reachBoard {return budget(t,40.72,PipMarch.reachBoard,down.length,0.65,0.62).1}
            if t<PipMarch.depart {
                let window=PipMarch.depart-45.58,u=sat((t-45.58)/window)
                return distance(PipMarch.approach,PipMarch.turnFeet)*6*u*(1-u)/window
            }
            return budget(t,PipMarch.depart,PipMarch.end,up.length,0.94,1.04).1
        }

        fileprivate func phaseAt(_ t:Float)->Float {
            let i=clamp((t-PipMarch.begin)*60,0,Float(phase.count-1))
            return mix(phase[Int(i)],phase[min(phase.count-1,Int(i)+1)],i-Float(Int(i)))
        }
    }

    fileprivate struct Track {
        private let points:[(V2,Float)]
        var length:Float {points.last!.1}

        init(_ knots:[V2]) {
            var path=[(knots[0],Float(0))]
            func append(_ q:V2) {
                let p=path.last!,d=distance(q,p.0)
                if d>0.0001 {path.append((q,p.1+d))}
            }
            for i in 1..<(knots.count-1) {
                let a=knots[i-1],b=knots[i],c=knots[i+1]
                let r=min(0.74,distance(a,b)*0.32,distance(b,c)*0.32)
                let low=b-unit(b-a)*r,high=b+unit(c-b)*r
                append(low)
                for j in 1...12 {
                    let u=Float(j)/12,v=1-u
                    append(low*(v*v)+b*(2*u*v)+high*(u*u))
                }
            }
            append(knots.last!)
            points=path
        }

        func p(_ s:Float)->V2 {
            let x=clamp(s,0,length)
            var i=0,j=points.count-1
            while j-i>1 {
                let m=(i+j)/2
                if points[m].1>x {j=m} else {i=m}
            }
            let a=points[i],b=points[j]
            return lerp(a.0,b.0,(x-a.1)/(b.1-a.1))
        }

        func yaw(_ s:Float)->Float {yawOf(unit(p(s+0.46)-p(s-0.46)))}
    }

    /// Normalizing the distance after a smooth linear takeoff and stop
    /// preserves the actual length of the footpath and the frame clocks.
    private static func budget(_ t:Float,_ a:Float,_ b:Float,_ metres:Float,
                               _ rise:Float,_ fall:Float)->(Float,Float) {
        let peak=metres/(b-a-0.5*(rise+fall))
        let age=clamp(t-a,0,b-a),left=b-a-age
        if age<rise {return (peak*sq(age)/(2*rise),peak*age/rise)}
        if left<fall {return (metres-peak*sq(left)/(2*fall),peak*left/fall)}
        return ((age-rise*0.5)*peak,peak)
    }

    private(set) var time=begin
    private(set) var waiting=false
    private var pass:Pass?
    var atDoor:Bool {time>=Self.end}
    var valid:Bool {
        time.isFinite && (Self.begin...Self.end).contains(time) && (pass?.valid(at:time) ?? true)
    }

    /// A short sway in world metres. The feet, flat, dummy and kit follow
    /// the same displacement. An interrupted pass holds its actual pose.
    private struct Pass:Codable {
        let start,end:Float
        let side:V2
        // A save made at the old stop, or a person entering at arm's
        // length, needs a planted sidestep before forward travel resumes.
        var shuffle:Float?
        static let gather:Float=0.57
        static let settle:Float=0.67
        static let maxOffset:Float=0.90

        func offset(at t:Float)->V2 {
            side*ease(0,Self.gather,shuffle ?? (t-start))*(1-ease(end-Self.settle,end,t))
        }
        func valid(at time:Float)->Bool {
            start.isFinite && end.isFinite && start>=PipMarch.runs && time>=start && time<end &&
            end<=PipMarch.end-1.18 && (1.45...2.13).contains(end-start) &&
            side.x.isFinite && side.y.isFinite && length_squared(side)<=sq(Self.maxOffset+0.0001) &&
            (shuffle.map{$0.isFinite && (0...Self.gather).contains($0) && ($0==Self.gather || time==start)} ?? true)
        }
    }

    static func sample(_ secondsFromFlash:Float,on route:Route,takingLady:Bool,
                       motion:Float=1,laneOffset:V2 = .zero)->Frame {
        let t=secondsFromFlash.isFinite ? clamp(secondsFromFlash,begin,end):begin
        let atBus=entry(on:route,takingLady:takingLady)
        if t>=end {return atBus}
        let stride=Route.pace(t,route.down,route.up)
        let pace=stride*sat(motion),phase=route.phaseAt(t)
        let ready=ease(56.87,end,t)
        let run=t>=depart
        var p:V2,yaw:Float
        if t<40.72 {
            let d=distance(start,scoop)
            let s=budget(t,39.11,40.60,d,0.32,0.42).0
            p=lerp(start,scoop,s/d)
            yaw=route.startYaw+angle(0.82-route.startYaw)*ease(39.11,40.60,t)
        } else if t<reachBoard {
            let s=budget(t,40.72,reachBoard,route.down.length,0.65,0.62).0
            p=route.down.p(s)
            let heading=route.down.yaw(s)
            yaw=0.82+angle(heading-0.82)*ease(40.72,41.57,t)
            yaw+=angle(pi-0.07-yaw)*ease(44.55,45.10,t)
        } else if !run {
            let step=ease(45.58,depart,t)
            p=lerp(approach,turnFeet,step)
            let south=pi-0.07
            yaw=south+angle(route.up.yaw(0)-south)*ease(46.04,depart,t)
        } else {
            let s=budget(t,depart,end,route.up.length,0.94,1.04).0
            p=route.up.p(s);yaw=route.up.yaw(s)
            yaw+=angle(yawOf(xz(atBus.feet.z))-yaw)*ready
        }
        // Let the planted stride take a low kerb over two contacts.
        // The catalogue's discrete surface pick can otherwise change
        // height by the full kerb between adjacent 60 Hz samples.
        p+=laneOffset
        let footLine=dir(run ? route.up.yaw(budget(t,depart,end,route.up.length,0.94,1.04).0):yaw)
        let far=route.map.contactY(p-footLine*0.32)+route.map.contactY(p+footLine*0.32)
        let near=route.map.contactY(p-footLine*0.16)+route.map.contactY(p+footLine*0.16)
        let ground=(far+2*near+2*route.map.contactY(p))/8
        let feet=Basis(v3(p,mix(ground,atBus.feet.p.y,ready)),yaw)
        let moving=ease(0,2.3,stride),beat=sin(phase)
        let carried=feet.moved(V3(0.055+0.012*cos(phase)*moving,
                                    1.119+0.024*beat*moving,0.451),pi+0.056*beat*moving,
                                -0.087-0.042*beat*moving,0.05*cos(phase)*moving).moved(-up)
        let grab=ease(liftBoard,46.11,t),rotate=ease(46.06,47.46,t)
        let lift=route.floorBoard.moved(V3(0.17*grab,0.17*grab,-0.029*grab),0,0.10*grab)
        var panel=blend(lift,carried,rotate)
        // Keep the attachment inside Loveday's fitted .534 m sleeve
        // reach while she changes which side of the panel faces out.
        if t>liftBoard && t<depart+0.1 {
            let shoulder=feet.at(V3(0.224,1.215,0.040))
            let hand=panel.at(grip)-shoulder
            let reach=length(hand),excess=max(0,reach-0.493)
            panel.p-=unit(hand)*excess*ease(liftBoard,45.78,t)
        }
        panel=blend(panel,atBus.board,ready)

        let ladHold=feet.moved(V3(-0.438-0.020*beat*moving,0.953+0.020*cos(phase)*moving,-0.348),
                                0.07+0.06*sin(phase)*moving,-1.17+0.077*beat*moving,0.08)
        let carriedLady=ladHold.moved(-up*PipLady.hipHeight)
        let liftLady=ease(takeLady,41.58,t)
        let lady=takingLady ? atBus.lady.map {
            blend(blend(route.staticLady,carriedLady,liftLady),$0,ready)
        }:nil
        let left=lady?.at(up*PipLady.hipHeight+PipLady.carryGrip)
        let held=panel.at(grip)
        let handIn=ease(44.44,liftBoard,t)
        let natural=feet.at(V3(0.285,0.847,0.103))
        let right=t>44.44 ? lerp(natural,held,handIn):nil
        let leftHand=takingLady && t>=39.44 ? left.map{lerp(feet.at(V3(-0.278,0.867,0.17)),
                                                        $0,ease(39.44,takeLady,t))}:nil
        let radio=radioAt(feet,phase,moving,handIn)
        let tripod=tripodAt(feet,phase,moving)
        let glance=0.13*(1-ready)*sin(0.99*t)-0.24*ease(44.4,45.38,t)*(1-rotate)
        return Frame(feet:feet,lady:lady,board:panel,skids:route.floorBoard,
                     radio:blend(radio,atBus.radio,ready),tripod:blend(tripod,atBus.tripod,ready),
                     leftHand:leftHand,rightHand:right,pace:pace,phase:phase,carry:1,glance:glance,sit:0,ladySit:0,takingBoard:t>liftBoard,hasLiftedLady:t>takeLady)
    }

    static func entry(on route:Route,takingLady:Bool)->Frame {
        let local=PipBus.sockets(0,takingLady:takingLady),shell=route.busShell
        return boarding(local,in:shell,on:route,takingLady:takingLady)
    }

    /// Use the same renderer on the bus sofas. Input is the BUS-LOCAL
    /// sockets from the bus controller, before the art frame multiplies.
    static func boarding(_ socket:PipBus.Boarding,in shell:Basis,on route:Route,takingLady:Bool)->Frame {
        let feet=shell.applied(to:socket.loveday)
        let lady=takingLady ? socket.lady.map{shell.applied(to:$0)}:nil
        let board=shell.applied(to:socket.board).moved(.zero,pi).moved(-up)
        let stage=route.phase.last!+Gait(1.68).advance(socket.metres,height)
        let running=ease(0,2.2,socket.pace)
        let clear=socket.carry>0.05
        let tripod=blend(tripodAt(feet,stage,running),
                         feet.moved(V3(-0.076,0.298,0.28),pi*0.5,0,-1.17),socket.sit)
        return Frame(feet:feet,lady:lady,board:board,skids:route.floorBoard,
                     radio:radioAt(feet,stage,running,1).moved(V3(0,-0.17*socket.sit,-0.14*socket.sit)),
                     tripod:tripod,
                     leftHand:clear ? lady?.at(up*PipLady.hipHeight+PipLady.carryGrip):nil,
                     rightHand:clear ? board.at(grip):nil,pace:socket.pace,phase:stage,carry:socket.carry,
                     glance:0,sit:socket.sit,ladySit:socket.sit,takingBoard:true,hasLiftedLady:lady != nil)
    }

    private static func radioAt(_ feet:Basis,_ phase:Float,_ moving:Float,_ elbow:Float)->Basis {
        feet.moved(V3(0.267,1.021-0.065*elbow+0.015*sin(phase)*moving,
                      mix(0.099,0.203,elbow)+0.016*cos(phase)*moving),
                   1.08+0.14*elbow,0.18-0.085*elbow+0.18*elbow*moving*cos(phase),
                   -0.18*elbow+0.14*moving*sin(phase))
    }

    private static func tripodAt(_ feet:Basis,_ phase:Float,_ moving:Float)->Basis {
        feet.moved(V3(-0.036,0.441+0.017*cos(phase)*moving,-0.171),-0.09,
                   0.128+0.026*sin(phase)*moving,-0.222+0.047*cos(phase)*moving)
    }

    private static func blend(_ a:Basis,_ b:Basis,_ t:Float)->Basis {
        if t<=0 {return a}
        if t>=1 {return b}
        let x=simd_quatf(simd_float3x3(a.x,a.y,a.z)),y=simd_quatf(simd_float3x3(b.x,b.y,b.z))
        let r=simd_float3x3(simd_slerp(x,y,t))
        return Basis(p:lerp(a.p,b.p,t),x:r.columns.0,y:r.columns.1,z:r.columns.2)
    }

    /// Apply after live foot and car movement. Null travel inputs pause
    /// the authored time at a safe frame while ordinary street time runs.
    mutating func step(_ dt:Float,secondsFromFlash:Float,on route:Route,takingLady:Bool,
                       obstacles:[Obstacle]=[])->[Event] {
        guard dt.isFinite,dt>0,secondsFromFlash.isFinite,secondsFromFlash>=Self.begin,!atDoor else {return []}
        let d=min(dt,1/30),old=time,next=min(Self.end,secondsFromFlash,time+d)
        guard next>old else {return []}
        let before=Self.sample(old,on:route,takingLady:takingLady,laneOffset:pass?.offset(at:old) ?? .zero)
        if pass==nil && old>=Self.runs && old<Self.end-3.3 {
            pass=Self.plan(from:before,time:old,on:route,takingLady:takingLady,around:obstacles,
                           fromHold:waiting)
        }
        if var plan=pass,let shuffle=plan.shuffle,shuffle<Pass.gather {
            plan.shuffle=min(Pass.gather,shuffle+d)
            let across=Self.sample(old,on:route,takingLady:takingLady,laneOffset:plan.offset(at:old))
            waiting=Self.blocked(before,across,obstacles,d)
            if !waiting {pass=plan}
            return []
        }
        let after=Self.sample(next,on:route,takingLady:takingLady,laneOffset:pass?.offset(at:next) ?? .zero)
        waiting=Self.blocked(before,after,obstacles,d)
        if waiting {return []}
        time=next
        if let pass,next>=pass.end {self.pass=nil}
        var events=[Event]()
        if takingLady && old<Self.takeLady && next>=Self.takeLady {events.append(.takesLady)}
        if old<Self.liftBoard && next>=Self.liftBoard {events.append(.raisesBoard)}
        if old<Self.runs && next>=Self.runs {events.append(.runs)}
        if next>=Self.end {events.append(.atDoor)}
        return events
    }

    func frame(on route:Route,takingLady:Bool)->Frame {
        var frame=Self.sample(time,on:route,takingLady:takingLady,motion:waiting ? 0:1,
                              laneOffset:pass?.offset(at:time) ?? .zero)
        if let fade=pass?.shuffle,fade<Pass.gather {
            let u=fade/Pass.gather
            frame.pace=waiting ? 0:0.82*sin(pi*u)
            frame.sidePhase=tau*u
            frame.phase+=frame.sidePhase
        }
        return frame
    }

    private static func plan(from frame:Frame,time:Float,on route:Route,takingLady:Bool,
                             around obstacles:[Obstacle],fromHold:Bool)->Pass? {
        let p=xz(frame.feet.p),f=xz(frame.feet.z)
        let nearby=obstacles.filter{distance_squared($0.hull.p,p)<sq(6.2)}
        let people=nearby.filter{
            $0.stationaryFoot && dot($0.hull.p-p,f)>0.2 && distance_squared($0.hull.p,p)<sq(4.9)
        }
        if people.isEmpty {return nil}
        func pose(_ age:Float)->Frame {
            sample(time+age,on:route,takingLady:takingLady)
        }
        // Look far enough ahead to make the first planted lateral step
        // before the edge of the flat reaches the person's shoulders.
        var conflict:Float?
        for i in 1...36 {
            let age=Float(i)*0.025
            if pose(age).hulls.contains(where:{ box in people.contains{ $0.depth(in:box)>(-0.028) } }) {
                conflict=age
                break
            }
        }
        guard let conflict else {return nil}
        let duration=max(1.57,conflict+1.17)
        let n=Int(ceil(duration*45))
        let frames=(0...n).map { i -> (Float,Frame) in
            let at=duration*Float(i)/Float(n)
            return (time+at,i==0 ? frame:pose(at))
        }
        let axis=right(unit(f))
        let preferred:Float=people.contains{dot($0.hull.p-p,axis)>0} ? -1:1
        let fixed=nearby.filter{length_squared($0.velocity)<sq(0.16)}
        func clear(_ frame:Frame,_ delta:V2)->Bool {
            let feet=xz(frame.feet.p)
            return frame.hulls.allSatisfy { original in
                var shape=original;shape.p+=delta
                return fixed.allSatisfy{ $0.depth(in:shape)<=(-0.024) } &&
                       route.passingWalls.allSatisfy{ shape.penetration($0)<=(-0.015) }
            } && route.map.world.edgeDistance(feet+delta)>0.30 &&
            abs(route.map.contactY(feet+delta)-route.map.contactY(feet))<0.15
        }
        for metres:Float in [0.33,0.46,0.61,0.76,Pass.maxOffset] {
            for direction in [preferred,-preferred] {
                var candidate=Pass(start:time,end:time+duration,side:axis*direction*metres,
                                   shuffle:fromHold ? Pass.gather:nil)
                if fromHold && !(0...32).allSatisfy({clear(frame,candidate.side*Float($0)/32)}) {continue}
                if frames.allSatisfy({clear($0.1,candidate.offset(at:$0.0))}) {
                    if fromHold {candidate.shuffle=0}
                    return candidate
                }
            }
        }
        return nil
    }

    private static func blocked(_ old:Frame,_ new:Frame,_ blocks:[Obstacle],_ dt:Float)->Bool {
        let a=old.movingHulls,b=new.movingHulls
        for j in b.indices {
            guard let to=b[j] else {continue}
            let from=a[j] ?? to
            let movement=distance(from.p,to.p)+distance(from.r,to.r)*length(from.half)
            guard movement>0.00004 || a[j]==nil else {continue}
            for item in blocks where distance_squared(item.hull.p,to.p)<sq(9) {
                let oldDepth=item.depth(in:from),depth=item.depth(in:to,after:dt)
                if depth>max(0.005,oldDepth+0.001) {return true}
                if a[j]==nil && depth>0.004 {return true}
            }
        }
        return false
    }
}

extension Game {
    /// The prologue owns the old pose for this reciprocal road sweep.
    /// Jo can back out and can steer tangentially away from the contact.
    func pipMarchDriverClear(_ path:PavementContact.Motion,_ pose:PipMarch.Frame)->V2 {
        guard onPublicStreet,state.lift<0.31,let (t,hull)=pose.contact(path) else {return path.to}
        let pressed=path.box(min(1,t+0.013/max(0.013,path.travel)))
        let push=pressed.separate(hull)
        let n=unit(length_squared(push)>0.0000001 ? push:pressed.p-hull.p)
        let velocity=state.direction*state.speed+right(state.direction)*state.slide
        let remaining=velocity-n*min(0,dot(n,velocity))
        state.yaw=angle(path.yaw+path.spin*t)
        state.speed=dot(state.direction,remaining)
        state.slide=dot(right(state.direction),remaining)
        return path.box(t).p
    }

    func pipMarchObstacles(near p:V2)->[PipMarch.Obstacle] {
        func local(_ q:V2)->Bool {distance_squared(p,q)<sq(17)}
        var obstacles=[PipMarch.Obstacle]()
        for walker in people where local(walker.p) {
            obstacles.append(.foot(walker.p,dir(walker.yaw)*walker.strideSpeed,0.32))
        }
        for car in state.parked where car.onStreet && local(car.p) {
            obstacles.append(.init(hull:car.box))
        }
        for car in traffic where local(car.p) {
            obstacles.append(.init(hull:car.box,velocity:dir(car.yaw)*car.speed))
        }
        for cop in state.law.cops where local(cop.p) {
            obstacles.append(.init(hull:cop.hull,velocity:dir(cop.yaw)*cop.speed))
        }
        if onPublicStreet,!state.aboard,local(state.pos) {
            if let car=state.car {
                obstacles.append(.car(state.pos,state.yaw,car.model,state.direction*state.speed+right(state.direction)*state.slide))
            } else {obstacles.append(.foot(state.pos,state.velocity,PavementContact.joRadius))}
        }
        return obstacles
    }
}
