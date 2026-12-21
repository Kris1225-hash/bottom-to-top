import Foundation
import simd
@main struct SimTest {
    static func main() {
        let w=Network(),c=Catalog(w)
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SimSaves",isDirectory:true)))
        let part=CommandLine.arguments.dropFirst().first ?? "full"
        if part=="--junctions" {TrafficTest.fixtures(c);return}
        if part=="--seed",let seed=Int(CommandLine.arguments.last ?? "") {TrafficTest.trip(c,seed);return}
        let session=part=="--bells" || part=="--wheel"
        let test=session ? RoadTest.fieldSession(g,bellsFirst:part=="--bells"):RoadTest(g,part:part)
        test.onEvent={print($0);fflush(stdout)}
        g.event={test.note($0)}
        g.automatic=false
        let start=Date()
        while !test.finished && test.issue==nil && test.frames<240000 {
            let contacts=g.state.contacts,point=g.state.pos,before=g.state.speed
            let input=test.tick(g)
            if !test.finished && test.issue==nil {g.step(1/60,input)}
            if g.state.contacts>contacts {
                let road=w.nearest(g.state.pos,extended:true)
                print("Contact at \(point), \(before) m/s • now \(g.state.pos) • \(road) • \(test.diagnostic)")
            }
        }
        print("end • \(test.frames) simulation frames, max path deviation \(test.maxDeviation), \(g.state.miles) miles, deliveries \(g.state.done), escapes \(g.state.escapes), contacts \(g.state.contacts), runtime \(-start.timeIntervalSinceNow)s")
        if session && (!g.state.done.contains(10) || !test.reloaded || g.state.cut?.field != true) {exit(1)}
        if test.issue != nil || !test.finished || (part=="full" && (!test.reloaded || !g.state.reached || g.state.done.count<3 || g.state.escapes<1)){exit(1)}
    }
}
