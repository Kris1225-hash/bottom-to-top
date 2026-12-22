import Foundation
import simd

enum VisitorArtTests {
    static func run(_ map:Catalog)throws {
        typealias V=VisitorPass
        func check(_ okay:Bool,_ description:String)throws {
            if !okay {throw GameError.message("Visitor fixtures • "+description)}
            print("ok    "+description)
        }
        let book=try ArtLibrary.bundled.get()
        let chair=try require(book["clubchair",0],"zone pack's actual closing chair")
        let vertices=chair.parts.flatMap(\.pieces).flatMap(\.faces).flatMap{[$0.a,$0.b,$0.c]}
        let ceiling=vertices.map(\.y).max() ?? 0
        let width=2*(vertices.map{abs($0.x)}.max() ?? 0)
        try check(abs(ceiling-V.chairSize.y)<0.006 && abs(width-V.chairSize.x)<0.006,
                  "the used zone model matches the simulated height and width")
        try check(V.heightBars.allSatisfy {bar in
            let height=bar.base-MultiStorey.datum
            return height>Vehicle.hatch.height+0.8 && height<V.chairBase+ceiling
        },"the packed chair reaches both real bars while Midge itself fits")

        let stop=V.idealStop,station=V.outbound
        func painted(_ mesh:Mesh)->[Vertex] {
            mesh.v.filter{abs($0.pos.z-station.hinge.y)<0.066 && abs($0.pos.x-station.hinge.x)<V.armLength+0.1 &&
                $0.pos.y>station.ground+0.81 && (($0.mat==Paint.mark.rawValue && $0.tint.x>185 && $0.tint.y<105) ||
                ($0.mat==Paint.metal.rawValue && $0.tint.x>228 && $0.tint.y>211))}
        }
        var service=V()
        let down=Mesh(6000)
        down.visitorMechanisms(service,stop,true)
        let bars=painted(down)
        try check(bars.count>50 && (bars.map(\.pos.x).max() ?? 0)>station.hinge.x+3.86,
                  "lowered leaf is drawn across the same wheel lane where it blocks the car")
        try check(down.labels.contains{$0.text=="EXIT TICKET" && abs($0.pos.x-V.ticket.x)<0.06 &&
                  abs($0.pos.z-V.ticket.y)<0.02 && $0.f.x>0.95},
                  "the slot's label faces the stopped passenger instead of the entry lane")
        service.exit.lift=1
        let up=Mesh(6000)
        up.visitorMechanisms(service,stop,false)
        let raised=painted(up)
        try check(raised.count>50 && (raised.map(\.pos.y).max() ?? 0)>station.ground+4.77 &&
                  (raised.map(\.pos.x).max() ?? 9999)<station.hinge.x+0.48,
                  "the raised leaf uses the same hinge and clears the lane")
        service.breakArm(.exit)
        service.exit.breakAge=V.brokenEnd
        let broken=Mesh(6000)
        broken.visitorMechanisms(service,stop,false)
        try check((painted(broken).map(\.pos.x).max() ?? 0)<station.hinge.x+0.80,
                  "after the break the stub remains on the column, the wheel lane is open")

        service.chair = .strapped
        let mounted=Mesh(18000)
        let base=Basis(v3(stop,V.ground(stop)),0,0.015,-0.012)
        mounted.visitorRack(base,service,stop)
        let expected=base.at(V3(0,V.chairBase+ceiling,V.chairOffset))
        try check(mounted.v.count>900 && abs((mounted.v.map(\.pos.y).max() ?? 0)-expected.y)<0.047,
                  "the strapped chair is drawn on the sprung Midge body at the collision height")

        for (side,offset,heading) in [(MultiStorey.Portal.north,V2(2.21,0.38),pi),(.east,V2(0.38,-1.74),-pi/2)] {
            let start=MultiStorey.opening(side)+offset
            var fall=V.ChairFall(portal:side,from:v3(start,V.ground(start)+V.chairBase),yaw:heading)
            var aboveFloor=true,belowSlab=true,sideClear=true
            let floor=MultiStorey.datum,slab=floor+MultiStorey.rise-0.22
            for i in 0...64 {
                fall.time=V.chairFlightTime*Float(i)/64
                let frame=fall.frame
                for modelVertex in vertices {
                    let point=frame.at(modelVertex)
                    let area=xz(point)
                    if point.y<floor-0.08 {aboveFloor=false}
                    if point.y>slab+0.04 {belowSlab=false}
                    if MultiStorey.solids.contains(where:{solid in
                        solid.kind != .limitBar && solid.base<point.y && solid.top>point.y &&
                            solid.shape.distanceTo(area)<(-0.006)
                    }) {sideClear=false}
                }
            }
            try check(distance(fall.frame.p,fall.target)<0.002 && aboveFloor && belowSlab && sideClear,
                      "\(side.rawValue) chair tumbles clear of the floor, soffit and pillars and meets the settled pose (floor \(aboveFloor), soffit \(belowSlab), sides \(sideClear))")
        }
    }
}
