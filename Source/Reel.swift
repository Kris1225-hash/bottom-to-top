import Foundation
import Metal
import simd

// Offline capture of the actual back buffer and the game's 48 kHz stereo
// mixer. Only CLI recordings start an encoder. No screen or audio permissions.
final class ReelWriter {
    let encoder=Process()
    let pipe=Pipe()
    let synth=Synth()
    let directory:URL,video:URL,sound:URL,final:URL
    let audio:FileHandle
    let fps:Int
    var ticks=0,count=0
    var cue:Sound?
    let ffmpeg:URL
    init(_ qa:QA,_ name:String) throws {
        let opt=qa.opt,fm=FileManager.default
        let candidates=["/opt/homebrew/bin/ffmpeg","/usr/local/bin/ffmpeg","/usr/bin/ffmpeg"]
        ffmpeg=URL(fileURLWithPath:try require(candidates.first(where:{fm.isExecutableFile(atPath:$0)}),"Install ffmpeg with libx264 to export video"))
        directory=qa.out
        fps=opt.int("--fps",60)==30 ? 30:60
        video=directory.appendingPathComponent(name+"-video.mp4")
        sound=directory.appendingPathComponent(name+"-audio.f32")
        final=directory.appendingPathComponent(name+".mp4")
        try Data().write(to:sound)
        audio=try FileHandle(forWritingTo:sound)
        let q=qa.s.ui.preset
        let size="\(opt.int("--width",q.width))x\(opt.int("--height",q.height))"
        encoder.executableURL=ffmpeg
        encoder.arguments=["-y","-hide_banner","-loglevel","error","-f","rawvideo","-pix_fmt","bgra","-s",size,
            "-r",String(fps),"-i","pipe:0","-an","-vf","scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p",
            "-c:v","libx264","-crf",opt.read("--crf","18"),"-preset","veryfast","-threads","8","-g",String(fps*2),
            "-color_primaries","bt709","-color_trc","bt709","-colorspace","bt709",video.path]
        encoder.standardInput=pipe
        try encoder.run()
        qa.g.sound={ [weak self] event in self?.cue=event}
    }
    func push(_ qa:QA,_ newCut:Bool=false)throws {
        if ticks%(60/fps)==0 {
            _=try qa.frame(sync:newCut || count==0)
            let data=pixels(qa.s.composer.frame)
            try pipe.fileHandleForWriting.write(contentsOf:data)
            count+=1
        }
        var mix=Mix(qa.g,qa.s.ui,qa.s.view)
        mix.cue=cue;cue=nil;synth.set(mix)
        var chunk=[V2](repeating:.zero,count:800)
        for j in chunk.indices {chunk[j]=synth.sample()}
        try chunk.withUnsafeBytes{try audio.write(contentsOf:Data($0))}
        ticks+=1
    }
    func close()throws {
        try pipe.fileHandleForWriting.close()
        try audio.close()
        encoder.waitUntilExit()
        guard encoder.terminationStatus==0 else {throw GameError.message("Video export failed")}
        let mux=Process()
        let end=Double(count)/Double(fps)
        let af="volume=1.3,afade=t=in:d=0.22,afade=t=out:st=\(max(0,end-0.8)):d=0.8"
        mux.executableURL=ffmpeg
        mux.standardInput=FileHandle.nullDevice
        mux.arguments=["-nostdin","-y","-hide_banner","-loglevel","error","-i",video.path,"-f","f32le","-ar","48000","-ac","2","-i",sound.path,
                       "-map","0:v:0","-map","1:a:0","-c:v","copy","-c:a","aac","-af",af,"-b:a","192k","-movflags","+faststart",
                       "-metadata","title=Hard Shoulder FM • a journey on the coast road",final.path]
        try mux.run();mux.waitUntilExit()
        guard mux.terminationStatus==0 else {throw GameError.message("Mux failed")}
        try FileManager.default.removeItem(at:video)
        try FileManager.default.removeItem(at:sound)
    }
}

extension QA {
    func clip()throws {
        let island=opt.has("--islands")
        s.ui.latest=nil;s.ui.hasSave=false;s.ui.quality=clamp(opt.int("--quality",r.ray==nil ? 1:3),0,3)
        let name=island ? "Ferry trips":"Hard Shoulder FM"
        let writer=try ReelWriter(self,name)
        log("Hard Shoulder FM • native gameplay export • \(r.device.name) • \(s.ui.preset.name) • \(writer.fps) fps, 60 Hz game ticks • cuts at original speed")
        let initial=ProcessInfo.processInfo.systemUptime
        func time()->Double {Double(writer.ticks)/60}
        func mark(_ label:String,_ frame:Int) {
            log(String(format:"%6.2fs    ",time())+"\(label)   |   source tick \(frame)  |  \(g.world.area(g.state.pos))")
        }
        if !island {
            mark("Title",0)
            for _ in 0..<144 {
                try autoreleasepool {s.update(1/60);try writer.push(self)}
            }
        }
        let passes=island ? ["antrim","orkney"]:["mainland"]
        for region in passes {
            s.start();g.automatic=false;s.camera.cam=0
            let tester:RoadTest
            if island {
                let plan=try require(g.world.districts.first{$0.id==region},"missing baked district")
                tester=RoadTest.fromDock(g,plan)
            } else {tester=RoadTest(g)}
            // The same T action as the player uses, preserving the radio on reload.
            s.press("t")
            var driving=false,remaining=0,age=0,shot="",cut=false
            var shown=Set<String>()
            func record(_ section:String,_ seconds:Float,_ camera:Int=0) {
                if remaining>0 || !shown.insert(section).inserted {return}
                shot=section;age=0;remaining=Int((seconds*60).rounded())
                s.camera.cam=camera
                mark(section,tester.frames);cut=true
            }
            while !tester.finished && tester.issue==nil && tester.frames<260000 {
                try autoreleasepool {
                    let input=tester.tick(g)
                    if !tester.finished && tester.issue==nil {g.step(1/60,input)}
                    let state=g.state
                    if state.driving != driving {driving=state.driving;s.camera.recenter(g)}
                    let z=state.pos.y
                    if island {
                        if let trip=g.passage,!trip.returning {
                            if trip.elapsed>0.17 && trip.elapsed<1 {record("Loading lane",3.57)}
                            if trip.progress>0.11 && trip.progress<0.38 {record("Outbound",2.5)}
                            if trip.progress>0.62 {record("Deck",2.35)}
                        }
                        if let d=g.world.district(state.pos) {
                            let local=z-d.origin.y
                            if local<85 && state.speed>3 {record(d.localName,3.4)}
                            if d.id=="antrim" && local>745 && local<967 {record("Carrickfergus",4.4,1)}
                            if d.id=="orkney" && local>1410 && local<1770 {record("The barriers",5.0)}
                            if local>2680 && local<2890 {record("Harbour road",2.9)}
                        }
                    } else {
                        if tester.frames==1 {record("Take the tape & get a car",9.25)}
                        if state.job?.id==0 && distance(state.pos,g.catalog.site("westTape").p)<40 && tester.frames>870 {record("Kynance",5.95)}
                        if state.job?.id==1 && state.driving {record("Ledger pursuit",9.85)}
                        if state.escapes>0 && state.job?.id==1 {record("Get clear",2.75,1)}
                        if z>8138 && z<8350 {record("Milton Keynes",8.25,1)}
                        if z>13265 && z<13550 {record("Steel Valley",3.75)}
                        if z>17500 && z<17900 {record("Rain in the Dales",3.3)}
                        if z>27365 && z<27700 {record("The pass",4.35,1)}
                        if z>31302 && z<31500 {record("Kessock Bridge",5.85)}
                        if state.job?.id==7 && z>35112 && z<35190 {record("North coast fuse",5.9)}
                        if z>36246 {record("Dunnet Head",14.5)}
                    }
                    s.camera.back=shot=="Ledger pursuit" && age>93 && age<293
                    s.view=s.camera.update(g,1/60)
                    s.ui.seconds+=1/60
                    if remaining>0 {
                        try writer.push(self,cut)
                        cut=false;remaining-=1;age+=1
                    } else {writer.cue=nil}
                }
            }
            if let problem=tester.issue {throw GameError.message(problem)}
            guard tester.finished && (island ? g.state.ferries.count>=2:g.state.reached && tester.reloaded && g.state.escapes>0)
                else {throw GameError.message("Recording input did not finish")}
            if !island {
                mark("Coast book signed",tester.frames)
                for _ in 0..<144 {
                    try autoreleasepool {s.update(1/60);try writer.push(self)}
                }
            }
        }
        try writer.close()
        log("Wrote \(writer.count) frames • \(writer.ticks*800) stereo frames • \(String(format:"%.2f",time())) s in \(String(format:"%.2f",ProcessInfo.processInfo.systemUptime-initial)) s")
        try saveLog(island ? "ferry-reel.txt":"gameplay-reel.txt")
    }
}
