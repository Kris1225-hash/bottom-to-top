import simd

// Art on the existing parcel. The old lot, road-facing apron, foundation,
// collision, signs and household reservations are still the physical layout.
struct NorthernFacade {
    let town:String
    let turnsAway:Bool
    let home:Frontage?

    static let motorwayTowns:Set<String> = ["barnsley","wakefield","leeds","ripon","carlisle","gretna","lockerbie"]
    private static let millHomes:[String:Frontage]=[
        "barnsley":.grit,"wakefield":.grit,"carlisle":.grit,
        "port1":.harl,"perth":.harl
    ]

    // Called for the first row only. Existing Leeds offices behind the
    // frontage still face their new neighbours across the back street.
    static func firstRow(_ town:Town,_ style:Surface,_ kind:Feature,_ p:V2,_ size:V3,_ seed:Int)->NorthernFacade? {
        guard p.x > -3500,p.y<21800 || p.y>23800,!SteelValley.nearby(p) else {return nil}
        let turns=style == .motorway && motorwayTowns.contains(town.node)
        let industrial=kind == .works || kind == .warehouse || kind == .mill
        let candidate=industrial && size.z<13.5 && size.y<9.7 && seed%4 != 0
        let house=candidate ? millHomes[town.node]:nil
        guard turns || house != nil else {return nil}
        return NorthernFacade(town:town.node,turnsAway:turns,home:house)
    }
}
