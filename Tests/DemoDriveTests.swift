import Foundation
import simd

enum DemoDriveTests {
    static func run(_ c:Catalog)throws {
        let variant:DemoDrive.Variant=CommandLine.arguments.contains("--roll") ? .roll:
            CommandLine.arguments.contains("--straight") ? .straight:.show
        let offset=CommandLine.arguments.firstIndex(of:"--traffic-offset").flatMap { flag in
            CommandLine.arguments.indices.contains(flag+1) ? Int(CommandLine.arguments[flag+1]):nil
        }.map{min(300,max(0,$0))} ?? 0
        let folder=URL(fileURLWithPath:"Build/DemoDriveQA/"+variant.rawValue+(offset==0 ? "":"-offset-\(offset)"),isDirectory:true)
        let g=Game(c,SaveBank(folder))
        g.automatic=false
        let driver=DemoDrive(g,variant:variant)
        let dt:Float=1/60
        for _ in 0..<offset {g.step(dt,Control())}
        driver.onEvent={print($0)}
        g.event={print("event \(driver.frames) • \($0)")}
        var trace=[String]()
        var tuned=false
        while !driver.finished,driver.issue==nil,driver.frames<26000 {
            g.step(dt,driver.tick(g,dt))
            if g.state.demo?.stage == .mugs {tuned=tuned || g.state.station==ComfortZone.dial}
            let merge=driver.chapter=="H6 give way" || driver.chapter.contains("onto H6")
            if driver.frames%(merge ? 15:60)==0 {
                let s=g.state
                let nearby=merge && CommandLine.arguments.contains("--trace-traffic") ? g.traffic.filter{
                    distance_squared($0.p,s.pos)<sq(52)
                }.map{"\($0.p.x)/\($0.p.y)/\($0.speed)"}.joined(separator:" "):""
                trace.append("\(driver.frames),\(driver.chapter),\(s.pos.x),\(s.pos.y),\(s.yaw),\(s.speed),\(s.contacts),\(s.law.level),\(s.law.cold),\(s.job?.time ?? 0),\(g.notice),\(nearby)")
            }
        }
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        try trace.joined(separator:"\n").write(to:folder.appendingPathComponent("trace.csv"),atomically:true,encoding:.utf8)
        if let issue=driver.issue {throw GameError.message(issue)}
        if variant == .roll {
            guard driver.rollCleared,driver.rollFrames>180,driver.rollPeak<6.85 else {
                throw GameError.message("The quiet Level 1 roll was not verified")
            }
            print("PASS • \(driver.rollFrames) frames on Level 1 engine off • peak \(driver.rollPeak) m/s • no brake lights or rattle")
        }
        guard tuned,driver.finished,g.state.demoBook?.deal == .pitch,driver.payment==1800,g.state.done.contains(19),
              g.state.demoBook?.tea==true,g.state.law.level==0,g.state.escapes>0,driver.peak>0,driver.patrol else {
            throw GameError.message("No control-only film receipt after \(driver.frames) frames • \(g.state.pos) • \(g.notice) • \(String(describing:g.state.demo?.stage))")
        }
        print("PASS • \(driver.frames) frames • £\(driver.payment ?? 0) • \(driver.contacts) contacts • \(driver.peak) alerts • \(driver.remaining)s left • patrol seen \(driver.sighted)")
    }
}
