import Foundation
import simd

enum StreetItem:String,CaseIterable {
    case pillar,bench,bin,shelter,barrow

    // Maximum outside dimensions across both exported detail levels.
    var size:V3 {
        switch self {
        case .pillar:return V3(0.55,1.45,0.60)
        case .bench:return V3(1.92,0.93,0.68)
        case .bin:return V3(0.57,1.06,0.57)
        case .shelter:return V3(3.70,2.68,1.46)
        case .barrow:return V3(2.20,2.30,1.32)
        }
    }
    var spacing:Float {
        switch self {
        case .pillar:return 88
        case .bench:return 32
        case .bin:return 43
        case .shelter:return 135
        case .barrow:return 58
        }
    }
}
struct StreetStand {
    let kind:StreetItem
    let p:V2
    let yaw,height:Float
    let seed:Int
    let town:String
    var body:OBB {OBB(p,xz(kind.size),yaw)}
    func point(_ x:Float,_ z:Float)->V2 {let f=dir(yaw);return p+right(f)*x+f*z}
    var pads:[V2] {
        let box=body
        return [-box.half.x,Float(0),box.half.x].flatMap{x in
            [-box.half.y,Float(0),box.half.y].map{point(x,$0)}
        }
    }
}

extension Catalog {
    // Run after generation, with a separate deterministic seed order. The
    // town plan, traffic RNG, saved cars and existing job IDs stay intact.
    func dressStreets() {
        var placed=[StreetItem:[V2]]()
        @discardableResult
        func stand(_ kind:StreetItem,_ p:V2,_ yaw:Float,_ seed:Int,_ fixed:Bool=false)->Bool {
            if let list=placed[kind],list.contains(where:{abs($0.y-p.y)<kind.spacing &&
                distance_squared($0,p)<sq(kind.spacing)}) {return false}
            let f=dir(yaw),dims=kind.size
            let body=OBB(p,xz(dims),yaw)
            let stop=kind == .shelter
            guard !driveway(p),!isBridge(p),
                  world.span(p,margin:8)==nil,
                  !markers.contains(where:{distance_squared(p,$0.p)<sq(3.2+dims.x/2)}),
                  !vehicles.contains(where:{abs($0.p.y-p.y)<9 && body.penetration($0.box) > -1.1}),
                  !driveways.contains(where:{$0.intersects(body)}),
                  !studios.contains(where:{distance_squared($0.origin,p)<sq(14)})
            else {return false}
            if let near=walls[Tile(p,32)] {
                for w in near where body.penetration(w.shape) > -(w.type==5 ? 1.16:0.54) {return false}
            }
            // Require a through footway, including in front of a waiting
            // passenger, and a level surface under every outside corner.
            let y=contactY(p)
            let item=StreetStand(kind:kind,p:p,yaw:yaw,height:y,seed:seed,town:world.area(p))
            for q in item.pads {
                guard fixed ? LizardYard.contains(q):paved(q),
                      world.edgeDistance(q)>2.63,abs(contactY(q)-y)<(kind == .barrow ? 0.038:0.084)
                else {return false}
            }
            guard length_squared(obstruction(p+f*(dims.z/2+0.82),0.57))<0.0001 else {return false}
            placed[kind,default:[]].append(p)
            stands[Tile(p),default:[]].append(item)
            if stop {
                // Let a person enter through the open front. Collision is
                // the rear rail, glazing and bench, not the whole canopy.
                func rail(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ h:Float){
                    addWall(OBB(item.point(x,z),V2(w,d),yaw),h,y,5)
                }
                rail(0,-0.655,3.6,0.11,2.52)
                for x:Float in [-1.78,1.78] {rail(x,-0.245,0.095,0.83,2.58)}
                rail(-0.875,-0.465,1.45,0.28,0.47)
            } else {addWall(body,dims.y,y,5)}
            reserve(body)
            return true
        }
        stand(.pillar,V2(-9.37,24.64),pi/2,1,true)
        stand(.bench,V2(-12.25,19.93),pi/2,2,true)
        stand(.bin,V2(-11.15,27.85),pi,3,true)

        let lots=tiles.values.flatMap{$0}.filter{
            !$0.sign.isEmpty && [.pub,.city,.office,.cottage,.croft].contains($0.kind)
        }.sorted{$0.seed<$1.seed}
        for lot in lots {
            let f=dir(lot.yaw),r=right(f)
            let front=lot.p+f*(lot.size.z*0.5)
            let hit=world.nearest(front)
            guard hit.id>=0 && hit.edge>4.34 && hit.edge<10.6 &&
                    world.roads[hit.id].style != .motorway else {continue}
            var order=[StreetItem]()
            switch lot.sign {
            case "POST":order.append(.pillar)
            case "GROCER","BAKERY","SIX TO TEN","THE CO-OP","TASTY":order.append(.barrow)
            default:break
            }
            if lot.seed%4==0 || lot.kind == .pub {order.append(.shelter)}
            if lot.seed%8==3 || lot.kind == .pub {order.append(.pillar)}
            if lot.seed%2==1 {order.append(.bench)}
            if lot.seed%3==1 {order.append(.bin)}
            // The parked coupe is directly outside the west entrance.
            // Keep the central path and both display fronts clear.
            if lot.onArcade {order=lot.p.x>5430 ? [.barrow]:[.bench]}
            var total=0
            for kind in order where total<2 {
                let d:Float=kind == .shelter ? 4:kind == .barrow ? min(4.94,hit.edge-1.58):3.33
                let offset:Float=lot.onArcade ? (kind == .barrow ? 6.5:8.62):
                    min(lot.size.x*0.29,lot.size.x/2-kind.size.x/2-0.43)
                guard offset>kind.size.x/2+0.91 else {continue}
                var side:Float=(lot.seed+total)%2==0 ? 1:-1
                if lot.onArcade {side=1}
                for _ in 0..<(lot.onArcade ? 1:2) {
                    let edge=front+r*offset*side
                    let q=world.nearest(edge)
                    let p=edge+f*(q.edge-d)
                    if q.id==hit.id && stand(kind,p,lot.yaw,lot.seed) {total+=1;break}
                    side = -side
                }
            }
        }
    }
}

enum ShopWindow {
    case fruit,shade
    static func kind(_ lot:Lot)->Self? {
        guard (lot.kind == .office || lot.kind == .city),
              Scilly.owns(lot.p) || (lot.p.y<4410 && lot.p.x >= -3500) else {return nil}
        switch lot.sign {
        case "GROCER","THE CO-OP","SIX TO TEN":return .fruit
        case "BAKERY","CAFE","TASTY","COD SHOP","BOOKS","MEWS & CO":return .shade
        default:return nil
        }
    }
    // Share the bay centres with the building, including odd-width infill
    // sites. A large site has several fronts but just one named trader.
    static func bay(_ width:Float)->(Float,Float) {
        let n=clamp(Int((width/16).rounded()),1,6)
        let spacing=width/Float(n)
        let centre=(Float(n/2)+0.5-Float(n)*0.5)*spacing
        let sx=(spacing-(n>1 ? 0.39:0))/16
        return (centre-5.30*sx,sx)
    }
    static func awningGrade(_ lot:Lot,_ c:Catalog)->Float {
        let f=dir(lot.yaw),r=right(f)
        let (x,sx)=bay(lot.size.x)
        var high=lot.height
        for i in -8...8 {
            let at=lot.p+r*(x+2.3*sx*Float(i)/8)
            for projection:Float in [0.26,1.2,1.59] {
                high=max(high,c.contactY(at+f*(lot.size.z*0.5+projection)))
            }
        }
        return max(1.02,(2.20+high-lot.height)/2.185)
    }
    static func obstacle(_ lot:Lot)->OBB {
        let (x,scale)=bay(lot.size.x),f=dir(lot.yaw)
        let foot=lot.p+right(f)*x+f*(lot.size.z/2+0.254)
        return OBB(foot,V2(scale*4.31,0.552),lot.yaw)
    }
    static func title(_ lot:Lot)->String {
        if let t=lot.worksTitle {return t}
        switch lot.sign {
        case "GROCER":return ["WEST FRUIT","THE GREENGROCER","PEAR & PIP","TOWN PANTRY"][lot.seed%4]
        case "THE CO-OP":return "SALT FARM"
        default:return lot.sign
        }
    }
}
extension Catalog {
    func addDisplays() {
        for key in Array(tiles.keys) {
            guard let group=tiles[key] else {continue}
            for (index,l) in group.enumerated() {
                guard let kind=ShopWindow.kind(l) else {continue}
                let scale=ShopWindow.awningGrade(l,self)
                tiles[key]?[index].canopyScale=scale
                if kind == .fruit {addWall(ShopWindow.obstacle(l),2.68*scale,l.height)}
            }
        }
    }
}

struct TownPlanter {
    let p:V2
    let yaw,height:Float
    let seed:Int
    var body:OBB {OBB(p,V2(repeating:0.89),yaw)}
    var rim:[V2] {(0..<12).map{p+dir(Float($0)*tau/12)*0.534}}
}

extension Catalog {
    // Work off the final pavements, after crossings and market stalls.
    // A basket can follow a slope vertically. A cast iron tub cannot.
    func plantHighStreets() {
        var shops=[Lot]()
        for key in Array(tiles.keys) {
            guard let lots=tiles[key] else {continue}
            for (i,lot) in lots.enumerated() {
                let cornish=Scilly.owns(lot.p) || (lot.p.y<4410 && lot.p.x >= -3500)
                guard cornish && !lot.sign.isEmpty &&
                        (lot.kind == .office || lot.kind == .city || lot.kind == .pub) else {continue}
                shops.append(lot)
                if lot.kind == .pub || (lot.seed%3==0 && ShopWindow.kind(lot)==nil) {continue}
                let (window,sx)=ShopWindow.bay(lot.size.x)
                let f=dir(lot.yaw),r=right(f)
                let post=lot.p+r*(window+12.59*sx)+f*(lot.size.z/2)
                var y=lot.height
                for a:Float in [-0.45,0,0.45] {
                    for b:Float in [0.18,0.60,1.10] {y=max(y,contactY(post+r*a+f*b))}
                }
                let lift=y-lot.height+0.062
                if lift<0.68 {tiles[key]?[i].basketLift=lift}
            }
        }
        // Kiosks go in after the gardens. Leave a clear walking line
        // between the future back of a kiosk and the lip of a tub.
        // The van bay, front step and coach stop are registered with
        // the job markers later. Leave the same pedestrian clearance now
        // and let the planter try the other end of this shop.
        let parade=HarbourStop(self)
        let approach=parade.map{[$0.van.p,$0.bellPress.p,$0.board.p]} ?? []
        let news=PaperRoute.places(self).flatMap { [$0.box]+($0.boardBox.map{[$0]} ?? []) }
        var beds=[V2]()
        for lot in shops.sorted(by:{$0.seed<$1.seed}) {
            let f=dir(lot.yaw),r=right(f),front=lot.p+f*lot.size.z*0.5
            let side:Float=lot.seed%2==0 ? 1:-1
            for sign in [side,-side] {
                let at=front+r*sign*(lot.size.x*0.445)
                let p=at+f*1.64
                guard paved(p),!driveway(p),!isBridge(p),world.edgeDistance(p)>3.65,
                      world.span(p,margin:8)==nil,
                      !beds.contains(where:{abs($0.y-p.y)<16 && distance_squared($0,p)<sq(16)}),
                      !markers.contains(where:{distance_squared(p,$0.p)<sq(4.35)}),
                      !approach.contains(where:{distance_squared(p,$0)<sq(4.35)}),
                      !vehicles.contains(where:{abs($0.p.y-p.y)<9 && $0.box.distanceTo(p)<2.13}),
                      !driveways.contains(where:{$0.footprint.distanceTo(p)<1.07}),
                      !studios.contains(where:{distance_squared($0.origin,p)<sq(14)}),
                      !(walls[Tile(p,32)] ?? []).contains(where:{$0.shape.distanceTo(p)<($0.type==5 ? 2:1.01)})
                else {continue}
                let pot=TownPlanter(p:p,yaw:lot.yaw,height:contactY(p),seed:lot.seed)
                let pass=p+f*1.24
                guard !news.contains(where:{$0.distanceTo(pass)<0.61 || $0.distanceTo(p)<0.87}),
                      pot.rim.allSatisfy({paved($0) && abs(contactY($0)-pot.height)<0.058}),
                      length_squared(obstruction(p+f*1.24,0.59))<0.0001 else {continue}
                planters[Tile(p),default:[]].append(pot)
                addWall(pot.body,0.83,pot.height,5)
                reserve(pot.body)
                beds.append(p)
                break
            }
        }
    }
}
