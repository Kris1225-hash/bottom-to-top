import Foundation
import simd

// A single-track valley branch. World X decreases towards the hills.
// The two identical driving cabs face away from their gangway ends.
enum SteelEnd {
    static let track:Float=13965.4
    static let rail:Float=24.20
    static let deck:Float=rail+0.925
    static let platform:Float=track-1.534
    static let mouth:Float=4660
    static let buffers:Float=4780.44
    static let west:Float=4733.0,east:Float=4781.6
    static let back:Float=13955.08
    static let entrance=V2(4788.1,13957.61)
    static let landing:Float=4788.55
    static let railEnd:Float=4787.08
    static let lower:Float=24.543
    static func rampY(_ x:Float)->Float {mix(deck,lower,sat((x-east)/(landing-east)))}
    static let hall=V2(4757.62,13957.01)
    static let benches=[V2(4748.54,13956.61),V2(4768.28,13956.72)]
    static let boards=[V2(4741.74,13956.63),V2(4774.07,13956.63)]
    static let lights:[Float]=[4734.151,4746.1,4763.97,4777.12]
    static let staffBox=V2(4777.22,13961.86)
    static let release=staffBox+V2(1.09,0)
    static let dispatchID="steelDispatch"
    static let gap:Float=17.95
    static let trailer:Float=4770.5
    static let motor:Float=trailer-gap
    static let door:Float=4.02
    static let entries=[trailer+door,trailer-door,motor+door,motor-door]

    static func near(_ p:V2,_ margin:Float=0)->Bool {
        p.x>4570-margin && p.x<4790+margin && abs(p.y-track)<43+margin
    }
    static func ground(_ p:V2,_ h:Float)->Float {
        guard near(p) else {return h}
        let z=abs(p.y-track)
        // Cut a bed below the ballast and bring the surrounding field up
        // over the tunnel. No visible obstacle or rail beyond the portal.
        let shoulder=ease(4582,4620,p.x)*(1-ease(4658,4669,p.x))
        let hill=max(h,mix(h,rail+7.64,shoulder*(1-ease(9,36,z))))
        let cut=ease(mouth-1.8,mouth,p.x)*(1-ease(4783,4789,p.x))
        let bed=min(hill,rail-0.455)
        let main=mix(hill,bed,cut*(1-ease(5,9.2,z)))
        if p.x<west-4 || p.x>east+3 || p.y<back-4 || p.y>platform+1 {return main}
        return min(main,deck-0.131)
    }
    static func install(_ c:Catalog) {
        for x in stride(from:4600,through:4780,by:32) {
            for z:Float in [-26,0,26] {c.setDetail(V2(Float(x),track+z))}
        }
        // The same ramp is sampled by feet, wheels and the route test.
        func deckSlab(_ a:Float,_ b:Float,_ l:Float,_ r:Float,_ low:Float,_ high:Float) {
            let q=V3(a,low,l),p=V3(b,high,l)
            let apron=Forecourt(a:q,b:V3(a,low,r),c:V3(b,high,r),d:p,
                                f:V2(0,1),width:b-a,left:r-l,rightDepth:r-l,
                                stone:0x978f84,capLeft:true,capRight:true,capEnd:true)
            c.install(apron,Tile(V2((a+b)*0.5,(l+r)*0.5)))
        }
        deckSlab(west,east,back,platform,deck,deck)
        deckSlab(east,landing,back,13960.21,deck,lower)
        c.reserve(OBB(V2(4720.2,track-2.89),V2(134.6,18.9)))
        c.reserve(OBB(V2(4643,track),V2(68,22)))
        func solid(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ h:Float,_ y:Float) {
            c.addWall(OBB(V2(x,z),V2(w,d)),h,y,10)
        }
        // An uninterrupted boundary at the edge of the ballast keeps
        // vehicles and walkers out of the active single-line section.
        solid((mouth+east)*0.5,track+0.981,east-mouth,4.99,0.9,rail-0.389)
        solid(mouth-1.96,track,5.37,16.17,8.69,rail-0.37)
        solid((mouth+west)*0.5,track-2.44,west-mouth,2.04,1.48,rail-0.4)
        for x in lights {solid(x,13959.4,0.205,0.205,4.12,deck)}
        solid(hall.x,hall.y,9.2,3.02,4.62,deck)
        for p in benches {solid(p.x,p.y,2.111,0.624,0.93,deck)}
        for p in boards {
            for side:Float in [-1,1] {solid(p.x+side*1.01,p.y,0.11,0.17,2.24,deck)}
        }
        solid(staffBox.x,staffBox.y,0.51,0.62,1.58,deck)
        solid((west+east)*0.5,back+0.12,east-west,0.23,1.43,deck-0.22)
        solid(west+0.13,(back+platform)/2,0.22,platform-back,1.34,deck-0.19)
        solid(east-0.11,(13960.21+platform)/2,0.22,platform-13960.21,1.31,deck-0.14)
        for z:Float in [13955.17,13960.123] {
            solid((east+railEnd)*0.5,z,railEnd-east+0.104,0.128,1.88,24.29)
        }
    }
}

// Local clock in seconds. Opening and motion are mutually exclusive.
// A return run backs out of the same tunnel after the working changes end.
struct BranchTrain {
    static let travel:Float=18
    static let returnAt:Float=58
    static let finish:Float=returnAt+travel+2.4
    let elapsed:Float
    init(_ age:Float?) {elapsed=age ?? -1}
    var returning:Bool {elapsed>=Self.returnAt}
    var running:Bool {elapsed>=0 && elapsed<Self.finish}
    var offset:Float {
        let t=clamp(returning ? Self.returnAt+Self.travel-elapsed:elapsed-1.64,0,Self.travel)
        // 1.25 m/s² up to 15 m/s. Both end cabs disappear before the change of ends.
        let s=min(12,t)
        return 0.625*s*s+max(0,t-12)*15
    }
    var opening:Float {
        if !running {return 1}
        return returning ? ease(Self.finish-1.12,Self.finish-0.26,elapsed):1-ease(0.28,1.14,elapsed)
    }
    var here:Bool {offset<161}
    func centre(_ lead:Bool)->V2 {V2((lead ? SteelEnd.motor:SteelEnd.trailer)-offset,SteelEnd.track)}
}
