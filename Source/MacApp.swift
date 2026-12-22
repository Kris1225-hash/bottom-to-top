import AppKit
import MetalKit
import simd
import Foundation

final class PlayView:MTKView {
    weak var host:MacGame?
    override var acceptsFirstResponder:Bool {true}
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    private func symbol(_ ev:NSEvent)->String {
        switch ev.keyCode {
        case 123:return "left"
        case 124:return "right"
        case 125:return "down"
        case 126:return "up"
        case 36,76:return "return"
        case 48:return "tab"
        case 51,117:return "backspace"
        case 49:return "space"
        case 53:return "escape"
        case 96:return "f5"
        case 100:return "f8"
        case 101:return "f9"
        default:return ev.charactersIgnoringModifiers?.lowercased() ?? ""
        }
    }
    override func keyDown(with e:NSEvent) {
        guard let session=host?.session else {return}
        let key=symbol(e)
        if e.modifierFlags.contains(.command) {
            if key=="f" {window?.toggleFullScreen(nil)}
            if key=="q" {NSApp.terminate(nil)}
            return
        }
        session.ui.padActive=false
        session.held.insert(key)
        let editing=session.ui.page == .play && (session.game.mode == .field || session.game.mode == .desk)
        let repeatable=(session.ui.page != .play || editing || session.game.reader != nil) && ["up","down","left","right"].contains(key)
        if !e.isARepeat || repeatable || (editing && ["w","a","s","d"].contains(key)) {session.press(key)}
    }
    override func keyUp(with e:NSEvent) {host?.session.held.remove(symbol(e))}
    override func flagsChanged(with e:NSEvent){
        if e.modifierFlags.contains(.shift) {host?.session.held.insert("shift")}
        else {host?.session.held.remove("shift")}
    }
    func point(_ e:NSEvent)->V2 {
        let p=convert(e.locationInWindow,from:nil)
        let w=Float(bounds.width),h=Float(bounds.height),s=min(w/1600,h/900)
        let y=isFlipped ? Float(p.y):h-Float(p.y)
        return V2((Float(p.x)-w*0.5)/s+800,(y-h*0.5)/s+450)
    }
    override func mouseMoved(with e:NSEvent){host?.session.hover(point(e))}
    override func mouseDown(with e:NSEvent){host?.session.hover(point(e),true)}
    override func mouseDragged(with e:NSEvent){host?.session.drag(Float(e.deltaX),Float(e.deltaY))}
    override func rightMouseUp(with e:NSEvent){host?.session.dropPin(point(e))}
    override func rightMouseDragged(with e:NSEvent){mouseDragged(with:e)}
    override func scrollWheel(with e:NSEvent){host?.session.scroll(Float(e.scrollingDeltaY))}
}
final class FrameLog {
    private let lock=NSLock()
    private var gpuTime=0.0
    private var err=""
    var times=[Double](),cpu=[Double](),gpu=[Double]()
    private var displayed=[Int:Double]()
    func notePresentation(_ index:Int,_ stamp:Double) {
        lock.lock();displayed[index]=stamp;lock.unlock()
    }
    func presentations()->[Int:Double] {lock.lock();defer{lock.unlock()};return displayed}
    var record=false
    func add(_ ms:Double,_ msg:String?){
        lock.lock();gpuTime=ms;if record {gpu.append(ms)};if let msg {err=msg};lock.unlock()
    }
    func latest()->(Double,String){lock.lock();defer{lock.unlock()};return (gpuTime,err)}
    func readings()->[Double]{lock.lock();defer{lock.unlock()};return gpu}
}
final class MacGame:NSObject,NSApplicationDelegate,NSWindowDelegate,MTKViewDelegate {
    var window:NSWindow!
    var view:PlayView!
    let session:Session
    let inflight=DispatchSemaphore(value:3)
    let audio=AudioBus()
    private var last=ProcessInfo.processInfo.systemUptime
    private var submitted=0
    private var first=true
    private var recentFPS:Double=60
    private var lastCPU:Double=0
    private var recorded=false
    private var hasLeft=false
    private let timing=FrameLog()
    private var tester:RoadTest?
    private var limit:Int=0
    private var logDir:URL?
    private var autoStart=false
    private var simBank:Double=0
    private var savedSmoke=false
    private var hertz=60
    private var targetHz=60
    private var requestedHz=0
    init(_ session:Session,flags:Options){
        self.session=session
        requestedHz=flags.int("--display-hz",0)
        if flags.has("--smoke") {
            limit=max(120,flags.int("--smoke",420));logDir=flags.out
            autoStart=true
        }
        if flags.has("--benchmark-window") {limit=max(240,flags.int("--benchmark-window",1200));logDir=flags.out;autoStart=true}
        super.init()
        if flags.has("--controller-check") {
            session.start();session.game.automatic=false
            session.padPanel.visible=true
            session.padPanel.report=flags.out
        }
        if flags.has("--mute") {session.ui.audio=false}
        session.ui.quality=clamp(flags.int("--quality",1),0,session.ui.supportsRT ? 3:2)
    }
    func applicationDidFinishLaunching(_ notification:Notification) {
        NSApp.setActivationPolicy(.regular)
        timing.record=autoStart
        if autoStart {
            let seconds=max(15,Double(limit)/20)
            DispatchQueue.main.asyncAfter(deadline:.now()+seconds){[weak self] in
                guard let self,!self.recorded,let dir=self.logDir else{return}
                let report="Display-link test timed out after \(Int(seconds))s. Delivered \(self.submitted) frames. Display asleep: \(CGDisplayIsAsleep(CGMainDisplayID()) != 0). No display FPS result."
                print(report)
                try? report.write(to:dir.appendingPathComponent("display-timeout.txt"),atomically:true,encoding:.utf8)
                NSApp.terminate(nil)
            }
        }
        let rect=NSRect(x:0,y:0,width:1280,height:720)
        let mask:NSWindow.StyleMask=[.titled,.closable,.miniaturizable,.resizable]
        window=NSWindow(contentRect:rect,styleMask:mask,backing:.buffered,defer:false)
        window.title="Hard Shoulder FM"
        window.appearance=NSAppearance(named:.darkAqua)
        window.delegate=self
        window.backgroundColor=NSColor(calibratedRed:0.044,green:0.079,blue:0.113,alpha:1)
        window.acceptsMouseMovedEvents=true
        window.contentMinSize=NSSize(width:800,height:450)
        window.collectionBehavior=[.fullScreenPrimary]
        window.isReleasedWhenClosed=false
        view=PlayView(frame:rect,device:session.composer.d)
        view.host=self
        paceDisplay()
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly=true
        view.isPaused=false
        view.enableSetNeedsDisplay=false
        view.autoResizeDrawable=true
        view.layer?.isOpaque=true
        window.contentView=view
        if let screen=window.screen {
            let avail=screen.visibleFrame.size
            let scale=min(1,min((avail.width-60)/1280,(avail.height-76)/720))
            window.setContentSize(NSSize(width:scale*1280,height:scale*720))
        }
        window.center()
        let main=NSMenu(), app=NSMenuItem()
        main.addItem(app)
        let sub=NSMenu();app.submenu=sub
        sub.addItem(withTitle:"Toggle Full Screen",action:#selector(NSWindow.toggleFullScreen(_:)),keyEquivalent:"f")
        sub.addItem(.separator())
        sub.addItem(withTitle:"Quit Hard Shoulder FM",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        NSApp.mainMenu=main
        session.quit={NSApp.terminate(nil)}
        if autoStart {
            session.start();session.game.automatic=false;session.ui.timing=true
            tester=RoadTest(session.game,part:"intro")
        }
        if session.ui.audio || !autoStart {
            do {try audio.begin();session.game.sound={ [weak self] in self?.audio.notify($0)}}
            catch {session.toast("Audio unavailable");print(error)}
        }
        view.delegate=self
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps:true)
        last=ProcessInfo.processInfo.systemUptime
    }
    func paceDisplay(){
        hertz=max(1,window.screen?.maximumFramesPerSecond ?? 60)
        // Some fixed-refresh panels round 60 down. Ask for a whole divisor at or above 60.
        let division=max(1,hertz/60)
        targetHz=requestedHz>0 ? requestedHz:Int(ceil(Double(hertz)/Double(division)))
        view.preferredFramesPerSecond=targetHz
        recentFPS=Double(targetHz)
    }
    func windowDidChangeScreen(_ notification:Notification){if view != nil {paceDisplay()}}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
    func applicationWillTerminate(_ notification:Notification){
        if !hasLeft {hasLeft=true;session.leave();audio.end()}
    }
    func windowDidResignKey(_ notification:Notification) {
        session.held.removeAll()
        if !autoStart && session.canPause {session.show(.pause)}
    }
    func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
    func draw(in view:MTKView) {
        guard !recorded, let surface=view.currentDrawable else{return}
        let now=ProcessInfo.processInfo.systemUptime
        let delta=now-last;last=now
        if delta>0 && delta<1 {recentFPS=recentFPS*0.94+min(180,1/delta)*0.06}
        let slot=submitted%3
        inflight.wait()
        let submittedAt=ProcessInfo.processInfo.systemUptime
        guard let cb=session.composer.renderer.queue.makeCommandBuffer() else {inflight.signal();return}
        do {
            if let tester {
                let measured=min(max(delta,0.0002),0.08)
                simBank+=measured
                session.syncHallClock(audio.slipwayPosition(),frameTime:now,lag:simBank)
                while simBank>=1.0/60 && !tester.finished && tester.issue==nil {
                    let input=tester.tick(session.game)
                    session.lastPose=session.game.state
                    session.game.step(1/60,input)
                    if session.lastDriving != session.game.state.driving {session.camera.recenter(session.game);session.lastDriving=session.game.state.driving}
                    simBank-=1.0/60
                }
                session.interpolate(simBank)
                session.view=session.camera.update(session.game,Float(measured))
                session.ui.seconds+=Float(measured)
            } else {
                session.padPanel.focused=window.isKeyWindow
                session.pollPad(window.isKeyWindow ? PadSample.read():nil,delta)
                session.update(first ? 0.016667:delta,slipway:audio.slipwayPosition(),frameTime:now)
            }
            audio.update(session.game,session.ui,session.view)
            let (gpu,error)=timing.latest()
            if !error.isEmpty {throw GameError.message(error)}
            if submitted%20==0 {
                let q=session.ui.preset
                session.ui.stat=String(format:"%d FPS  CPU %.2f  GPU %.2f ms   %dx%d   %@",Int(recentFPS),lastCPU,gpu,q.width,q.height,q.ray ? "RT":"RASTER")
            }
            let scene=session.composer.renderer
            try session.draw(cb,slot,sync:first)
            first=false
            try session.composer.present(cb,surface.texture)
            let sem=inflight,log=timing
            cb.addCompletedHandler{ b in
                log.add(max(0,b.gpuEndTime-b.gpuStartTime)*1000,b.error?.localizedDescription)
                sem.signal()
            }
            if limit>0 {
                let n=submitted
                surface.addPresentedHandler { drawable in
                    log.notePresentation(n,drawable.presentedTime)
                }
            }
            cb.present(surface)
            lastCPU=(ProcessInfo.processInfo.systemUptime-submittedAt)*1000
            if limit>0 {timing.times.append(delta*1000);timing.cpu.append(lastCPU)}
            submitted+=1
            cb.commit()
            if session.padPanel.saveFrame,let directory=session.padPanel.report {
                session.padPanel.saveFrame=false
                cb.waitUntilCompleted()
                let output=session.composer.frame
                try? writePNG(pixels(output),output.width,output.height,directory.appendingPathComponent("controller.png"))
            }
            if session.takingSurvey {
                cb.waitUntilCompleted()
                session.developSurvey()
            }
            let take=session.photoRequested
            if take || (limit>0 && submitted==limit-15 && !savedSmoke) {
                cb.waitUntilCompleted()
                let name="Roadside-"+String(Int(Date().timeIntervalSince1970*1000))+".png"
                let dir=take ? session.game.saves.dir.appendingPathComponent("Photos"):logDir!
                let target=dir.appendingPathComponent(take ? name:"window-frame.png")
                try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
                let output=session.composer.frame
                try writePNG(pixels(output),output.width,output.height,target)
                savedSmoke=true
                if take {session.photoRequested=false;session.toast("Photo saved to the road book")}
            }
            if limit>0 && submitted>=limit {
                cb.waitUntilCompleted()
                recorded=true
                let gpu=timing.readings()
                let start=min(65,limit/3),end=min(min(timing.times.count,gpu.count),limit-18)
                let range=start..<end
                let intervals=Array(timing.times[range])
                let timestamps=timing.presentations()
                let display=PresentationSamples(timestamps,range)
                let shown=display.intervals
                let outputHz=display.cadence>0 ? String(format:"%.2f Hz",display.cadence):"unavailable"
                var report="frame,in_sample,callback_ms,cpu_ms,gpu_ms,display_seconds_from_first\n"
                let origin=timestamps.values.filter{$0>0 && $0.isFinite}.min() ?? 0
                for i in timing.times.indices {
                    let stamp=timestamps[i].map{$0>0 ? String($0-origin):"dropped"} ?? ""
                    let ms=gpu.indices.contains(i) ? String(gpu[i]):""
                    report+="\(i+1),\(range.contains(i)),\(timing.times[i]),\(timing.cpu[i]),\(ms),\(stamp)\n"
                }
                try report.write(to:logDir!.appendingPathComponent("display-\(session.ui.quality).csv"),atomically:true,encoding:.utf8)
                let details="""
                MTKView / actual Mac window • \(scene.device.name)
                \(session.ui.preset.name) • internal \(session.composer.frame.width)x\(session.composer.frame.height) • drawable \(surface.texture.width)x\(surface.texture.height)
                \(submitted) presented buffers, \(intervals.count) measured after warm-up, target \(targetHz) Hz • screen maximum \(hertz) Hz
                frame interval \(describe(intervals))
                CPU update + command encode \(describe(Array(timing.cpu[range])))
                GPU command buffer \(describe(Array(gpu[range])))
                Mean observed MTKView callback cadence \(String(format:"%.2f",1000*Double(intervals.count)/intervals.reduce(0,+))) Hz
                Samples >20 ms \(intervals.filter{$0>20}.count)   >33.4 ms \(intervals.filter{$0>33.4}.count)
                Metal drawable presentation cadence \(outputHz) over \(shown.count) intervals • \(display.dropped) dropped • \(display.missing) missing timestamps • \(display.skips) non-increasing
                Display interval \(describe(shown))
                Display intervals >20 ms \(shown.filter{$0>20}.count)   >33.4 ms \(shown.filter{$0>33.4}.count)
                GPU allocation \(scene.device.currentAllocatedSize) bytes • phys_footprint \(footprint()) bytes
                Streamed \(scene.stream.generated) tile meshes • missing centre frames \(scene.stream.missingCentre)
                Input replay \(tester?.issue ?? "running normally") • last position \(session.game.state.pos)
                """
                print(details)
                let file="window-"+String(session.ui.quality)+".txt"
                try details.write(to:logDir!.appendingPathComponent(file),atomically:true,encoding:.utf8)
                DispatchQueue.main.async {NSApp.terminate(nil)}
            }
        } catch {
            recorded=true;inflight.signal()
            print("Display error",error)
            if let logDir {try? error.localizedDescription.write(to:logDir.appendingPathComponent("failure.txt"),atomically:true,encoding:.utf8)}
            DispatchQueue.main.async {NSApp.terminate(nil)}
        }
    }
}
