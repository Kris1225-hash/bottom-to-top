import Foundation
import simd

// Shape is chosen from the town and footprint, once for all three levels.
// The palette seed is independent of streaming order and camera position.
enum Frontage:String,CaseIterable {
    case granite,harbour,inn,brick,grit,harl,croft,linen,island,grid,forge
    case closehouse,closebar,closeshop
    var tenement:Bool {self == .closehouse || self == .closebar || self == .closeshop}

    var metres:V3 {
        switch self {
        case .granite:return V3(12,5.8,10)
        case .harbour:return V3(16,6,12)
        case .inn:return V3(17,5.9,13)
        case .brick:return V3(14,6,10)
        case .grit:return V3(14,6.1,11)
        case .harl:return V3(14,6.2,10)
        case .closehouse,.closebar,.closeshop:return V3(15.6,12.70,11.6)
        case .croft:return V3(11,3.55,9)
        case .linen:return V3(14,6,10)
        case .island:return V3(11,3.8,9)
        case .grid:return V3(18,10,14)
        case .forge:return V3(20,9,14)
        }
    }
}
extension Lot {
    var frontage:Frontage? {
        if let house=northernFacade?.home {return house}
        let z=p.y
        let commercial=kind == .office || kind == .city
        switch kind {
        case .mill,.works,.warehouse:return .forge
        case .pub:return .inn
        case .cottage,.croft,.city,.office:break
        default:return nil
        }
        if commercial && Canting.here(p,91) && z>22200 {
            if sign.isEmpty || sign.hasPrefix("NO ") {return .closehouse}
            if sign.hasPrefix("THE ") && sign != "THE CO-OP" || seed%13==3 {return .closebar}
            return .closeshop
        }
        if Scilly.owns(p) {return commercial && (!sign.isEmpty || seed%4==0) ? .harbour:.granite}
        if p.x < -11000 {return .island}
        if p.x < -3500 {return size.y>12 ? .grid:.linen}
        if z<4410 {
            if commercial && (!sign.isEmpty || seed%4==0) {return .harbour}
            return .granite
        }
        if z>=7850 && z<9430 && commercial {return .grid}
        if z<12800 {return .brick}
        if z<20250 {
            if commercial && z<14620 && (size.y>11 || seed%6==0) {return .forge}
            return .grit
        }
        if z>25400 && (size.y<5.25 || kind == .croft) {return .croft}
        return .harl
    }
}

// Broad sites repeat an architectural module instead of stretching one set
// of doors and windows across the entire street. Landmark offices step in
// above the podium. Every level uses the same plan and fascia position.
struct StreetPlan {
    let kind:Frontage
    let bays,tiers:Int
    let spacing,height,depth:Float
    init(_ lot:Lot,_ kind:Frontage) {
        self.kind=kind
        let d=lot.size,base=kind.metres
        bays=clamp(Int((d.x/base.x).rounded()),1,6)
        tiers=kind == .grid ? clamp(Int((d.y/base.y).rounded()),1,3):1
        spacing=d.x/Float(bays)
        depth=d.z
        let y=d.y/Float(tiers)
        let minScale:Float=kind == .forge ? 0.72:kind == .grid ? 0.76:0.90
        let maxScale:Float=kind == .forge ? 1.32:kind == .grid ? 1.25:1.13
        height=base.y*max(lot.canopyScale,clamp(y/base.y,minScale,maxScale))
    }
    func shape(_ bay:Int,_ level:Int)->(V3,V3) {
        let f=Float(level)
        let span=spacing*(1-0.074*f)-(bays>1 ? (kind == .grid || kind.tenement ? 0.04:0.39):0)
        let sx=(Float(bay)+0.5-Float(bays)*0.5)*spacing*(1-0.074*f)
        let position=V3(sx,height*f,-depth*0.013*f)
        let scale=V3(span,height,depth*(1-0.14*f))/kind.metres
        return (position,scale)
    }
}

// Position and clear width are taken from the rear door leaves in towns.btm.
// The renderer tests each value at both playable LODs. These measurements
// also let the CPU-only traffic tests build exactly the same back lanes.
struct ServiceDoor {
    let x,width:Float
    init(_ x:Float,_ width:Float) {self.x=x;self.width=width}
}
extension Frontage {
    var backDoors:[ServiceDoor] {
        switch self {
        case .granite:return [.init(-4.7,0.9),.init(4.7,0.9)]
        case .harbour:return [.init(-1.15,1),.init(2.05,0.95)]
        case .inn:return [.init(0.8,1.2)]
        case .brick:return [-Float(14)/3+1.30,1.30,Float(14)/3+1.30].map{ServiceDoor($0,0.90)}
        case .grit:return [.init(-5.7,0.95),.init(5.7,0.95)]
        case .closehouse,.closeshop:return [.init(0,1.20)]
        case .closebar:return [.init(-6.70,1.20)]
        case .harl:return [-Float(14)/3+1.25,1.25,Float(14)/3+1.25].map{ServiceDoor($0,0.90)}
        case .croft:return [.init(0,0.95)]
        case .linen:return [.init(-5.6,1),.init(5.6,1)]
        case .island:return [.init(-0.4,0.95)]
        case .grid,.forge:return []
        }
    }
}

// Keep the original parcel, walls, job anchors and parking. A works on
// the Pennine side of Sheffield can have a different roof at this address
// without changing the global scatter seed or any other neighbourhood.
enum WorksHouse:String,CaseIterable {
    case cutlers,rolling,grinders,forge
    var trades:[String] {
        switch self {
        case .cutlers:return ["SILVER CUT","SHEAR & CO","FILE WORKS","BLADE ROW","TARN TOOLS","STAG CUTLERY"]
        case .rolling:return ["ROLLING MILL","RED IRON","RIVER STEEL","SHEET SHOP","MILL No 7","BEND & FORM"]
        case .grinders:return ["GRINDERS","WHEEL YARD","EDGE & SON","WET STONES","BURNISH","BUFF HOUSE"]
        case .forge:return ["CRUCIBLE","MELT HALL","THE PRESS","FORGE","HAMMERS","STEEL CAST"]
        }
    }
}
extension Lot {
    var localWorks:WorksHouse? {
        guard SteelValley.nearby(p),frontage == .forge,sign != "FORGE 06" else {return nil}
        switch seed%7 {
        case 0:return .cutlers
        case 1:return .rolling
        case 2:return .forge
        case 3:return .grinders
        case 4:return .cutlers
        case 5:return .rolling
        default:return .grinders
        }
    }
    var worksTitle:String? {
        guard let works=localWorks else {return nil}
        let titles=works.trades
        return titles[(seed/7+seed%3)%titles.count]
    }
}

// The existing road book ends at the front of the close. These narrow
// residential ways sit on the rising ground beyond it and carry no traffic.
struct CornishArcadePlot {
    let front:V2
    let centre:V2
    let yaw:Float
    var pavement:V2 {centre+front*5.5}
    var host:V2 {centre+front*4.1+right(front)*2.45}
    var parcel:OBB {OBB(centre+front*1.25,V2(8,8.7),yaw)}

    init(_ close:HeritageWalk) {
        let along=unit(close.kerb-close.record)
        front=right(along)
        centre=close.kerb-along*12-front*(2.85*0.5+5.5)
        yaw=yawOf(front)
    }
}

private struct CornishLane {
    let points:[V2]
    let width:Float
    let rows:[[Float]] // Which side of each straight run has front doors.

    func edges() -> [(left:V2,right:V2)] {
        let sides=zip(points,points.dropFirst()).map { right(unit($1-$0)) }
        return points.indices.map { i in
            let before=sides[max(0,i-1)],after=sides[min(i,sides.count-1)]
            let offset=(before+after)*(width*0.5/(1+dot(before,after)))
            return (points[i]-offset,points[i]+offset)
        }
    }
}

extension Catalog {
    func installCornishBanks() {
        guard let close=walks.first(where: \.close) else {return}
        let plot=CornishArcadePlot(close)
        let entrance=close.record+right(dir(close.building.yaw))*7.4
        let fork=V2(299,1520),upperGreen=V2(212,1581)
        reserve(plot.parcel)
        let lanes=[
            CornishLane(points:[entrance,fork,V2(273,1528),V2(252,1544),V2(229,1556),upperGreen],
                        width:3.7,rows:[[],[-1,1],[-1,1],[-1],[-1,1]]),
            CornishLane(points:[upperGreen,V2(237,1593),V2(266,1592),V2(287,1579),V2(299,1559),V2(294,1539),fork],
                        width:3.15,rows:[[-1,1],[-1,1],[-1,1],[1],[-1],[1]]),
            CornishLane(points:[lerp(close.record,close.kerb,0.46),V2(354,1522),V2(367,1525),
                                V2(367,1542),V2(365,1555),V2(348,1568)],
                        width:2.8,rows:[[],[],[1],[1],[1]])
        ]
        var spans=[(lane:Int,index:Int)]()
        for (i,lane) in lanes.enumerated() {
            let edges=lane.edges()
            for j in 0..<(edges.count-1) {
                let a=lane.points[j],b=lane.points[j+1],f=unit(b-a)
                let reach=max(abs(dot(edges[j].left-a,f)),abs(dot(edges[j].right-a,f)),
                              abs(dot(edges[j+1].left-b,f)),abs(dot(edges[j+1].right-b,f)))
                let body=OBB((a+b)*0.5,V2(lane.width,distance(a,b)+reach*2),yawOf(f))
                reserve(OBB(body.p,2*body.half+V2(1.2,1.2),yawOf(f)))
                spans.append((i,j))
            }
        }

        func clear(_ b:OBB,_ gap:Float)->Bool {
            let radius=length(b.half)+gap
            // edgeDistance is the bounded distance from the road edge. A
            // circle enclosing the rectangle also keeps the pavement clear.
            guard world.edgeDistance(b.p)>radius+2.62,
                  !conflictsWithReservation(b,gap) else {return false}
            let lo=Tile(b.p-radius,32),hi=Tile(b.p+radius,32)
            for z in lo.z...hi.z {for x in lo.x...hi.x {
                if walls[Tile(x,z)]?.contains(where:{$0.shape.penetration(b) >= -gap}) == true {return false}
            }}
            return true
        }

        var dice=RNG(734061)
        var seed=520_000
        var gardens=[(p:V2,yaw:Float,height:Float,seed:Int)]()
        for span in spans {
            let lane=lanes[span.lane],j=span.index
            let a=lane.points[j],b=lane.points[j+1],f=unit(b-a),length=distance(a,b)
            let count=Int(length/12.1)
            guard count>0 else {continue}
            for side in lane.rows[j] {
                let facing = -right(f)*side
                let yaw=yawOf(facing)
                for slot in 0..<count {
                    seed+=1
                    let pitch=length/Float(count)
                    let onLane=lerp(a,b,(Float(slot)+0.5)/Float(count))
                    let dims=V3(min(pitch-2.0,dice.range(9.4,11.3)),dice.range(5.23,5.78),dice.range(6.6,8.2))
                    let pos=onLane-facing*(lane.width*0.5+dims.z*0.5+dice.range(1.65,2.35))
                    // Include the existing granite roof and doorstep overhang.
                    let shape=OBB(pos,V2(dims.x+0.34,dims.z+0.84),yaw)
                    guard clear(shape,0.42) else {continue}
                    let front=pos+facing*(dims.z*0.5)
                    let level=ground(front,world.edgeDistance(front))+0.018
                    let rise=abs(ground(onLane,world.edgeDistance(onLane))-level)
                    guard rise<0.6 else {continue}
                    lot(.cottage,pos,yaw,dims,solid:false,ground:level,seed:seed,keepsSkyline:true)
                    addWall(OBB(pos,V2(dims.x,dims.z),yaw),dims.y*(9.59/5.8),level)
                    if seed%3==0 {
                        let treePos=pos-facing*(dims.z*0.5+5.55)+f*dice.range(-2.8,2.8)
                        var tree=RNG(seed)
                        gardens.append((treePos,tree.range(0,tau),tree.range(5.7,7.7),seed+120))
                    }
                }
            }
        }

        for tree in gardens where clear(OBB(tree.p,V2(3.9,3.9)),0.22) {
            lot(.oak,tree.p,tree.yaw,V3(4.1,tree.height,4.1),seed:tree.seed,keepsSkyline:true)
        }

        struct Panel {
            let a,b,c,d:V2
            let f:V2
            let width:Float
        }
        var panels=[Panel]()
        for lane in lanes {
            let edges=lane.edges()
            for j in 0..<(edges.count-1) {
                let f=unit(lane.points[j+1]-lane.points[j]),e=edges[j],o=edges[j+1]
                let count=max(1,Int(ceil(distance(lane.points[j],lane.points[j+1])/3.0)))
                for k in 0..<count {
                    let u=Float(k)/Float(count),v=Float(k+1)/Float(count)
                    panels.append(Panel(a:lerp(e.left,o.left,u),b:lerp(e.left,o.left,v),
                                        c:lerp(e.right,o.right,v),d:lerp(e.right,o.right,u),
                                        f:f,width:lane.width))
                }
            }
        }
        let apronStart=plot.centre+plot.front*3,apronEnd=plot.pavement+plot.front*0.20
        let side=right(plot.front)*3.5
        panels.append(Panel(a:apronStart-side,b:apronEnd-side,c:apronEnd+side,d:apronStart+side,f:plot.front,width:7))

        // Join the landings with one grade surface. A fold in the field
        // or a house foundation can lift the approach without making a step.
        let samples=Set(panels.flatMap {[$0.a,$0.b,$0.c,$0.d,($0.a+$0.c)*0.5]}).map { p in
            v3(p,max(ground(p,world.edgeDistance(p)),groundMesh(p))+0.065)
        }
        func point(_ p:V2)->V3 {
            let y=samples.reduce(-Float.infinity) {max($0,$1.y-0.136*distance(p,xz($1)))}
            return v3(p,y)
        }
        for panel in panels {
            let a=point(panel.a),b=point(panel.b),c=point(panel.c),d=point(panel.d),f=panel.f
            let slab=Forecourt(a:a,b:b,c:c,d:d,f:f,width:panel.width,
                                left:dot(xz(b-a),f),rightDepth:dot(xz(c-d),f),
                                stone:0xa7a096,capLeft:true,capRight:true)
            let tile=Tile(xz((a+c)*0.5))
            cornishFootways[tile,default:[]].append(slab)
            walkSurface(slab)
        }
    }
}
