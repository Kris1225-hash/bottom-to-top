import Foundation
import simd

/// Pair the jacket from one complete purchase with another pair of trousers.
/// Raw values persist. Originating shops give a local price for their stock.
enum Outfit:Int,CaseIterable,Codable {
    case courier=0, breakwater, mackerel, lamp, marshal, paddock, rain, charcoal, midnight, tobacco

    var cut:Int {self == .courier ? 0:1+(rawValue-1)/3}
    var asset:String {["courier","oilcloth","chequer","prince"][cut]}
    var cutName:String {["Dispatch","Oilskin","Chequer","Prince of Wales"][cut]}
    var name:String {
        switch self {
        case .courier:return "Jo’s own"
        case .breakwater:return "Breakwater"
        case .mackerel:return "Mackerel"
        case .lamp:return "Storm lamp"
        case .marshal:return "Finish line"
        case .paddock:return "Paddock"
        case .rain:return "Wet race"
        case .charcoal:return "Charcoal"
        case .midnight:return "Midnight"
        case .tobacco:return "Tobacco"
        }
    }
    var price:Int {[0,90,105,125,115,135,150,160,195,180][rawValue]}
    var dyes:(Int,Int,Int) {
        switch self {
        case .courier:return (0xf9a32b,0x288c85,0x203146)
        case .breakwater:return (0x24435c,0xb8502a,0x3a3d3f)
        case .mackerel:return (0x3f5e58,0xe0a53a,0x2c3136)
        case .lamp:return (0xd9a22b,0x2b4c63,0x3b342e)
        case .marshal:return (0xbf3a2d,0x22334f,0x2b2e34)
        case .paddock:return (0x1f6b57,0xe5d9ba,0x2b2e34)
        case .rain:return (0x2f5fa8,0x1b2126,0x3a3d42)
        case .charcoal:return (0x35383e,0xefe6d6,0x3a3d43)
        case .midnight:return (0x1f2a44,0xe9b8b4,0x252e42)
        case .tobacco:return (0x5a4431,0xede0c4,0x4a3a2c)
        }
    }
    var tag:String {
        switch self {
        case .courier:return "Waxed canvas. Red string in the inside pocket. The zip still needs a bit of persuasion."
        case .breakwater:return "Old Penryn market issue. Turn the cuffs back and you can smell the tide."
        case .mackerel:return "A good oilskin. The mend on the glove will outlast the rest of it."
        case .lamp:return "You could pick out the owner on a wet quay from half a mile away."
        case .marshal:return "The woman who brought this in got it signed. She washed it once too often."
        case .paddock:return "Quilted shoulders, taped shins and a pass to a race in 1988 sewn in the lining."
        case .rain:return "Canvas shoes. Go-faster stripes. Smells faintly of a wet tyre."
        case .charcoal:return "Cut short for the dance floor. The case on the back takes twenty singles."
        case .midnight:return "Somebody did a fine job on that pink stitching. No two checks out of line."
        case .tobacco:return "Wool, satin lapels and brass links. Made for the last dance and the first bus."
        }
    }
}

struct RigOut:Codable,Equatable {
    var coat:Outfit = .courier
    var legs:Outfit = .courier
    init(_ coat:Outfit = .courier,_ legs:Outfit?=nil) {self.coat=coat;self.legs=legs ?? coat}
}

struct Wardrobe:Codable,Equatable {
    var bought:[Outfit]=[]
    var wearing=RigOut()
    func owns(_ cut:Outfit)->Bool {cut == .courier || bought.contains(cut)}
    var valid:Bool {
        bought.count<Outfit.allCases.count && !bought.contains(.courier) &&
        Set(bought).count==bought.count && owns(wearing.coat) && owns(wearing.legs)
    }
}
