import Foundation
import simd

enum RampCrawlChecks {
    static func run(_ c:Catalog,trace:Bool=false)throws {
        let folder=URL(fileURLWithPath:"Build/MeridianRegression/Crawl",isDirectory:true)
        let logs=URL(fileURLWithPath:"Build/MeridianRegression/Telemetry",isDirectory:true)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        if trace {try FileManager.default.createDirectory(at:logs,withIntermediateDirectories:true)}
        var runs=0
        for side in MultiStorey.RampSide.allCases {
            for lower in 0..<2 {
                for ascending in [true,false] {
                    let id="\(side.rawValue)-\(lower)-\(ascending ? "up":"down")"
                    try creep(c,side:side,lower:lower,ascending:ascending,bank:SaveBank(folder.appendingPathComponent("creep-"+id)))
                    let rows=try traverse(c,side:side,lower:lower,ascending:ascending,
                                          bank:SaveBank(folder.appendingPathComponent("crawl-"+id)))
                    if trace {
                        try rows.joined(separator:"\n").write(to:logs.appendingPathComponent("crawl-"+id+".csv"),
                                                              atomically:true,encoding:.utf8)
                    }
                    runs+=1
                }
            }
        }
        print("PASS • ramp crawl • \(runs) mouths at 0.18 m/s and \(runs) complete flights at 0.72 m/s with brake hold and saved restart")
    }

    private struct Runway {
        let x,entry,exit,sign:Float
        let start,end: MultiStorey.Support
        let ramp: MultiStorey.Support
        var yaw:Float {sign>0 ? 0:pi}
        init(_ side:MultiStorey.RampSide,_ lower:Int,_ up:Bool) {
            let direction:Float=side == .east ? 1:-1
            x=23.05*direction
            sign=up ? direction:-direction
            entry=up ? -24*direction:0
            exit=up ? 0:-24*direction
            start = .deck(lower+(up ? 0:1))
            end = .deck(lower+(up ? 1:0))
            ramp = .ramp(.init(side:side,lower:lower))
        }
    }

    private static func setup(_ c:Catalog,_ bank:SaveBank,_ line:Runway,_ setback:Float,
                              _ vehicle:Vehicle)->Game {
        let g=Game(c,bank)
        g.automatic=false
        g.weather = .fixed
        g.state.wet=0.72
        let p=MultiStorey.at(line.x,line.entry-line.sign*setback)
        g.state.pos=p;g.state.yaw=line.yaw;g.state.storey=line.start
        g.state.car=Parked(id:0,p:p,yaw:line.yaw,model:vehicle,color:vehicle.paint,storey:line.start)
        g.state.parked=[]
        return g
    }

    private static func pedal(_ g:Game,_ target:Float)->Control {
        let s=g.state
        guard let model=s.car?.model else {return Control(brake:true)}
        let pose=MultiStorey.Pose(p:s.pos,support:s.storey ?? .outside)
        let y=MultiStorey.height(at:pose) ?? MultiStorey.datum
        let ahead=MultiStorey.contactHeight(at:s.pos+s.direction*0.45,from:pose) ?? y
        let slope=(ahead-y)/0.45
        let correction=9.81*slope/sqrt(1+slope*slope)*ease(0.4,4,abs(s.speed))
        let effort=0.50+4.5*(target-s.speed)+correction
        return Control(gas:sat(effort/(model.power*(1-s.wet*0.12))))
    }

    private static func check(_ g:Game,_ from:V2,_ context:String)throws {
        let s=g.state
        guard s.contacts==0,s.integrity==100,s.speed>=(-0.005),
              length(s.pos-from)<0.037 else {
            throw GameError.message("crawl \(context) hit, reversed or jumped at \(s.pos-MultiStorey.centre), v \(s.speed), support \(String(describing:s.storey))")
        }
    }

    private static func creep(_ c:Catalog,side:MultiStorey.RampSide,lower:Int,
                              ascending:Bool,bank:SaveBank)throws {
        let line=Runway(side,lower,ascending),g=setup(c,bank,line,0.40,.van)
        var maximum:Float=0,arrived=false
        for _ in 0..<540 {
            let before=g.state.pos
            g.step(1/60,pedal(g,0.18))
            try check(g,before,"seam")
            maximum=max(maximum,g.state.speed)
            if g.state.storey==line.ramp && (g.state.pos.y-MultiStorey.centre.y-line.entry)*line.sign>0.24 {
                arrived=true;break
            }
        }
        guard arrived,maximum<0.25 else {
            throw GameError.message("creep \(side) \(lower) \(ascending) stalled at the seam, peak \(maximum)")
        }
    }

    private static func traverse(_ c:Catalog,side:MultiStorey.RampSide,lower:Int,
                                 ascending:Bool,bank:SaveBank)throws->[String] {
        let line=Runway(side,lower,ascending)
        let g=setup(c,bank,line,1.1,ascending ? .classic:.cairn)
        var rows=["tick,z,speed,gas,support,braked,reload"]
        var stopped=false,braking:Int?=nil,anchor:V2?,finished=false,maximum:Float=0
        var span=0
        for tick in 1...4100 {
            let old=g.state
            let moved=(old.pos.y-MultiStorey.centre.y-line.entry)*line.sign
            if !stopped && braking==nil && old.storey==line.ramp && moved>12 {braking=tick}
            let input=braking == nil ? pedal(g,0.72):Control(brake:true)
            g.step(1/60,input)
            span=tick
            try check(g,old.pos,"full flight")
            let now=g.state
            maximum=max(maximum,now.speed)
            var reloaded=false
            if let braking {
                if tick-braking == 12 {anchor=now.pos}
                if tick-braking == 75 {
                    guard let anchor,length(now.pos-anchor)<0.004,abs(now.speed)<0.005,now.storey==line.ramp else {
                        throw GameError.message("car moved while held on its ramp")
                    }
                    try bank.save(now,g.checkpoint)
                    let restored=try bank.load()
                    g.restore(restored)
                    guard g.state.pos==now.pos,g.state.storey==line.ramp,g.state.speed==now.speed else {
                        throw GameError.message("stationary ramp restart migrated its support or rolled")
                    }
                    stopped=true
                    reloaded=true
                }
            }
            if reloaded {braking=nil}
            if tick%10==0 || reloaded {
                rows.append(String(format:"%d,%.4f,%.4f,%.4f,%@,%d,%d",tick,now.pos.y-MultiStorey.centre.y,
                                   now.speed,input.gas,now.storey?.label ?? "road",input.brake ? 1:0,reloaded ? 1:0))
            }
            if now.storey==line.end && (now.pos.y-MultiStorey.centre.y-line.exit)*line.sign>0.34 {
                finished=true;break
            }
        }
        guard finished,stopped,maximum<0.88 else {
            throw GameError.message("crawl \(side) \(lower) \(ascending) stalled or accelerated beyond crawl")
        }
        print(String(format:"PASS • %@ %@ %d • %.2fs at crawl • max %.2f m/s • parked on 15.8%% grade and resumed",
                     side.rawValue,ascending ? "up":"down",lower,Float(span)/60,maximum))
        return rows
    }

}
