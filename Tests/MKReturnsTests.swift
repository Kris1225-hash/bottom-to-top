import Foundation
import simd

enum MKReturnsTests {
    struct Failure:Error,CustomStringConvertible {let description:String}
    static func run(_ atlas:Catalog)throws {
        func check(_ valid:Bool,_ issue:String)throws {
            if !valid {throw Failure(description:"MK returns • "+issue)}
        }
        let set=atlas.mkReturns
        try check(set.tiles.count>6 && set.tiles.count<=18,"expected a small set of occupied render tiles")
        let stored=set.patches
        let base=stored.filter(\.isFloor)
        try check(base.count>30 && base.count<100 && stored.count<410,"bounded polygon count covers the five sites")
        let probes=base.map{$0.rim.reduce(V2.zero,+)/Float($0.rim.count)}
        let ground=probes.map{atlas.contactY($0)}
        let paving=probes.map{atlas.paved($0)}
        let walks=probes.map{atlas.world.edgeDistance($0)}
        let lanes=atlas.world.roads.count
        let window=atlas.walls.values.reduce(0){$0+$1.count}
        let fleet=atlas.vehicles.map(\.id)
        let start=Date()
        let rebuilt=MKReturns.make(atlas)
        let milliseconds=Date().timeIntervalSince(start)*1000
        try check(rebuilt.patches==stored,"the atlas is identical on a second build")
        try check(ground==probes.map{atlas.contactY($0)} && paving==probes.map{atlas.paved($0)} &&
                  walks==probes.map{atlas.world.edgeDistance($0)} && lanes==atlas.world.roads.count &&
                  window==atlas.walls.values.reduce(0){$0+$1.count} && fleet==atlas.vehicles.map(\.id),
                  "drawing changes neither contact nor engine routes, parked IDs or walls")
        let protected=MiltonBoulevards.protected.map{MKReturns.Mask($0,0)}
        for key in set.tiles.keys.sorted() {
            let patches=set.tiles[key] ?? []
            let cores=patches.filter(\.isFloor)
            let obstacles=MKReturns.clearances(atlas,near:OBB(key.mid,V2(repeating:Tile.side+8)))
            for panel in patches {
                try check(panel.rim.count>=3 && panel.rim.count<=20 && panel.area>0.007 &&
                          panel.rim.allSatisfy{all($0 .>= key.lo-0.002) && all($0 .<= key.lo+Tile.side+0.002)},
                          "fragment stays convex and inside its render tile \(key)")
                try check((0.018...0.071).contains(panel.rise),"infill never rises above a low wearing course")
                if panel.isFloor {
                    try check(!obstacles.contains{ $0.enclosesPart(of:panel.rim) },
                              "\(panel.district.rawValue) grazes a surveyed road, prop, wall or landing at \(panel.low)")
                } else {
                    let mid=panel.rim.reduce(V2.zero,+)/Float(panel.rim.count)
                    try check(cores.contains{MKReturns.contains(mid,$0.rim,0.002)},"detail leaves its backing surface")
                }
                try check(!protected.contains{$0.enclosesPart(of:panel.rim)},"mission and stunt landings stay clear")
            }
            for i in cores.indices {
                let mask=MKReturns.Mask(cores[i].rim,0)
                try check(!cores[(i+1)...].contains{mask.enclosesPart(of:$0.rim)},"no two added paving floors overlap")
            }
        }
        for district in MKReturns.District.allCases {
            let region=base.filter{$0.district==district}
            let area=region.map(\.area).reduce(0,+)
            try check((235...845).contains(area) && region.contains{$0.finish == .bed},
                      "\(district.rawValue) has paving and a planned planting area")
            print("\(district.rawValue) • \(region.count) floor pieces • \(Int(area)) m²")
        }
        print(String(format:"PASS • %d tiles, %d polygons, copy built in %.1f ms",set.tiles.count,stored.count,milliseconds))
    }
}
