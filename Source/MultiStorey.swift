import Foundation
import simd

/// Geometry of the H6/V8 car park. All API positions are world x/z, and
/// elevations are world y. Only the authored layout below uses local offsets.
enum MultiStorey {
    static let centre=V2(5803,8557)
    static let datum:Float=15.06
    static let rise:Float=3.35
    static let vehicleLimit:Float=2.55
    static let portalWidth:Float=9
    static func at(_ x:Float,_ z:Float)->V2 {centre+V2(x,z)}
    static func level(_ n:Int)->Float {datum+Float(n)*rise}

    enum Portal: String,Codable,CaseIterable {case east,north}
    enum RampSide: String,Codable,CaseIterable {case east,west}
    struct Flight: Codable,Hashable {
        let side:RampSide
        let lower:Int
    }
    enum Support: Codable,Hashable {
        case outside,apron(Portal),deck(Int),ramp(Flight),stair(Int)
        var label:String {
            switch self {
            case .outside:return "road"
            case .apron(let portal):return "\(portal.rawValue) apron"
            case .deck(let n):return "deck \(n)"
            case .ramp(let f):return "\(f.side.rawValue) ramp \(f.lower)–\(f.lower+1)"
            case .stair(let n):return "west stair \(n)–\(n+1)"
            }
        }
    }
    struct Pose: Codable,Equatable {
        var p:V2
        var support:Support
    }
    struct Rect {
        let lo,hi:V2
        var centre:V2 {(lo+hi)*0.5}
        var size:V2 {hi-lo}
        var box:OBB {OBB(centre,size)}
        func contains(_ p:V2,_ tolerance:Float=0.001)->Bool {
            p.x>=lo.x-tolerance && p.y>=lo.y-tolerance && p.x<=hi.x+tolerance && p.y<=hi.y+tolerance
        }
        fileprivate func subtract(_ cut:Rect)->[Rect] {
            let low=simd_max(lo,cut.lo),high=simd_min(hi,cut.hi)
            if low.x>=high.x || low.y>=high.y {return [self]}
            return [
                Rect(lo:lo,hi:V2(low.x,hi.y)),
                Rect(lo:V2(high.x,lo.y),hi:hi),
                Rect(lo:V2(low.x,lo.y),hi:V2(high.x,low.y)),
                Rect(lo:V2(low.x,high.y),hi:V2(high.x,hi.y))
            ].filter{$0.size.x>0.001 && $0.size.y>0.001}
        }
    }
    struct Slab {
        let rect:Rect
        let support:Support
        /// Height at rect.lo and rise per metre east/north.
        let y:Float
        let gradient:V2
        let thickness:Float
        func top(_ p:V2)->Float {y+dot(p-rect.lo,gradient)}
    }
    enum SolidKind:String {case exterior,column,rampRail,stairRail,parapet,booth,machine,limitBar}
    struct Solid {
        let shape:OBB
        let base,height:Float
        let kind:SolidKind
        let level:Int?
        var top:Float {base+height}
    }
    struct Marking {
        enum Kind:String {case edge,centre,bay,walking,stop,arrow}
        let a,b:V2
        let width:Float
        let support:Support
        let kind:Kind
    }
    struct Socket {
        enum Kind:String {case parked,stair,pay,booth,portal}
        let name:String
        let pose:Pose
        let yaw:Float
        let kind:Kind
    }
    struct Body {
        let width,length,height,yaw:Float
        let walking:Bool
        static func vehicle(width:Float,length:Float,height:Float,yaw:Float)->Body {
            Body(width:width,length:length,height:height,yaw:yaw,walking:false)
        }
        static func person(radius:Float=0.37,height:Float=1.78)->Body {
            Body(width:2*radius,length:2*radius,height:height,yaw:0,walking:true)
        }
        func box(_ p:V2)->OBB {OBB(p,V2(width,length),yaw)}
    }
    struct Occupant {
        let pose:Pose
        let body:Body
        var exteriorY:Float=datum
    }
    enum Block:Equatable {case invalid,unsupported,heightLimit,solid,ceiling,occupied}
    struct Motion {
        let pose:Pose
        let block:Block?
        let fraction:Float
        var reached:Bool {block==nil}
    }
    struct Waypoint {
        let p:V2
        let yaw:Float
        let speed:Float
    }
    struct Path {
        let name:String
        let points:[Waypoint]
    }

    fileprivate static func rect(_ x0:Float,_ z0:Float,_ x1:Float,_ z1:Float)->Rect {
        Rect(lo:at(x0,z0),hi:at(x1,z1))
    }
    static let footprint=rect(-32.5,-33,32.5,33)
    static func opening(_ portal:Portal)->V2 {
        portal == .east ? at(32.5,0):at(0,33)
    }
    static func roadLip(_ portal:Portal)->V2 {
        portal == .east ? at(51.8,0):at(0,57.8)
    }
    static func apron(_ portal:Portal)->Rect {
        portal == .east ? rect(32.5,-4.5,51.8,4.5):rect(-4.5,33,4.5,57.8)
    }
    static func rampOpening(_ side:RampSide)->Rect {
        side == .east ? rect(17.8,-24,28.4,0):rect(-28.4,0,-17.8,24)
    }
    static let stairOpening=rect(-31.9,-19,-28.9,-8)
    private static let stairCount=18
    private static let epsilon:Float=0.002

    private static func station(_ p:V2,_ side:RampSide)->Float {
        side == .east ? p.y-centre.y+24:centre.y+24-p.y
    }
    private static func rampRise(_ d:Float)->Float {
        let n=clamp(d,0,24)
        let transition:Float=2.75
        let slope=rise/(24-transition)
        if n<transition {return slope*n*n/(2*transition)}
        if n>24-transition {return rise-slope*sq(24-n)/(2*transition)}
        return slope*(n-transition/2)
    }

    static let slabs:[Slab]={
        var all=[Slab]()
        func flat(_ area:Rect,_ support:Support,_ height:Float,_ thickness:Float=0.22) {
            all.append(Slab(rect:area,support:support,y:height,gradient:.zero,thickness:thickness))
        }
        for port in Portal.allCases {
            let g:V2=port == .east ? V2((15.104-datum)/19.3,0):V2(0,(15.1022-datum)/24.8)
            all.append(Slab(rect:apron(port),support:.apron(port),y:datum,gradient:g,thickness:0.18))
        }
        for n in 0...2 {
            var deck=[footprint]
            if n>0 {
                for hole in [rampOpening(.east),rampOpening(.west),stairOpening] {
                    deck=deck.flatMap{$0.subtract(hole)}
                }
            }
            for area in deck {flat(area,.deck(n),level(n))}
        }
        for n in 0..<2 {
            for side in RampSide.allCases {
                let flight=Flight(side:side,lower:n)
                let a:[Float]=[0,0.75,1.5,2.75,21.25,22.5,23.25,24]
                for (lower,upper) in zip(a,a.dropFirst()) {
                    let y0=level(n)+rampRise(lower),y1=level(n)+rampRise(upper)
                    let g=(y1-y0)/(upper-lower)
                    let bounds=side == .east ? rect(17.8,lower-24,28.4,upper-24):
                        rect(-28.4,24-upper,-17.8,24-lower)
                    all.append(Slab(rect:bounds,support:.ramp(flight),y:side == .east ? y0:y1,
                                    gradient:V2(0,side == .east ? g:-g),thickness:0.22))
                }
            }
            for i in 0..<stairCount {
                let z0:Float = -19+Float(i)*11/Float(stairCount)
                let z1:Float = -19+Float(i+1)*11/Float(stairCount)
                let y=level(n)+Float(i+1)*rise/Float(stairCount)
                flat(rect(-31.9,z0,-28.9,z1),.stair(n),y,0.22)
            }
        }
        return all
    }()

    private static let surfaces=Dictionary(grouping:slabs,by:\.support)
    static func height(at pose:Pose)->Float? {
        guard let surfaces=surfaces[pose.support] else {return nil}
        return surfaces.first{$0.rect.contains(pose.p)}?.top(pose.p)
    }

    /// The saved support stays authoritative. This helper is only for initial
    /// placement or migration when a trusted world elevation is already known.
    static func locate(_ p:V2,near y:Float,walking:Bool=false)->Pose? {
        var best: (Float,Support)?
        for slab in slabs where slab.rect.contains(p) {
            if case .stair=slab.support,!walking {continue}
            let d=abs(slab.top(p)-y)
            if d<(best?.0 ?? .infinity) {best=(d,slab.support)}
        }
        return best.map{Pose(p:p,support:$0.1)}
    }

    static let solids:[Solid]={
        var all=[Solid]()
        func add(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ y:Float,_ h:Float,
                 _ kind:SolidKind,_ n:Int?=nil) {
            all.append(Solid(shape:OBB(at(x,z),V2(w,d)),base:y,height:h,kind:kind,level:n))
        }
        for n in 0...2 {
            let y=level(n),h:Float=n == 2 ? 1.22:2.88
            let kind:SolidKind=n == 2 ? .parapet:.exterior
            add(-32.5,0,0.32,66,y,h,kind,n)
            add(0,-33,65,0.32,y,h,kind,n)
            if n==0 {
                for side:Float in [-1,1] {
                    add(32.5,side*18.75,0.32,28.5,y,h,kind,n)
                    add(side*18.5,33,28,0.32,y,h,kind,n)
                }
            } else {
                add(32.5,0,0.32,66,y,h,kind,n)
                add(0,33,65,0.32,y,h,kind,n)
            }
            if n<2 {
                for x:Float in [-16.2,16.2] {for z:Float in [-13.8,13.8] {
                    add(x,z,0.58,0.58,y,3.13,.column,n)
                }}
            }
        }
        for portal in Portal.allCases {
            let a=opening(portal)-centre
            add(a.x,a.y,portal == .east ? 0.27:9.0,portal == .east ? 9.0:0.27,
                datum+2.68,0.21,.limitBar,0)
        }
        for slab in slabs {
            switch slab.support {
            case .ramp(let run):
                // Short solid rail blocks follow the same elevation profile.
                // Separate the ground route with world height, not floor ID.
                let n=max(1,Int(ceil(slab.rect.size.y/0.75)))
                for i in 0..<n {
                    let a=mix(slab.rect.lo.y,slab.rect.hi.y,Float(i)/Float(n))
                    let b=mix(slab.rect.lo.y,slab.rect.hi.y,Float(i+1)/Float(n))
                    for x in [slab.rect.lo.x,slab.rect.hi.x] {
                        let p=V2(x,(a+b)*0.5)
                        add(p.x-centre.x,p.y-centre.y,0.18,b-a+0.018,slab.top(p)-0.045,
                            0.91,.rampRail,run.lower)
                    }
                }
            case .stair(let lower):
                for x in [slab.rect.lo.x,slab.rect.hi.x] {
                    add(x-centre.x,slab.rect.centre.y-centre.y,0.13,slab.rect.size.y+0.017,
                        slab.y-0.10,1.02,.stairRail,lower)
                }
            default:break
            }
        }
        for n in 1...2 {
            // Walkers and vehicles on a deck can only reach a ramp mouth
            // through its short end, even where the other slope is below.
            for side in RampSide.allCases {
                let r=rampOpening(side)
                for x in [r.lo.x,r.hi.x] {
                    add(x-centre.x,r.centre.y-centre.y,0.20,r.size.y,level(n),1.03,.rampRail,n)
                }
                let low=side == .east ? -24.0:24.0
                if n==2 {
                    // The roof has a high landing but no ramp continuing up.
                    add(r.centre.x-centre.x,Float(low),r.size.x,0.19,level(n),1.05,.rampRail,n)
                }
            }
            for x in [stairOpening.lo.x,stairOpening.hi.x] {
                add(x-centre.x,stairOpening.centre.y-centre.y,0.15,stairOpening.size.y,
                    level(n),1.05,.stairRail,n)
            }
            if n==2 {add(-30.4,-19,3,0.16,level(n),1.03,.stairRail,n)}
        }
        add(11.6,28.2,3.7,3.6,datum,2.64,.booth,0)
        add(-13.6,24.4,0.62,0.43,datum,1.31,.machine,0)
        return all
    }()

    static let sockets:[Socket]={
        var all=[
            Socket(name:"V8 portal",pose:Pose(p:opening(.east),support:.deck(0)),yaw:pi/2,kind:.portal),
            Socket(name:"H6 portal",pose:Pose(p:opening(.north),support:.deck(0)),yaw:0,kind:.portal),
            Socket(name:"Pay machine",pose:Pose(p:at(-13.6,24.4),support:.deck(0)),yaw:pi/2,kind:.pay),
            Socket(name:"Guard booth",pose:Pose(p:at(11.6,28.2),support:.deck(0)),yaw:0,kind:.booth)
        ]
        for n in 0...2 {
            all.append(Socket(name:"West stair L\(n)",pose:Pose(p:at(-30.4,-20.3),support:.deck(n)),yaw:0,kind:.stair))
            for side:Float in [-1,1] {
                let count=n==2 ? 1:3
                for i in 0..<count {
                    let z=n==2 ? 15.2:4.8+Float(i)*3.7
                    let p=at(side*12.8,side*z)
                    all.append(Socket(name:"L\(n) \(side>0 ? "E":"W")\(i+1)",
                                      pose:Pose(p:p,support:.deck(n)),yaw:side*pi/2,kind:.parked))
                }
            }
        }
        return all
    }()
    static let baySize=V2(3.52,6.2)
    static let markings:[Marking]={
        var all=[Marking]()
        func mark(_ a:V2,_ b:V2,_ support:Support,_ kind:Marking.Kind,_ w:Float=0.13) {
            all.append(Marking(a:a,b:b,width:w,support:support,kind:kind))
        }
        for port in Portal.allCases {
            let a=opening(port),b=roadLip(port)
            mark(a,b,.apron(port),.centre)
            let direction=unit(b-a),cross=right(direction)*3.9
            for k:Float in [-1,1] {mark(a+cross*k,b+cross*k,.apron(port),.edge)}
        }
        for n in 0...2 {
            let deck=Support.deck(n)
            for x:Float in [-8.05,8.05] {
                mark(at(x,-23.5),at(x,23.5),deck,.centre)
            }
            for z:Float in [-29.5,29.5] {
                mark(at(-17.5,z),at(17.5,z),deck,.centre)
            }
            mark(at(-30.4,-21.6),at(-2.35,-21.6),deck,.walking,1.55)
            mark(at(-2.35,-21.6),at(-2.35,23.6),deck,.walking,1.55)
            for s in sockets where s.kind == .parked && s.pose.support==deck {
                let f=dir(s.yaw),r=right(f)
                let a=s.pose.p-f*(baySize.y*0.5),b=s.pose.p+f*(baySize.y*0.5)
                for k:Float in [-1,1] {
                    mark(a+r*(k*baySize.x*0.5),b+r*(k*baySize.x*0.5),deck,.bay,0.11)
                }
                mark(b-r*(baySize.x*0.5),b+r*(baySize.x*0.5),deck,.bay,0.11)
            }
        }
        for slab in slabs {
            switch slab.support {
            case .ramp:
                for k:Float in [-3.9,0,3.9] {
                    let x=slab.rect.centre.x+k
                    mark(V2(x,slab.rect.lo.y),V2(x,slab.rect.hi.y),slab.support,k==0 ? .centre:.edge)
                }
            case .stair:
                let z=slab.rect.hi.y-0.065
                mark(V2(slab.rect.lo.x+0.16,z),V2(slab.rect.hi.x-0.16,z),slab.support,.walking)
            default:break
            }
        }
        return all
    }()

    private static func crossing(_ old:V2,_ new:V2,axis:Float,side:Float,range:ClosedRange<Float>)->Bool {
        let y0=(old.y-axis)*side,y1=(new.y-axis)*side
        // Trace the geometric seam. Waiting until the new point is more
        // than epsilon inside can leave it in neither support's tolerance.
        guard y0<=epsilon,y1>0,y1-y0>0.00001 else {return false}
        let x=mix(old.x,new.x,sat(-y0/(y1-y0)))
        return x>=range.lowerBound-epsilon && x<=range.upperBound+epsilon
    }

    private static func next(_ old:Pose,_ p:V2,walking:Bool)->Support? {
        let q=old.p-centre,n=p-centre
        let inside=footprint.contains(p,0)
        func valid(_ support:Support)->Support? {
            height(at:Pose(p:p,support:support))==nil ? nil:support
        }
        switch old.support {
        case .outside:
            if inside {return nil}
            return Portal.allCases.first{apron($0).contains(p,0)}.map(Support.apron) ?? .outside
        case .apron(let side):
            if inside {return valid(.deck(0))}
            return valid(.apron(side)) ?? .outside
        case .deck(let floor):
            guard (0...2).contains(floor) else {return nil}
            if !inside {
                return floor==0 ? Portal.allCases.first{apron($0).contains(p,0)}.map(Support.apron):nil
            }
            for side in RampSide.allCases {
                let b=rampOpening(side)
                let x=(b.lo.x-centre.x)...(b.hi.x-centre.x)
                let up:Float=side == .east ? 1:-1
                if floor<2 && crossing(q,n,axis:-24*up,side:up,range:x),
                   let flight=valid(.ramp(Flight(side:side,lower:floor))) {return flight}
                if floor>0 && crossing(q,n,axis:0,side:-up,range:x),
                   let flight=valid(.ramp(Flight(side:side,lower:floor-1))) {return flight}
            }
            if walking {
                if floor<2 && crossing(q,n,axis:-19,side:1,range:-31.9 ... -28.9),
                   let stair=valid(.stair(floor)) {return stair}
                if floor>0 && crossing(q,n,axis:-8,side:-1,range:-31.9 ... -28.9),
                   let stair=valid(.stair(floor-1)) {return stair}
            }
            return valid(old.support)
        case .ramp(let flight):
            guard (0..<2).contains(flight.lower) else {return nil}
            if let s=valid(old.support) {return s}
            let d=station(p,flight.side)
            let r=rampOpening(flight.side)
            guard p.x>=r.lo.x-epsilon && p.x<=r.hi.x+epsilon else {return nil}
            if d<0 {return valid(.deck(flight.lower))}
            if d>24 {return valid(.deck(flight.lower+1))}
            return nil
        case .stair(let floor):
            guard walking,(0..<2).contains(floor) else {return nil}
            if let s=valid(old.support) {return s}
            guard (-31.902 ... -28.898).contains(n.x) else {return nil}
            if n.y < -19 {return valid(.deck(floor))}
            if n.y > -8 {return valid(.deck(floor+1))}
            return nil
        }
    }

    /// Resolve a nearby wheel or foot probe against the same connected
    /// support graph. A probe across a hole returns no height.
    static func contactHeight(at p:V2,from pose:Pose,walking:Bool=false)->Float? {
        guard let support=next(pose,p,walking:walking) else {return nil}
        return height(at:Pose(p:p,support:support))
    }

    static func overlaps(_ a:Occupant,_ b:Occupant)->Bool {
        guard let ay=height(at:a.pose) ?? (a.pose.support == .outside ? a.exteriorY:nil),
              let by=height(at:b.pose) ?? (b.pose.support == .outside ? b.exteriorY:nil),
              ay+a.body.height>by+0.008,by+b.body.height>ay+0.008 else {return false}
        if a.body.walking && b.body.walking {
            return distance_squared(a.pose.p,b.pose.p)<sq((a.body.width+b.body.width)*0.5)
        }
        if b.body.walking {return touches(a.body.box(a.pose.p),b.pose.p,b.body)}
        return touches(b.body.box(b.pose.p),a.pose.p,a.body)
    }

    private static func touches(_ shape:OBB,_ p:V2,_ body:Body)->Bool {
        if body.walking {return shape.distanceTo(p)<body.width*0.5-0.001}
        return shape.penetration(body.box(p))>0.001
    }

    /// Point probe for a host solver. A probe uses its own floor datum;
    /// do not reuse the height of another entity on the same x/z.
    static func obstruction(at p:V2,base:Float,height:Float,radius:Float)->V2 {
        var shift=V2.zero
        for solid in solids where base<solid.top-0.008 && base+height>solid.base+0.008 {
            shift+=solid.shape.push(p+shift,radius:radius)
        }
        return shift
    }

    static func hasHeadroom(at pose:Pose,_ body:Body,exteriorY:Float=datum)->Bool {
        let here=height(at:pose) ?? exteriorY
        return ceiling(at:pose,base:here,body:body)==nil
    }

    private static func atLanding(_ pose:Pose,_ other:Support,_ reach:Float)->Bool {
        func ramp(_ flight:Flight,_ floor:Int)->Bool {
            let s=station(pose.p,flight.side)
            return floor==flight.lower && abs(s)<reach ||
                   floor==flight.lower+1 && abs(s-24)<reach
        }
        func stair(_ lower:Int,_ floor:Int)->Bool {
            let z=pose.p.y-centre.y
            return floor==lower && abs(z+19)<reach ||
                   floor==lower+1 && abs(z+8)<reach
        }
        switch (pose.support,other) {
        case (.outside,.apron),(.apron,.deck(0)),(.deck(0),.apron):return true
        case (.ramp(let f),.deck(let n)),(.deck(let n),.ramp(let f)):return ramp(f,n)
        case (.stair(let low),.deck(let n)),(.deck(let n),.stair(let low)):return stair(low,n)
        default:return false
        }
    }

    private static func ceiling(at pose:Pose,base:Float,body:Body)->Block? {
        let bodyRadius=body.walking ? body.width*0.5:hypot(body.width,body.length)*0.5
        for slab in slabs where slab.support != pose.support {
            if !slab.rect.contains(pose.p,bodyRadius) {continue}
            // Limit the plane's extrema to the overlap envelope, so a
            // long ramp cannot obstruct a car under its high end.
            let hull=body.box(pose.p)
            let extensionXY=abs(hull.r)*hull.half.x+abs(right(hull.r))*hull.half.y
            let low=simd_max(slab.rect.lo,pose.p-extensionXY)
            let high=simd_min(slab.rect.hi,pose.p+extensionXY)
            if low.x>=high.x || low.y>=high.y {continue}
            let y0=slab.top(low),y1=slab.top(high)
            let lo=min(y0,y1),hi=max(y0,y1)
            if hi<=base+0.025 || lo-slab.thickness>=base+body.height-0.006 {continue}
            // A chassis may straddle two welded landing surfaces. Only
            // those adjacent faces may rise into its yaw-only footprint.
            if hi<=base+(body.walking ? 0.20:0.37) && atLanding(pose,slab.support,bodyRadius+epsilon) {continue}
            if touches(slab.rect.box,pose.p,body) {return .ceiling}
        }
        return nil
    }

    static func collision(at pose:Pose,body:Body,exteriorY:Float=datum)->Block? {
        if pose.support != .outside && !body.walking && body.height>vehicleLimit+0.0001 {return .heightLimit}
        guard let y=height(at:pose) ?? (pose.support == .outside ? exteriorY:nil) else {return .unsupported}
        for wall in solids where y<wall.top-0.008 && y+body.height>wall.base+0.008 {
            if touches(wall.shape,pose.p,body) {return .solid}
        }
        return ceiling(at:pose,base:y,body:body)
    }

    /// Constrain a translational sweep to connected surfaces. Split long
    /// moves at one decimetre, so thin rails and narrow mouths cannot be
    /// skipped. Host wraps its normal steering, damage and velocity response
    /// around the accepted pose. Yaw is interpolated along the short arc.
    static func step(_ old:Pose,toward p:V2,body:Body,fromYaw:Float?=nil,exteriorY:Float=datum,
                     occupied:[Occupant]=[])->Motion {
        guard [old.p.x,old.p.y,p.x,p.y,body.width,body.length,body.height,body.yaw,exteriorY].allSatisfy({$0.isFinite}),
              body.width>0,body.width<=4,body.length>0,body.length<=15,body.height>0,body.height<=5 else {
            return Motion(pose:old,block:.invalid,fraction:0)
        }
        if old.support != .outside && height(at:old)==nil {return Motion(pose:old,block:.unsupported,fraction:0)}
        let length=distance(old.p,p)
        let startYaw=fromYaw ?? body.yaw
        guard length<=200,startYaw.isFinite else {return Motion(pose:old,block:.invalid,fraction:0)}
        let turn=angle(body.yaw-startYaw)
        let steps=max(1,Int(ceil(max(length,abs(turn)*hypot(body.width,body.length)*0.5)/0.09)))
        var accepted=old
        for i in 1...steps {
            let t=Float(i)/Float(steps),q=lerp(old.p,p,t)
            guard let support=next(accepted,q,walking:body.walking) else {
                return Motion(pose:accepted,block:.unsupported,fraction:Float(i-1)/Float(steps))
            }
            let candidate=Pose(p:q,support:support)
            let sample=Body(width:body.width,length:body.length,height:body.height,
                            yaw:startYaw+turn*t,walking:body.walking)
            if let block=collision(at:candidate,body:sample,exteriorY:exteriorY) {
                return Motion(pose:accepted,block:block,fraction:Float(i-1)/Float(steps))
            }
            if !occupied.isEmpty {
                let current=Occupant(pose:candidate,body:sample,exteriorY:exteriorY)
                if occupied.contains(where:{overlaps(current,$0)}) {
                    return Motion(pose:accepted,block:.occupied,fraction:Float(i-1)/Float(steps))
                }
            }
            accepted=candidate
        }
        return Motion(pose:accepted,block:nil,fraction:1)
    }

    /// Exact segment clipping against the rendered wall prisms and planar
    /// slab pieces. A positive radius conservatively expands those volumes.
    static func obstructsCamera(from a:V3,to b:V3,radius:Float=0)->Bool {
        guard radius>=0,radius.isFinite,[a.x,a.y,a.z,b.x,b.y,b.z].allSatisfy({$0.isFinite}) else {return true}
        func interval(_ point:Float,_ delta:Float,_ lo:Float,_ hi:Float,_ range:inout V2)->Bool {
            if abs(delta)<0.000001 {return point>=lo && point<=hi}
            let p=(lo-point)/delta,q=(hi-point)/delta
            range.x=max(range.x,min(p,q));range.y=min(range.y,max(p,q))
            return range.x<=range.y
        }
        let p=xz(a),q=xz(b)
        func hits(_ box:OBB,_ low:Float,_ high:Float,_ y0:Float,_ y1:Float)->Bool {
            let u=box.local(p),v=box.local(q)-u
            var t=V2(0,1)
            return interval(u.x,v.x,-box.half.x-radius,box.half.x+radius,&t) &&
                   interval(u.y,v.y,-box.half.y-radius,box.half.y+radius,&t) &&
                   interval(y0,y1-y0,low-radius,high+radius,&t)
        }
        for solid in solids where hits(solid.shape,solid.base,solid.top,a.y,b.y) {return true}
        for slab in slabs {
            if hits(slab.rect.box,-slab.thickness,0,a.y-slab.top(p),b.y-slab.top(q)) {return true}
        }
        return false
    }

    private struct Trace {
        var p:V2
        var yaw:Float
        var points:[Waypoint]
        init(_ p:V2,_ yaw:Float) {
            self.p=p;self.yaw=yaw
            points=[Waypoint(p:centre+p,yaw:angle(yaw),speed:6)]
        }
        mutating func straight(_ length:Float,_ speed:Float=12) {
            let a=p,f=dir(yaw),n=max(1,Int(ceil(length/0.36)))
            for i in 1...n {
                p=a+f*(length*Float(i)/Float(n))
                points.append(Waypoint(p:centre+p,yaw:angle(yaw),speed:speed))
            }
        }
        mutating func turn(_ change:Float,_ radius:Float,_ speed:Float=7.5) {
            let a=p,h=yaw,f=dir(h),s:Float=change<0 ? -1:1
            let u=right(f)*s,n=max(1,Int(ceil(abs(change)*radius/0.32)))
            for i in 1...n {
                let t=abs(change)*Float(i)/Float(n)
                p=a+radius*(f*sin(t)+u*(1-cos(t)))
                yaw=h+s*t
                points.append(Waypoint(p:centre+p,yaw:angle(yaw),speed:speed))
            }
        }
    }

    static let paths:[Path]={
        // E underpass → east lower flight → west upper flight.
        var east=Trace(V2(58.8,0),-pi/2)
        east.straight(43.25);east.turn(-pi/2,7.5)
        east.straight(16,10);east.turn(-pi,7.5)
        east.straight(46.5,10);east.turn(-pi/2,6.5)
        east.straight(33.6);east.turn(-pi/2,6)
        east.straight(24.5,10)

        // N portal → west lower flight → east upper flight.
        var north=Trace(V2(0,64.8),pi)
        north.straight(32.8);north.turn(pi/2,6,6.5)
        north.straight(11.05,9);north.turn(-pi/2,6,6.5)
        north.straight(43,10);north.turn(-pi/2,6.5)
        north.straight(33.6);north.turn(-pi/2,6)
        north.straight(24.5,10)

        // Switch flights on the roof. The opposite traversal is its 180°
        // rotation, followed by the other entrance's path facing forward.
        var roof=Trace(V2(-23.05,-1),pi)
        roof.straight(3,7);roof.turn(-pi/2,7)
        roof.turn(-pi/2,7);roof.straight(16,10)
        roof.turn(pi/2,7);roof.straight(18.1,10)
        roof.turn(pi/2,7);roof.straight(11,9)
        let oppositeRoof=roof.points.map{Waypoint(p:2*centre-$0.p,yaw:angle($0.yaw+pi),speed:$0.speed)}
        func reversed(_ points:[Waypoint])->[Waypoint] {
            points.reversed().map{Waypoint(p:$0.p,yaw:angle($0.yaw+pi),speed:$0.speed)}
        }
        return [
            Path(name:"V8 to roof",points:east.points),
            Path(name:"H6 to roof",points:north.points),
            Path(name:"V8 in, roof, H6 out",points:east.points+roof.points.dropFirst()+reversed(north.points).dropFirst()),
            Path(name:"H6 in, roof, V8 out",points:north.points+oppositeRoof.dropFirst()+reversed(east.points).dropFirst())
        ]
    }()
}
