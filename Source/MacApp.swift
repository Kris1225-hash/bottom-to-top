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
        case 49:return "space"
        case 53:return "escape"
        case 96:return "f5"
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
        session.held.insert(key)
        if !e.isARepeat || (session.ui.page != .play && ["up","down","left","right"].contains(key)){session.press(key)}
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
    override func rightMouseDragged(with e:NSEvent){mouseDragged(with:e)}
    override func scrollWheel(with e:NSEvent){host?.session.scroll(Float(e.scrollingDeltaY))}
}
final class FrameLog {
    private let lock=NSLock()
    private var gpuTime=0.0
    private var err=""
    var times=[Double](),cpu=[Double](),gpu=[Double]()
    func add(_ ms:Double,_ msg:String?){
        lock.lock();gpuTime=ms;gpu.append(ms);if let msg {err=msg};lock.unlock()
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
    private var savedSmoke=false
    init(_ session:Session,flags:Options){
        self.session=session
        if flags.has("--smoke") {
            limit=max(120,flags.int("--smoke",420));logDir=flags.out
            autoStart=true
        }
        if flags.has("--benchmark-window") {limit=max(240,flags.int("--benchmark-window",1200));logDir=flags.out;autoStart=true}
        super.init()
        if flags.has("--mute") {session.ui.audio=false}
        session.ui.quality=clamp(flags.int("--quality",1),0,session.ui.supportsRT ? 3:2)
    }
    func applicationDidFinishLaunching(_ notification:Notification) {
        NSApp.setActivationPolicy(.regular)
        let rect=NSRect(x:0,y:0,width:1280,height:720)
        let mask:NSWindow.StyleMask=[.titled,.closable,.miniaturizable,.resizable]
        window=NSWindow(contentRect:rect,styleMask:mask,backing:.buffered,defer:false)
        window.title="Bottom to Top"
        window.appearance=NSAppearance(named:.darkAqua)
        window.delegate=self
        window.backgroundColor=NSColor(calibratedRed:0.044,green:0.079,blue:0.113,alpha:1)
        window.acceptsMouseMovedEvents=true
        window.contentMinSize=NSSize(width:800,height:450)
        window.collectionBehavior=[.fullScreenPrimary]
        window.isReleasedWhenClosed=false
        view=PlayView(frame:rect,device:session.composer.d)
        view.host=self
        view.preferredFramesPerSecond=60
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
        sub.addItem(withTitle:"Quit Bottom to Top",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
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
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
    func applicationWillTerminate(_ notification:Notification){
        if !hasLeft {hasLeft=true;session.leave();audio.end()}
    }
    func windowDidResignKey(_ notification:Notification) {
        session.held.removeAll()
        if !autoStart && session.ui.page == .play && session.game.mode == .street {session.show(.pause)}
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
                if !tester.finished && tester.issue==nil {
                    let input=tester.tick(session.game)
                    session.game.step(1/60,input)
                    if session.lastDriving != session.game.state.driving {session.camera.recenter(session.game);session.lastDriving=session.game.state.driving}
                }
                session.view=session.camera.update(session.game,1/60)
                session.ui.seconds+=1/60
            } else {session.update(first ? 0.016667:delta)}
            audio.update(session.game,session.ui)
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
            cb.present(surface)
            lastCPU=(ProcessInfo.processInfo.systemUptime-submittedAt)*1000
            if limit>0 {timing.times.append(delta*1000);timing.cpu.append(lastCPU)}
            submitted+=1
            cb.commit()
            let take=session.photoRequested
            if take || (limit>0 && submitted==limit-15 && !savedSmoke) {
                cb.waitUntilCompleted()
                let name="Roadside-"+String(Int(Date().timeIntervalSince1970))+".png"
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
                let details="""
                MTKView / actual Mac window • \(scene.device.name)
                \(session.ui.preset.name) • internal \(session.composer.frame.width)x\(session.composer.frame.height) • drawable \(surface.texture.width)x\(surface.texture.height)
                \(submitted) presented buffers, \(intervals.count) measured after warm-up, target 60 Hz
                frame interval \(describe(intervals))
                CPU update + command encode \(describe(Array(timing.cpu[range])))
                GPU command buffer \(describe(Array(gpu[range])))
                Mean observed MTKView callback cadence \(String(format:"%.2f",1000*Double(intervals.count)/intervals.reduce(0,+))) Hz
                Samples >20 ms \(intervals.filter{$0>20}.count)   >33.4 ms \(intervals.filter{$0>33.4}.count)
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
