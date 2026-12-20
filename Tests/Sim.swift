import Foundation
import simd
@main struct SimTest {
    static func main() {
        let w=Network(),c=Catalog(w)
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/SimSaves",isDirectory:true)))
        let part=CommandLine.arguments.dropFirst().first ?? "full"
        if part=="--junctions" {TrafficTest.fixtures(c);return}
        if part=="--seed",let seed=Int(CommandLine.arguments.last ?? "") {TrafficTest.trip(c,seed);return}
        let test=RoadTest(g,part:part)
        test.onEvent={print($0);fflush(stdout)}
        g.event={test.note($0)}
        g.automatic=false
        let start=Date()
        while !test.finished && test.issue==nil && test.frames<240000 {
            let input=test.tick(g)
            if !test.finished && test.issue==nil {g.step(1/60,input)}
        }
        print("end • \(test.frames) simulation frames, max path deviation \(test.maxDeviation), \(g.state.miles) miles, deliveries \(g.state.done), escapes \(g.state.escapes), contacts \(g.state.contacts), runtime \(-start.timeIntervalSinceNow)s")
        if test.issue != nil || !test.finished || (part=="full" && (!test.reloaded || !g.state.reached || g.state.done.count<3 || g.state.escapes<1)){exit(1)}
    }
}
