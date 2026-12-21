import Foundation
import simd

// Shape is chosen from the town and footprint, once for all three levels.
// The palette seed is independent of streaming order and camera position.
enum Frontage:String,CaseIterable {
    case granite,harbour,inn,brick,grit,harl,croft,linen,island,grid,forge

    var metres:V3 {
        switch self {
        case .granite:return V3(12,5.8,10)
        case .harbour:return V3(16,6,12)
        case .inn:return V3(17,5.9,13)
        case .brick:return V3(14,6,10)
        case .grit:return V3(14,6.1,11)
        case .harl:return V3(14,6.2,10)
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
        let z=p.y
        let commercial=kind == .office || kind == .city
        switch kind {
        case .mill,.works,.warehouse:return .forge
        case .pub:return .inn
        case .cottage,.croft,.city,.office:break
        default:return nil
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
        let span=spacing*(1-0.074*f)-(bays>1 ? (kind == .grid ? 0.04:0.39):0)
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
