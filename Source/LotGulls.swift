import Foundation
import simd

/// Birds assigned to the Parcel carrying Lot 47. The ambient seagulls have
/// their own roosts and RNG. This flock follows the van, even when Jo is on foot.
struct LotGulls:Codable {
    enum Mode:UInt8,Codable {case road, quiet, leave}

    struct Input {
        var position:V3                 // sprung van datum, at road height
        var yaw:Float
        var speed:Float=0,slide:Float=0 // signed m/s, along +z and +x
        var brake=false,horn=false
        var fish=0                     // newly spilled fish this tick
        var jolt:Float=0               // 0...1, contact/abrupt driving
        var mode:Mode = .road
        var windowOpen=false           // a clear left passenger opening
        var pitch:Float=0,roll:Float=0  // sprung shell angles; match the draw rig when available

        var velocity:V3 {
            let f=dir(yaw)
            return v3(f*speed+right(f)*slide)
        }
        private var axes:(x:V3,y:V3,z:V3) {
            let f=v3(dir(yaw)),r=v3(right(xz(f)))
            let y=up*cos(pitch)-f*sin(pitch)
            return (r*cos(roll)+y*sin(roll),y*cos(roll)-r*sin(roll),f*cos(pitch)+up*sin(pitch))
        }
        func world(_ q:V3)->V3 {
            let b=axes
            return position+b.x*q.x+b.y*q.y+b.z*q.z
        }
        func local(_ q:V3)->V3 {
            let b=axes,d=q-position
            return V3(dot(b.x,d),dot(b.y,d),dot(b.z,d))
        }
    }

    enum Spot:UInt8,CaseIterable,Codable {
        case roof, leftMirror, rightMirror, bonnet, dash
        var feet:V3 {
            switch self {
            case .roof:return V3(0,2.406,-0.94)
            case .leftMirror:return V3(-1.100,1.681,1.550)
            case .rightMirror:return V3(1.100,1.681,1.550)
            case .bonnet:return V3(-0.647,1.050,2.165)
            case .dash:return V3(-0.642,1.6313,1.538)
            }
        }
        var yaw:Float {
            switch self {
            case .roof:return 2.83
            case .leftMirror:return pi*0.5
            case .rightMirror:return -pi*0.5
            case .bonnet:return pi-0.22
            case .dash:return -pi*0.5+0.085
            }
        }
        var pitch:Float {self == .bonnet ? 0.254:0}
        var bank:Float {self == .bonnet ? -0.030:self == .dash ? 0.13:0}
        var bodyRise:Float {self == .dash ? 0.169:0.216}
        var admission:Float {
            switch self {
            case .roof:return 11
            case .leftMirror,.rightMirror:return 17
            case .bonnet:return 13
            case .dash:return 7.5
            }
        }
        var dwell:Float {
            switch self {
            case .roof:return 21
            case .leftMirror,.rightMirror:return 3.10
            case .bonnet:return 2.29
            case .dash:return 1.61
            }
        }
        var gate:V3 {
            switch self {
            case .roof:return V3(0,3.98,-2.89)
            case .leftMirror:return V3(-2.55,3.78,1.68)
            case .rightMirror:return V3(2.55,3.78,1.68)
            case .bonnet:return V3(-1.60,3.89,3.43)
            case .dash:return V3(-2.65,3.77,0.88)
            }
        }
        var transit:Float {
            switch self {
            case .roof:return 1.08
            case .leftMirror,.rightMirror:return 1.12
            case .bonnet:return 1.22
            case .dash:return 1.85
            }
        }
        /// Flight coordinates, with a shared origin at the trunk. At contact the
        /// Blender standing feet replace the flying model's tucked toes.
        func path(_ u:Float,_ size:Float)->V3 {
            let goal=feet+up*(bodyRise*size)
            let k=sat(u)
            let t=k+k*k*(1-k)*0.83
            if self == .dash {
                // Dive beside the cab, fold the wings, cross the open pane
                // squarely, then sink onto the far end of the dashboard.
                let outside=V3(-1.42,1.825,0.861)
                let inside=V3(-0.739,1.814,1.034)
                let across=V3(1.24,0,0.17)
                if t<0.41 {
                    return Self.cubic(gate,V3(-2.64,2.79,0.861),outside-across*(0.41/3),outside,t/0.41)
                }
                if t<0.72 {
                    return Self.cubic(outside,outside+across*(0.31/3),inside-V3(0,0,0.112),inside,(t-0.41)/0.31)
                }
                return Self.cubic(inside,inside+V3(0.075,0.018,0.138),goal+V3(0.028,0.061,-0.239),goal,(t-0.72)/0.28)
            }
            let a,b:V3
            switch self {
            case .roof:
                a=V3(0.02,3.75,-1.98);b=goal+up*0.63
            case .leftMirror,.rightMirror:
                let side:Float=self == .leftMirror ? -1:1
                a=V3(2.30*side,2.78,1.61);b=goal+V3(0.365*side,0.52,0.016)
            case .bonnet:
                a=V3(-1.01,2.82,3.31);b=goal+V3(-0.08,0.42,0.46)
            case .dash:return goal // handled above
            }
            return Self.cubic(gate,a,b,goal,t)
        }
        private static func cubic(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ t:Float)->V3 {
            let s=1-t
            return a*(s*s*s)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t*t*t)
        }
    }

    struct Call:Codable,Equatable {
        enum Kind:UInt8,Codable {case chatter, gathering, scold, cabin}
        let kind:Kind,serial:UInt32
        let point:V3,velocity:V3
        let gain:Float
    }

    /// When local is true, the point and angles belong to the van shell.
    /// Standing samples are based at the soles, others at the trunk.
    struct Sample {
        let id:UInt32,spot:Spot?
        var p:V3,yaw:Float,pitch:Float,bank:Float
        var local:Bool,standing:Bool
        let size:Float,clock:Float
        var tuck:Float=0,energy:Float=0,look:Float=0,nod:Float=0,crouch:Float=0
        var contact:Float=0
        var departing=false
        var approachPoint:V3? // inertial root at the boundary of a local approach
    }

    static let capacity=8

    private enum Flight:UInt8,Codable {case wheel, align, descend, rest, climb, flee}
    private struct Bird:Codable {
        let id:UInt32
        var flight:Flight
        var p:V3,velocity=V3.zero
        var yaw:Float,pitch:Float=0,bank:Float=0
        var spot:Spot = .roof
        var age:Float=0
        var ingress=V3.zero,entryYaw:Float=0,departAt:Float=1
        var leaving=false
        var size:Float {0.764+0.016*Float(id%5)}
        var offset:Float {Float(id%79)*2.399963}
        var fixed:Bool {flight == .descend || flight == .rest || flight == .climb}
        var occupied:Bool {fixed || flight == .align}
        var contact:Float {
            switch flight {
            case .rest:return 1
            case .climb:return 1-sat(age/spot.transit)
            case .descend:return sat(age/spot.transit)
            default:return 0
            }
        }
    }
    private struct State:Codable {
        var version=1
        var birds=[Bird(id:0,flight:.rest,p:.zero,yaw:0)]
        var clock:Float=0
        var previous:V3?
        var mode:Mode = .road
        var pending=0
        var entranceID:UInt32=0
        var calm:Float=0,stopAge:Float=0,rearmAge:Float=0
        var stopArmed=false,joltArmed=true
        var spawnWait:Float=0,quiet:Float=0.85,shock:Float=0,perchWait:Float=0
        var lastCall:Float=0
        var touched:UInt8=0
        var heardCabin=false
        var call:Call?
    }
    private var s=State()

    init() {}

    var count:Int {s.birds.count}
    var exposure:Float {
        let together=s.birds.reduce(into:0) {if !$1.leaving {$0+=1}}
        return s.mode == .road ? sat(Float(together-1)/6):0
    }
    var call:Call? {s.call}
    /// Keep the pane open until the departure clears it. The input opens the
    /// admission window; this output reserves the physical opening.
    var usesWindow:Bool {s.birds.contains{$0.spot == .dash && $0.occupied}}

    var cabThreat:Float {
        guard let gull=s.birds.first(where:{$0.spot == .dash && $0.fixed}) else {return 0}
        return ease(0.07,0.54,gull.contact)
    }

    private static func finite(_ p:V3,_ bound:Float=200_000)->Bool {
        abs(p.x)<=bound && abs(p.y)<=bound && abs(p.z)<=bound
    }
    var valid:Bool {
        guard s.version==1,s.birds.count<=Self.capacity,
              (0...Self.capacity).contains(s.pending), s.touched<32,
              s.birds.count+s.pending<=Self.capacity,
              s.previous.map({Self.finite($0)}) ?? true,
              s.clock>=0 && s.clock<=86_400,s.lastCall>=0 && s.lastCall<=s.clock,
              s.calm>=0 && s.calm<=15,s.stopAge>=0 && s.stopAge<=1,
              s.rearmAge>=0 && s.rearmAge<=1,
              [s.spawnWait,s.quiet,s.shock,s.perchWait].allSatisfy({(0...15).contains($0)}),
              Set(s.birds.map(\.id)).count==s.birds.count,
              Set(s.birds.filter(\.occupied).map(\.spot)).count==s.birds.filter(\.occupied).count,
              s.mode != .leave || (s.birds.isEmpty && s.pending==0) else {return false}
        if let call=s.call {
            guard Self.finite(call.point),Self.finite(call.velocity,120),
                  (0...1).contains(call.gain) else {return false}
        }
        return s.birds.allSatisfy {
            Self.finite($0.p) && Self.finite($0.velocity,120) && Self.finite($0.ingress,3) &&
            abs($0.yaw)<=8 && abs($0.entryYaw)<=pi &&
            abs($0.bank)<=1 && abs($0.pitch)<=1 && (0...60).contains($0.age) &&
            (0...1).contains($0.departAt)
        }
    }
    init(from decoder:Decoder)throws {
        s=try State(from:decoder)
        guard valid else {
            throw DecodingError.dataCorrupted(.init(codingPath:decoder.codingPath,debugDescription:"Invalid Lot 47 flock"))
        }
    }
    func encode(to encoder:Encoder)throws {try s.encode(to:encoder)}

    private mutating func offer(_ count:Int) {
        s.pending+=min(max(0,count),Self.capacity-s.birds.count-s.pending)
    }

    private mutating func add(_ van:Input) {
        s.entranceID &+= 1
        let n=s.entranceID
        let phase=Float(n%79)*2.399963+s.clock*0.65
        let side=dir(phase)
        // Recruits first appear up above the van's normal chase/bonnet
        // view, then descend to the lower wheeling flight.
        let approach=side*(15+Float(n%3))-dir(van.yaw)*6
        let point=van.position+v3(approach,11.9+Float(n%4))
        let heading=yawOf(-side)
        let drift=van.velocity+v3(-side*5)
        s.birds.append(Bird(id:n,flight:.wheel,p:point,velocity:drift,yaw:heading))
        s.pending-=1
        s.spawnWait=0.69
    }

    private mutating func alert(_ kind:Call.Kind,_ bird:Bird)->Call? {
        // Let the near scold and the cab gag interrupt distant chatter,
        // with the same hard bound on call density.
        let priority = kind == .scold || kind == .cabin
        guard s.quiet<=0 || (priority && s.clock-s.lastCall>=0.90) else {return nil}
        let gain:Float,wait:Float
        switch kind {
        case .chatter:
            gain=0.19+0.26*exposure
            wait=mix(5.65,2.10,exposure)+0.76*(0.5+0.5*sin(s.clock*0.56))
        case .gathering:
            gain=0.39+0.29*exposure;wait=1.33
        case .scold:
            gain=0.57+0.27*exposure;wait=1.19
        case .cabin:
            gain=0.71;wait=1.48
        }
        s.quiet=wait;s.lastCall=s.clock
        let heard=Call(kind:kind,serial:(s.call?.serial ?? 0) &+ 1,
                       point:bird.p,velocity:bird.velocity,gain:gain)
        s.call=heard
        return heard
    }

    @discardableResult
    mutating func step(_ seconds:Float,_ van:Input)->Call? {
        guard seconds.isFinite,seconds>0,Self.finite(van.position),
              abs(van.yaw)<200,abs(van.speed)<=96,abs(van.slide)<=60,van.jolt.isFinite,
              abs(van.pitch)<1.20,abs(van.roll)<1.20 else {return nil}
        let dt=min(seconds,0.10)
        let speed=abs(van.speed)
        let wasRoad=s.mode == .road
        s.mode=van.mode
        if van.mode == .leave {
            s.birds.removeAll(keepingCapacity:true);s.pending=0
            s.previous=van.position
            return nil
        }

        // Only teleport free flight with the van when it changes world
        // location discontinuously, e.g. a ferry or a gameplay transition.
        if let previous=s.previous,distance_squared(previous,van.position)>sq(85) {
            for i in s.birds.indices {s.birds[i].p+=van.position-previous}
        }
        s.previous=van.position
        s.clock=min(86_400,s.clock+dt)
        s.spawnWait=max(0,s.spawnWait-dt);s.quiet=max(0,s.quiet-dt)
        s.shock=max(0,s.shock-dt);s.perchWait=max(0,s.perchWait-dt)

        var alarm=false,newcomer:Bird?
        if van.mode == .road {
            let jolted=van.jolt>0.64 && s.joltArmed
            if van.jolt<0.36 {s.joltArmed=true}
            if jolted {s.joltArmed=false}
            if speed>4.1 {
                s.rearmAge=min(1,s.rearmAge+dt)
                if s.rearmAge>0.66 {s.stopArmed=true}
            } else {s.rearmAge=0}
            s.stopAge=speed<0.94 ? min(1,s.stopAge+dt):0
            if s.stopAge>0.69 && s.stopArmed {
                s.stopArmed=false
                offer(1)
            }
            offer(van.fish)
            if jolted && s.shock<=0 {offer(1)}
            // Low-speed brake use at a junction is ordinary. A hard brake
            // or horn startles birds. Holding either cannot repeat the sound.
            let scatter=van.horn || (van.brake && speed>6.2) || jolted
            if scatter {
                alarm=s.shock<=0
                s.shock=max(s.shock,van.horn ? 2.65:1.75)
            }
            if speed>8.6 && abs(van.slide)<3.1 && van.jolt<0.26 && van.fish<=0 && !scatter {
                s.calm=min(15,s.calm+dt)
            } else {
                s.calm=max(0,s.calm-dt*2.65)
            }
            if s.calm>5.15 {
                s.calm=1.75
                if s.pending>0 {s.pending-=1}
                else if s.birds.filter({!$0.leaving}).count>1,
                        let index=s.birds.lastIndex(where:{!$0.leaving && !$0.fixed}) ??
                             s.birds.lastIndex(where:{!$0.leaving}) {
                    s.birds[index].leaving=true
                }
            }
            if s.pending>0,s.spawnWait<=0 {
                add(van);newcomer=s.birds.last
            }
        } else {
            s.pending=0;s.stopArmed=false;s.stopAge=0;s.rearmAge=0;s.calm=0
            if wasRoad {s.shock=3.6}
            for i in s.birds.indices {s.birds[i].leaving=true}
        }

        assign(van)
        var reacting:Bird?,interior:Bird?
        for i in s.birds.indices {
            var b=s.birds[i]
            let before=b.flight
            if move(&b,van,dt) {reacting=b}
            if b.flight == .rest && before != .rest {
                s.touched |= 1 << b.spot.rawValue
                if b.spot == .dash {interior=b}
            }
            s.birds[i]=b
        }
        s.birds.removeAll { $0.flight == .flee && $0.age>2.75 }
        guard van.mode == .road else {return nil}
        if !s.heardCabin,
           let inside=interior ?? s.birds.first(where:{$0.spot == .dash && $0.flight == .rest}),
           let voice=alert(.cabin,inside) {
            s.heardCabin=true
            return voice
        }
        if alarm,let b=reacting ?? s.birds.first,let voice=alert(.scold,b) {return voice}
        if let gathering=newcomer ?? (s.pending>0 ? s.birds.last:nil),
           let voice=alert(.gathering,gathering) {return voice}
        if let b=s.birds.first(where:{$0.flight == .rest && !$0.leaving}) ?? s.birds.first(where:{!$0.leaving}) {
            return alert(.chatter,b)
        }
        return nil
    }

    private mutating func assign(_ van:Input) {
        guard van.mode == .road,s.shock<=0,s.perchWait<=0,abs(van.slide)<3.1,!van.brake else {return}
        let count=s.birds.reduce(into:0) {if !$1.leaving {$0+=1}}
        let reserved=s.birds.reduce(into:UInt8(0)) {if $1.occupied {$0 |= 1 << $1.spot.rawValue}}
        let mirrorPair:UInt8=(1 << Spot.leftMirror.rawValue)|(1 << Spot.rightMirror.rawValue)
        let eligible=Spot.allCases.filter { spot in
            guard abs(van.speed)<spot.admission,reserved & (1 << spot.rawValue)==0 else {return false}
            switch spot {
            case .roof:return count>0
            case .leftMirror:return count>=2
            case .rightMirror:return count>=3
            case .bonnet:return count>=4 && s.touched & mirrorPair == mirrorPair
            case .dash:
                return count>=6 && van.windowOpen && s.touched & (1 << Spot.bonnet.rawValue) != 0 &&
                    s.touched & (1 << Spot.dash.rawValue) == 0
            }
        }
        // New gags take precedence. One bird at a time in a final descent.
        if s.birds.contains(where: {$0.flight == .align || $0.flight == .descend}) {return}
        let novel=eligible.first {$0 != .roof && s.touched & (1 << $0.rawValue)==0}
        let turn=Int(floor(s.clock/3.6))
        guard let spot=novel ?? (eligible.isEmpty ? nil:eligible[turn%eligible.count]) else {return}
        let gate=van.world(spot.gate)
        var best:Float=Float.greatestFiniteMagnitude
        var index:Int?
        for i in s.birds.indices where s.birds[i].flight == .wheel && s.birds[i].age>0.67 && !s.birds[i].leaving {
            let cost=distance_squared(gate,s.birds[i].p)
            if cost<best {best=cost;index=i}
        }
        if let index {
            s.birds[index].flight = .align;s.birds[index].age=0
            s.birds[index].spot=spot
            s.perchWait=1.49
        }
    }

    /// Retain ownership until clear of the approach. Two birds can't share a
    /// mirror or cross the cabin opening together.
    private func move(_ b:inout Bird,_ van:Input,_ dt:Float)->Bool {
        b.age=min(60,b.age+dt)
        let cancel=b.leaving || s.shock>0 || abs(van.speed)>b.spot.admission+3.7 ||
            (b.spot == .dash && !van.windowOpen && b.flight == .align)
        if b.flight == .align && (cancel || b.age>4.65) {
            b.flight = .wheel;b.age=0
        }
        if b.flight == .rest && (cancel || b.age>b.spot.dwell) {
            b.flight = .climb;b.age=0;b.ingress = .zero;b.entryYaw=angle(b.spot.yaw);b.departAt=1
        }
        if b.flight == .descend && cancel && (b.spot != .dash || b.contact<0.40) {
            let t=b.contact
            b.entryYaw=angle(localFacing(b,t));b.departAt=t
            b.flight = .climb;b.age=max(0,b.spot.transit-b.age)
        }
        if b.flight == .climb && b.age>=b.spot.transit {
            let out=unit(xz(b.spot.gate-b.spot.feet))
            b.yaw=angle(van.yaw+localFacing(b,0))
            b.p=van.world(localFlight(b))
            b.flight = .wheel;b.age=0
            b.velocity=van.velocity+v3(right(dir(van.yaw))*out.x+dir(van.yaw)*out.y,1.45)*2.8
        } else if b.flight == .descend && b.age>=b.spot.transit {
            b.flight = .rest;b.age=0
        }
        if b.leaving && b.flight == .wheel {
            b.flight = .flee;b.age=0
        }

        if b.fixed {
            let p=van.world(localFlight(b))
            let velocity=(p-b.p)/dt
            b.p=p
            b.velocity=Self.finite(velocity,120) ? velocity:van.velocity
            return b.flight == .climb && b.age<dt*2
        }

        var target:V3
        switch b.flight {
        case .align:
            target=van.world(b.spot.gate)
        case .flee:
            let delta=xz(b.p-van.position),out=unit(delta)
            target=b.p+v3(out*14+unit(xz(b.velocity))*5,3.6)
        default:
            let phase=s.clock*(b.id.isMultiple(of:2) ? 0.88:-0.73)+b.offset
            let radial=5.65+Float(b.id%5)*1.13
            let sink=ease(0.37,0.96,sin(phase*0.67+b.offset))
            let y=4.50+Float(b.id%4)*0.72+0.38*cos(phase*1.4)-sink*0.61
            let wake=v3(dir(van.yaw)*clamp(van.speed*0.17,-5.0,5.0))
            let kick=s.shock*1.93
            target=van.position+v3(dir(phase)*(radial+kick),y+kick*0.61)-wake
        }
        let approach=b.flight == .align
        let lead=b.flight == .flee ? van.velocity*0.24:van.velocity
        var correction=(target-b.p)*(approach ? 4.15:2.28)
        if b.flight == .wheel {
            // Close neighbours trade a shoulder rather than fly through
            // each other. Only free flyers yield; the hardpoints stay fixed.
            for other in s.birds where other.id != b.id && !other.leaving {
                let delta=b.p-other.p
                let gap=length_squared(delta)
                if gap<1.51 && gap>0.0004 {
                    correction+=delta*((1.51-gap)*2.3/max(0.25,gap))
                }
            }
        }
        let maxCorrection:Float=approach ? 15.5:17.5
        let drift=correction*min(1,maxCorrection/max(0.01,length(correction)))
        let demand=lead+drift
        let accel=demand-b.velocity
        let limit:Float=approach ? 53:30
        b.velocity+=accel*min(1,dt*(approach ? 8.2:3.6),limit*dt/max(0.01,length(accel)))
        b.p+=b.velocity*dt

        let local=van.local(b.p)
        let about=abs(local.x)<2.03 && abs(local.z)<3.73
        // Free-flight roots cannot dip into the roof on tight turns or when
        // the carrier rises during a steep approach.
        if about && local.y<3.45 {
            b.p=van.world(V3(local.x,3.45,local.z))
            b.velocity.y=max(b.velocity.y,0)
        }
        let slip=b.velocity-lead*0.72
        if length_squared(xz(slip))>0.09 {
            let turn=angle(yawOf(xz(slip))-b.yaw)
            b.yaw=angle(b.yaw+clamp(turn,-dt*3.9,dt*3.9))
            b.bank=mix(b.bank,clamp(-turn*0.69,-0.64,0.64),min(dt*4.7,1))
        }
        let pitch=clamp(atan2(slip.y,max(2.8,length(xz(slip)))),-0.44,0.42)
        b.pitch=mix(b.pitch,pitch,min(dt*4.0,1))
        if approach && distance_squared(b.p,target)<sq(0.34) &&
            length_squared(b.velocity-van.velocity)<sq(4.8) {
            b.flight = .descend;b.age=0
            b.ingress=van.local(b.p)-b.spot.gate
            b.entryYaw=angle(b.yaw-van.yaw)
        }
        return false
    }

    private func localFlight(_ bird:Bird)->V3 {
        let spot=bird.spot,u=bird.contact
        if bird.flight == .rest {return spot.feet+up*spot.bodyRise*bird.size}
        return spot.path(u,bird.size)+bird.ingress*(1-ease(0,0.31,u))
    }
    private func localFacing(_ b:Bird,_ t:Float)->Float {
        if b.flight == .rest {return b.spot.yaw}
        let spot=b.spot
        let direction=spot.path(sat(t+0.016),b.size)-spot.path(max(0,t-0.016),b.size)
        let nose=yawOf(xz(direction))
        if b.flight == .climb {
            // Back off a close perch before swinging the tail around.
            // The dash route must face the opening while crossing it.
            let start:Float=spot == .dash ? 0.215:0.21
            let end:Float=spot == .dash ? 0.46:0.47
            return b.entryYaw+angle(nose+pi-b.entryYaw)*ease(start,end,b.departAt-t)
        }
        let entering=b.entryYaw+angle(nose-b.entryYaw)*ease(0,0.28,t)
        let flare=spot == .dash ? ease(0.57,0.77,t):ease(0.70,0.98,t)
        return entering+angle(spot.yaw-entering)*flare
    }

    func samples()->[Sample] {
        guard s.previous != nil else {return []}
        return s.birds.map { b in
            let spot=b.occupied ? b.spot:nil
            let t=b.contact
            let standing=b.flight == .rest || (b.fixed && t>=0.968)
            let phase=s.clock+b.offset
            var pitch=b.pitch,bank=b.bank
            if b.fixed {
                let coming:Float=b.flight == .descend ? -1:1
                pitch=b.spot.pitch*ease(0.75,0.99,t)+coming*0.23*sin(t*pi)
                bank=b.spot.bank*ease(0.8,1,t)
            }
            var q=b.fixed ? localFlight(b):b.p
            if standing {q.y-=b.spot.bodyRise*b.size}
            var bird=Sample(id:b.id,spot:spot,p:q,yaw:b.fixed ? localFacing(b,t):b.yaw,
                            pitch:pitch,bank:bank,local:b.fixed,standing:standing,
                            size:b.size,clock:phase,contact:t)
            bird.departing=b.leaving
            if b.fixed && t<0.34 {bird.approachPoint=b.p}
            if standing {
                let hello=ease(0.63,0.96,sin(phase*3.3))
                let settle=b.flight == .rest ? ease(0,0.25,b.age):0
                bird.look=(0.45*tanh(3.7*sin(phase*1.91))+0.16*sin(phase*3.8))*settle
                bird.nod=(-0.28*hello+0.04*cos(phase*7.7))*settle
                bird.crouch=(b.spot == .dash ? 0.215:0)+0.086*hello*settle
            } else {
                bird.tuck=b.fixed ? ease(0.54,0.95,t):0
                if spot == .dash && b.fixed {
                    bird.tuck=max(bird.tuck,ease(0.25,0.43,t))
                }
                let flutter=ease(-0.22,0.70,sin(phase*2.67))
                bird.energy=b.fixed || b.flight == .flee ? 1:mix(0.24,1,flutter)
                bird.look=0.17*sin(phase*1.9)
                bird.nod=b.fixed ? -0.16*sin(t*pi):0.072*sin(phase*3.2)
            }
            return bird
        }
    }
}
