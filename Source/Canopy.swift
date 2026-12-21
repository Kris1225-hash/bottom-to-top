import Foundation
import simd

enum ForestSpecies:Int,CaseIterable {
    case scots,larch,silver,rowan
    var name:String {
        switch self {case .scots:return "scots";case .larch:return "larch";case .silver:return "silver";case .rowan:return "rowan"}
    }
    var crown:Float {
        switch self {case .scots:return 0.338;case .larch:return 0.227;case .silver:return 0.282;case .rowan:return 0.293}
    }
    var typical:Float {
        switch self {case .scots:return 12.7;case .larch:return 14.9;case .silver:return 9.7;case .rowan:return 7.4}
    }
    var conifer:Bool {self == .scots || self == .larch}
}
struct StandTree:Equatable {
    let p:V2
    let kind:ForestSpecies
    let yaw,height,breadth,value:Float
    let detail:Float
    var radius:Float {clamp(height*(kind == .silver ? 0.014:0.019),0.145,0.32)}
    var crown:Float {height*breadth*kind.crown}
    func push(_ q:V2,_ r:Float)->V2 {
        let d=q-p,total=radius+r
        if length_squared(d)>=total*total {return .zero}
        if length_squared(d)<0.0000001 {return V2(total,0)}
        return unit(d)*total-d
    }
}

// Broad bands across hillsides stay in the same place at every terrain
// resolution. Warped boundaries, small gaps and the upper tree line are
// also used to tint the ground below the canopy.
enum HighlandWoods {
    static func region(_ p:V2)->Bool {
        p.x >= -384 && p.x<3456 && p.y>=24064 && p.y<35200
    }

    struct Band {
        let envelope,plateau,wind,groves,bank:Float
        init(_ p:V2) {
            let south=ease(24192,25263,p.y)
            let north=1-ease(32746,35068,p.y)
            plateau=ease(608,953,abs(p.y-27715))
            envelope=south*north*(0.78+plateau*0.22)*ease(-365,-35,p.x)*(1-ease(3110,3445,p.x))
            wind=noise(p*0.0048+V2(-71,42))
            let uv=V2(p.x*0.89+p.y*0.456,p.y*0.89-p.x*0.456)
            let slope=noise(uv*V2(0.0043,0.0061)+V2(7,11))
            let strand=noise(uv*V2(0.0144,0.0088)+V2(21,0.31))
            let gap=noise(p*0.0312-V2(3.8,33))
            groves=0.59*slope+0.27*strand+0.14*gap
            // Planted belts on the lower slopes beyond Inverness.
            bank=ease(31338,31580,p.y)*(1-ease(31950,32210,p.y))*(wind*0.128+0.074)
        }
        var upperBound:Float {envelope*(0.022+0.977*ease(0.462,0.714,groves+bank))}
        func cover(_ h:Float,_ rise:Float)->Float {
            guard h>2.4,h<200 else {return 0}
            let shore=ease(2.4,14,h)
            let limit:Float=mix(49,97,plateau)+43*(wind-0.43)
            let exposed=1-ease(limit-18,limit+36,rise)
            let treeline=1-ease(141+wind*19,200,h)
            let fold=ease(15,46,rise)*(1-ease(78,143,rise))
            let plants=0.022+0.977*ease(0.462,0.714,groves+bank*fold)
            return envelope*plants*exposed*treeline*shore
        }
    }
    static func arable(_ p:V2,_ rise:Float)->Bool {
        rise<12 && !Holding.high(p) && Holding(Holding.survey(p)).grain(p)
    }
    static func shade(_ p:V2,_ h:Float,_ road:Float,_ ground:V3)->V3 {
        if road<=9 || h<=2.4 || h>=200 || !region(p) {return ground}
        let rise=h-grade(p.y)
        let cover=Band(p).cover(h,rise)*ease(9,27,road)
        if cover<0.12 || arable(p,rise) || (HillLoch.vicinity(p) && HillLoch.bank(p)<5) {return ground}
        let needles=lerp(rgb(0x3b4931),rgb(0x4e5e38),noise(p*0.0188))
        return lerp(ground,needles,ease(0.12,0.88,cover)*0.74)
    }
}

extension Catalog {
    // Jitter within each eight-metre cell breaks up rows and ensures
    // neighbours in adjacent tiles can never occupy the same point.
    func makeWoods(_ tile:Tile,_ fields:FieldChunk)->[StandTree] {
        let mid=tile.mid
        guard HighlandWoods.region(mid),inlet(mid) > -104 else {return []}
        var trees=[StandTree]()
        let lo=tile.lo,w=world
        for z in 0..<16 {for x in 0..<16 {
            var die=RNG(tile.seed ^ ((x+z*16+1) &* 79126141))
            let p=lo+V2(Float(x)+die.range(0.18,0.82),Float(z)+die.range(0.18,0.82))*8
            let rand=die.f()
            let band=HighlandWoods.Band(p)
            if rand>=band.upperBound {continue}
            let edge=w.edgeDistance(p)
            guard edge>11.5,!isBridge(p),inlet(p)>17,!DeerGround.reserved(p,4.4) else {continue}
            if HillLoch.vicinity(p) && HillLoch.bank(p)<10 {continue}
            let h=w.terrain(p,edge:edge)
            let rise=h-grade(p.y)
            let cover=band.cover(h,rise)
            if rand>=cover*ease(11.5,18.5,edge) || w.town(p,margin:8) != nil {continue}
            if HighlandWoods.arable(p,rise) {continue}
            guard !driveway(p),!busy(p,3.6),!fields.covered(p,2.15) else {continue}
            let silty=ease(-4,37,rise)
            let strip=noise(p*0.00231+V2(6.35,9.4))
            let bias=0.20*ease(26500,26780,p.y)*(1-ease(29380,29630,p.y))
            let birch=noise(p*0.00831+V2(20,18.2))
            let roll=die.f()
            let broad=sat(0.10+birch*0.51+0.24*(1-silty)-0.24*cover-bias)
            let kind:ForestSpecies
            if roll<broad {kind=die.chance(0.68) ? .silver:.rowan}
            else {kind=die.chance(sat(0.16+strip*0.55+cover*0.22)) ? .larch:.scots}
            let scale=die.range(0.712,1.234)*mix(0.67,1,ease(0,0.69,cover))
            let height=kind.typical*scale
            let value=sat(0.67*die.f()+0.28*birch+0.16*(1-cover))
            let detail=die.f()
            let width=die.range(0.81,1.17)
            trees.append(StandTree(p:p,kind:kind,yaw:die.f()*tau,height:height,breadth:width,value:value,detail:detail))
        }}
        return trees
    }
}
