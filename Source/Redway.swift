import Foundation
import simd

// The H6–H7 superblock east of V6. Metres, north is +Z.
// The cycle network is separate from the motor road graph. It must
// never turn into a shortcut for traffic, deliveries or police cars.
enum Redway {
    static let job=14
    static let start="mk/freehub",short="mk/whistle",long="mk/starlight",finish="mk/courtyard"
    static let shop=V2(5440.66,8568.72)
    static let rack=V2(5441.73,8568.12)
    static let throat=V2(5438.93,8583.04)
    static let fork=V2(5466.5,8589.15)
    static let westBox=V2(5530,8536.92),eastBox=V2(5622.9,8463)
    static let west=V2(5530,8533.25),east=V2(5626.6,8463)
    static let screen=V2(5474,8461.5),lantern=V2(5474,8474)
    static let console=lantern+V2(0.92,0.22)
    static let stand=V2(5467,8476.6)
    static let centre=V2(5537,8516)
    static let hall:Float=15.125
    static let half:Float=1.845

    struct Landing {
        let p,size:V2
        let level:Float
        var shape:OBB {OBB(p,size)}
    }
    static let landings=[
        Landing(p:V2(5475.5,8470.8),size:V2(13.46,23.46),level:hall),
        Landing(p:V2(5530,8536.78),size:V2(9,3.45),level:15.128),
        Landing(p:V2(5622.78,8463),size:V2(3.92,9),level:15.151)
    ]
    static func near(_ p:V2,_ extra:Float=0)->Bool {
        abs(p.y-8516)<86+extra && abs(p.x-centre.x)<107+extra
    }
    static func ground(_ p:V2,_ terrain:Float)->Float {
        guard near(p) else {return terrain}
        for site in landings where abs(p-site.p).max()<24 {
            let d=site.shape.distanceTo(p)
            if d<8 {return mix(site.level-0.057,terrain,ease(1,8,d))}
        }
        return terrain
    }
    // The V6 footway stops just before the circle. Match the high end of
    // the slab, then descend over 3.52 m. The taper keeps the lip off V6.
    static func width(_ p:V2)->Float {
        if p.x<5444 && p.y>8581 {return mix(1.06,half,ease(8583,8588.36,p.y))}
        return half
    }
    static func surface(_ p:V2,_ ground:Float)->Float {
        let bare=ground+0.031
        if p.x<5444 && p.y>8581 && p.y<8587.84 {
            return mix(15.181,bare,sat((p.y-8584.32)/3.52))
        }
        return bare
    }
    enum Branch:Int,CaseIterable {
        case entry,cut,avenue,low,returning
        var controls:[V2] {
            switch self {
            case .entry:
                return [throat,V2(5439.24,8587.34),V2(5445.62,8589.8),fork]
            case .cut:
                return [fork,V2(5473.7,8589.15),V2(5477.5,8575.8),V2(5473.4,8551.1),
                        V2(5478,8534.2),V2(5492,8533.18),V2(5509,8530.45),west]
            case .avenue:
                return [fork,V2(5505,8589.3),V2(5531.2,8587.3),V2(5556,8587.54),
                        V2(5585,8586.31),V2(5610.7,8585.67),V2(5624.2,8584.2),
                        V2(5626.6,8551.6),V2(5634.26,8532),V2(5634.2,8496.8),
                        V2(5626.45,8481.3),east]
            case .low:
                return [west,V2(5558.37,8532),V2(5559.4,8503),V2(5500.16,8503.02),
                        V2(5478.48,8501.18),V2(5467,8493.9),stand]
            case .returning:
                return [east,V2(5626.8,8440.93),V2(5574,8441.09),V2(5518,8441.14),
                        V2(5482,8440),V2(5467.1,8443.02),V2(5467,8461.5),stand]
            }
        }
        var nodes:[V2] {Redway.paths[rawValue]}
        var length:Float {zip(nodes,nodes.dropFirst()).reduce(Float.zero){$0+distance($1.0,$1.1)}}
    }
    // Quadratic fillets, sampled once and shared by steering guidance,
    // paving, the road atlas, collision tests and the two delivery runs.
    static let paths=Branch.allCases.map{round($0.controls)}
    static func round(_ raw:[V2])->[V2] {
        var points=[raw[0]]
        for i in 1..<(raw.count-1) {
            let a=raw[i-1],b=raw[i],c=raw[i+1]
            let span=min(11.73,min(distance(a,b),distance(b,c))*0.456)
            let p=b+unit(a-b)*span,q=b+unit(c-b)*span
            let n=max(4,Int(ceil(span*0.63)))
            for step in 0...n {
                let t=Float(step)/Float(n)
                let f=lerp(lerp(p,b,t),lerp(b,q,t),t)
                if distance_squared(points.last!,f)>0.0004 {points.append(f)}
            }
        }
        points.append(raw.last!)
        return points
    }
    static func route(_ far:Bool,_ returning:Bool)->[V2] {
        if returning {return far ? Branch.returning.nodes:Branch.low.nodes}
        let lead=[rack,V2(5439.13,8577.65)]+Branch.entry.nodes
        let road=far ? Branch.avenue:Branch.cut
        return lead+road.nodes.dropFirst()
    }
    struct Link {
        let a,b,tangent:V2
        let span:Float
        init(_ p:V2,_ q:V2) {a=p;b=q;tangent=unit(q-p);span=distance(p,q)}
        func distance2(_ p:V2)->Float {distance_squared(p,a+tangent*clamp(dot(p-a,tangent),0,span))}
    }
    static let links:[Tile:[Link]] = {
        var grid=[Tile:[Link]]()
        for lane in paths {
            for (a,b) in zip(lane,lane.dropFirst()) {
                let segment=Link(a,b)
                let lo=Tile(simd_min(a,b)-5,16),hi=Tile(simd_max(a,b)+5,16)
                for z in lo.z...hi.z {for x in lo.x...hi.x {grid[Tile(x,z),default:[]].append(segment)}}
            }
        }
        return grid
    }()
    static func onPath(_ p:V2,_ margin:Float=0)->Bool {
        guard near(p),let close=links[Tile(p,16)] else {return false}
        if p.x<5444 && p.y>8581 && p.y<throat.y-0.07 {return false}
        let w=width(p)+margin
        return close.contains(where:{$0.distance2(p)<w*w})
    }

    enum Item:String {
        case picturehouse,lantern,rushbox,reelpost,clubseat,sheffieldrack
        case bench,bin,limetree,streetlamp,planter
        var size:V3 {
            switch self {
            case .picturehouse:return V3(7.87,5.59,2.29)
            case .lantern:return V3(1.03,1.93,1.16)
            case .rushbox:return V3(1.84,2.25,1)
            case .reelpost:return V3(0.26,2.52,0.22)
            case .clubseat:return V3(0.55,0.94,0.65)
            case .sheffieldrack:return V3(0.93,0.82,0.16)
            case .bench:return V3(1.93,0.92,0.67)
            case .bin:return V3(0.56,1.06,0.56)
            case .limetree:return V3(0.67,7,0.67)
            case .streetlamp:return V3(0.192,4,0.192)
            case .planter:return V3(2.7,1.23,1.14)
            }
        }
    }
    struct Prop {
        let item:Item
        let p:V2
        var yaw:Float=0
        var text:String=""
        var tint:Int=0
        var box:OBB {OBB(p,V2(item.size.x,item.size.z),yaw)}
    }
    static let props:[Prop]={
        var set=[Prop]()
        func add(_ item:Item,_ p:V2,_ yaw:Float=0,_ text:String="",_ tint:Int=0) {
            set.append(Prop(item:item,p:p,yaw:yaw,text:text,tint:tint))
        }
        add(.picturehouse,screen)
        add(.lantern,lantern)
        add(.rushbox,westBox,pi,"W H I S T L E",0x167469)
        add(.rushbox,eastBox,pi/2,"S T A R L I G H T",0xc05137)
        for i in 0..<4 {
            let z:Float=8466.4+Float(i)*1.385
            for side:Float in [-1,1] {for j in 0..<4 {
                let x=5474+side*(0.98+Float(j)*0.785)+Float(i%2)*0.059
                let tone=[0xd35036,0x279390,0xeac066,0x21475f][(i*3+j+Int(side)+1)%4]
                add(.clubseat,V2(x,z),pi+side*0.064,"",tone)
            }}
        }
        for i in 0..<3 {add(.sheffieldrack,V2(5471.32,8477.85+Float(i)*1.22),0)}
        for x:Float in [5469.55,5480.76] {
            for z:Float in [8464.6,8473.75,8481.4] {add(.streetlamp,V2(x,z))}
        }
        add(.bin,V2(5469.7,8480.6))
        add(.bench,V2(5478.55,8478.6),pi)
        add(.bench,V2(5478.83,8473.84),-pi/2)
        add(.planter,V2(5477.5,8481.56))
        add(.planter,V2(5473.24,8481.56))
        for x:Float in [5472.22,5476.4] {add(.planter,V2(x,8459.72))}
        add(.reelpost,V2(5447.3,8592.41),-pi/2,"R E D W A Y")
        add(.reelpost,V2(5470.1,8591.84),-pi/2,"S T A R L I G H T")
        add(.reelpost,V2(5468.71,8585.2),pi,"W H I S T L E")
        add(.reelpost,V2(5487.74,8536.34),-pi/2,"W H I S T L E")
        add(.reelpost,V2(5551.23,8528.65),-pi/2,"C I N E M A")
        add(.reelpost,V2(5504.7,8500.1),pi/2,"C I N E M A")
        add(.reelpost,V2(5619.3,8588.31),-pi/2,"S T A R L I G H T")
        add(.reelpost,V2(5631.41,8518.5),0,"S T A R L I G H T")
        add(.reelpost,V2(5629.83,8451.28),0,"C I N E M A")
        add(.reelpost,V2(5498.4,8437.5),pi/2,"C I N E M A")
        add(.reelpost,V2(5463.96,8453.6),pi,"C I N E M A")
        add(.reelpost,V2(5463.95,8484.12),0,"C I N E M A")
        return set
    }()
    static let audience:[Prop]={
        let chairs=props.filter{$0.item == .clubseat}
        return [2,8,9,13,22,23,1,5,6,16,20,21,25,28,15,27,30,10].map{chairs[$0]}
    }()
    static func install(_ c:Catalog) {
        c.mark(start,.job,"The long cut",shop,-pi/2,job)
        c.mark(short,.vault,"Whistle archive",westBox-V2(0,1.44),pi,job)
        c.mark(long,.vault,"Starlight archive",eastBox+V2(1.44,0),pi/2,job)
        c.mark(finish,.drop,"Courtyard cinema",console,0,job)
        for site in landings {
            let a=site.p-site.size*0.5,b=site.p+site.size*0.5
            let slab=Forecourt(a:v3(a,site.level),b:V3(a.x,site.level,b.y),c:v3(b,site.level),
                               d:V3(b.x,site.level,a.y),f:V2(0,1),width:site.size.x,left:site.size.y,rightDepth:site.size.y,
                               stone:0xab9c87,capLeft:true,capRight:true,capEnd:true)
            c.install(slab,Tile(site.p))
            c.reserve(site.shape)
        }
        func place(_ item:Prop) {
            // Include the lower legs on seats the film society uses.
            let occupied=item.item == .clubseat && audience.contains{$0.p==item.p}
            let box=occupied ? OBB(item.p+dir(item.yaw)*0.156,V2(0.55,0.962),item.yaw):item.box
            c.addWall(box,item.item.size.y,c.contactY(item.p),7)
            c.reserve(box)
            c.redwayProps[Tile(item.p),default:[]].append(item)
        }
        props.forEach(place)

        // A second row of lights lines the paths outside the cinema.
        // Leave the grass open at junctions, beside benches and behind
        // the archives. These are real colliders, including the trees.
        var dice=RNG(13708)
        func open(_ p:V2,_ radius:Float)->Bool {
            if c.world.edgeDistance(p)<6 || onPath(p,radius) || c.busy(p,radius+0.66) {return false}
            return (c.walls[Tile(p,32)] ?? []).allSatisfy{$0.shape.distanceTo(p)>radius}
        }
        for road in Branch.allCases {
            let nodes=road.nodes
            var gap:Float=13,sign:Float=1
            for (a,b) in zip(nodes,nodes.dropFirst()) {
                let d=distance(a,b),f=unit(b-a)
                while gap<=d {
                    let p=a+f*gap
                    for side in [sign,-sign] {
                        let edge=p+right(f)*(side*2.89)
                        if open(edge,0.92) {
                            place(Prop(item:.streetlamp,p:edge,yaw:yawOf(f)))
                            sign = -side
                            break
                        }
                    }
                    gap+=24.9
                }
                gap-=d
            }
        }
        for j in 0..<17 {for i in 0..<20 {
            let p=V2(5448+Float(i)*9.89,8445+Float(j)*8.81)+V2(dice.range(-0.97,0.97),dice.range(-0.98,0.98))
            let style=dice.f(),yaw=dice.range(0,tau),variation=dice.int(918)
            guard style<0.64,near(p),open(p,2.6) else {continue}
            place(Prop(item:.limetree,p:p,yaw:yaw,tint:variation))
        }}
    }
}
