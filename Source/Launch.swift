import AppKit
import ImageIO
import Metal
import Foundation
import simd

func describe(_ values:[Double])->String {
    let a=values.sorted()
    if a.isEmpty {return "no samples"}
    func p(_ t:Double)->Double {a[Int(Double(a.count-1)*t)]}
    return String(format:"mean %.3f  p50 %.3f  p95 %.3f  p99 %.3f  max %.3f ms",a.reduce(0,+)/Double(a.count),p(0.5),p(0.95),p(0.99),a.last!)
}
func footprint()->UInt64 {
    var info=task_vm_info_data_t()
    var size=mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.stride/MemoryLayout<integer_t>.stride)
    let result=withUnsafeMutablePointer(to:&info){
        $0.withMemoryRebound(to:integer_t.self,capacity:Int(size)){p in
            task_info(mach_task_self_,task_flavor_t(TASK_VM_INFO),p,&size)
        }
    }
    return result==KERN_SUCCESS ? info.phys_footprint:0
}
struct Options {
    var args:[String]=CommandLine.arguments
    func has(_ s:String)->Bool {args.contains(s)}
    func read(_ s:String,_ fallback:String="")->String {
        if let idx=args.firstIndex(of:s),idx+1<args.count,!args[idx+1].hasPrefix("--"){return args[idx+1]}
        return fallback
    }
    func int(_ key:String,_ fallback:Int)->Int {Int(read(key)) ?? fallback}
    var out:URL {URL(fileURLWithPath:read("--out","Build/Run"),isDirectory:true).standardizedFileURL}
}
@main enum Launch {
    static func main(){
        do {try boot()} catch {
            fputs("Hard Shoulder FM • \(error.localizedDescription)\n",stderr)
            exit(1)
        }
    }
    static func boot()throws {
        let options=Options()
        if options.has("--grid-bench") && !options.has("--bench") {
            throw GameError.message("Use --bench --grid-bench")
        }
        if options.has("--check-bundle") {
            // Run against the staged app. A duplicate model or a missing
            // photograph should never replace the last working build.
            let artwork=try ArtLibrary.bundled.get()
            guard let base=Bundle.main.resourceURL else {throw GameError.message("No resource directory")}
            guard GridLap.seedTimes.allSatisfy({$0 != nil}) else {throw GameError.message("Missing or invalid Split Club times")}
            let faces=base.appendingPathComponent("Cast.png")
            guard let plate=CGImageSourceCreateWithURL(faces as CFURL,nil),
                  let cast=CGImageSourceCreateImageAtIndex(plate,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary),
                  cast.width==cast.height,cast.width>=1024,CGImageSourceGetStatus(plate) == .statusComplete,
                  Set(Canvas.castIDs).count==16 else {throw GameError.message("Missing or damaged radio portraits")}
            let keys=Set(CoastCard.book.map(\.photo))
            guard keys.count==21 else {throw GameError.message("Invalid postcard IDs")}
            for key in keys.sorted() {
                let path=base.appendingPathComponent("Postcards/\(key).jpg")
                guard let file=CGImageSourceCreateWithURL(path as CFURL,nil),
                      let frame=CGImageSourceCreateImageAtIndex(file,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary),
                      frame.width==1024,frame.height==576,CGImageSourceGetStatus(file) == .statusComplete
                else {throw GameError.message("Missing or damaged postcard \(key)")}
            }
            print("Verified \(artwork.keys.count) model levels and \(keys.count) postcard prints plus both Split Club recordings")
            if options.has("--metal") {
                let catalog=Catalog(Network())
                let bank=SaveBank(Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Preflight"))
                let session=try Session(catalog,bank)
                let renderer=session.composer.renderer
                let rt=renderer.device.supportsRaytracing && renderer.device.supportsRaytracingFromRender
                if options.has("--require-metallibs") && rt {
                    let raster=try library(renderer.device,"World.metal")
                    guard raster.makeFunction(name:"raster_fragment") != nil else {
                        throw GameError.message("Missing fallback shader")
                    }
                }
                guard !rt || (renderer.ray != nil && renderer.glassRay != nil) else {
                    throw GameError.message("Staged Metal RT pipeline failed. "+renderer.warning)
                }
                session.game.automatic=false
                session.start()
                session.game.state.hours=22
                for quality in (rt ? [0,3]:[0]) {
                    let cb=try require(renderer.queue.makeCommandBuffer(),"No validation command buffer")
                    session.ui.quality=quality
                    try session.draw(cb,0,sync:true,forceWidth:640,forceHeight:360)
                    try finish(cb)
                    guard renderer.stats.triangles>0,quality != 3 || renderer.stats.rtTriangles>0 else {
                        throw GameError.message("Empty test render for "+session.ui.preset.name)
                    }
                    print("Verified staged \(session.ui.preset.name) frame • \(renderer.stats.triangles) triangles")
                }
            }
            return
        }
        let testing=["--wick","--lot","--quay","--rail","--biscuits","--knockdown","--press","--meridian","--tickets","--box","--doo","--clyde","--corners","--penny","--pad-edges","--gulls","--control","--kite-proof","--kite","--home","--headland","--blues","--double","--panels","--workshop","--lifts","--story","--bus","--bus-plates","--long-cut","--prints","--plover","--darts","--kessock","--market","--soundings","--pilot","--flowers","--doors","--cockpit","--wildlife","--forge","--grid","--streetlights","--weather","--field","--walking","--headlamps","--album","--studio","--controller-check","--smoke","--lookbook","--benchmark-window","--gallery","--crossings","--verify","--bench","--clip","--audit","--record"].contains(where:options.has)
        if testing {try FileManager.default.createDirectory(at:options.out,withIntermediateDirectories:true)}
        let bank=SaveBank(testing ? options.out.appendingPathComponent("TestProfile"):nil)
        let c=Catalog(Network()),session=try Session(c,bank)
        let r=session.composer.renderer
        if !r.warning.isEmpty {print(r.warning)}
        if options.has("--lot") && !options.has("--clip") {try QA(session,options).lotTicket();return}
        if options.has("--wick") {try QA(session,options).morningJourney();return}
        if options.has("--quay") {try QA(session,options).fishQuay();return}
        if options.has("--rail") {try QA(session,options).clothes();return}
        if options.has("--biscuits") {try QA(session,options).biscuitTrip();return}
        if options.has("--knockdown") {try QA(session,options).knockdown();return}
        if options.has("--press") {try QA(session,options).paperRoute();return}
        if options.has("--meridian") {try QA(session,options).meridian();return}
        if options.has("--tickets") {try QA(session,options).ticketAudit();return}
        if options.has("--pad-edges") {try QA(session,options).padEdges();return}
        if options.has("--box") && !options.has("--clip") {try QA(session,options).boxOffice();return}
        if options.has("--doo") && !options.has("--clip") {try QA(session,options).dooProof();return}
        if options.has("--clyde") && !options.has("--clip") {try QA(session,options).clyde();return}
        if options.has("--penny") && !options.has("--clip") {try QA(session,options).arcade();return}
        if options.has("--gulls") {try QA(session,options).roosts();return}
        if options.has("--control") {try QA(session,options).controlRoom();return}
        if options.has("--home") && !options.has("--clip") {try QA(session,options).homeProof();return}
        if options.has("--headland") {try QA(session,options).headland();return}
        if options.has("--kite") || options.has("--kite-proof") {try QA(session,options).kiteStudy();return}
        if options.has("--blues") {try QA(session,options).blueLights();return}
        if options.has("--double") && !options.has("--clip") {try QA(session,options).doubleParked();return}
        if options.has("--panels") {try QA(session,options).panelWork();return}
        if options.has("--workshop") {try QA(session,options).workshop();return}
        if options.has("--lifts") {try QA(session,options).lifts();return}
        if options.has("--story") {try QA(session,options).onAir();return}
        if options.has("--bus") {try QA(session,options).serviceCheck();return}
        if options.has("--bus-plates") {try QA(session,options).boardingStudies();return}
        if options.has("--long-cut") {try QA(session,options).longCut();return}
        if options.has("--prints") {try QA(session,options).viewPrints();return}
        if options.has("--plover") {try QA(session,options).bicycleCheck();return}
        if options.has("--darts") {try QA(session,options).lastOrders();return}
        if options.has("--kessock") {try QA(session,options).kessock();return}
        if options.has("--market") {try QA(session,options).marketRun();return}
        if options.has("--soundings") {try QA(session,options).soundings();return}
        if options.has("--pilot") {try QA(session,options).pilotage();return}
        if options.has("--flowers") {try QA(session,options).flowers();return}
        if options.has("--doors") {try QA(session,options).doors();return}
        if options.has("--cockpit") {try QA(session,options).drivingSeat();return}
        if options.has("--wildlife") {try QA(session,options).wildlifeProof();return}
        if options.has("--forge") {try QA(session,options).forgeRun();return}
        if options.has("--grid") {try QA(session,options).gridSession();return}
        if options.has("--streetlights") {try QA(session,options).streetlights();return}
        if options.has("--weather") {try QA(session,options).showers();return}
        if options.has("--field") {try QA(session,options).fieldRecording();return}
        if options.has("--corners") {try QA(session,options).cornersProof();return}
        if options.has("--walking") {try QA(session,options).crossingProof();return}
        if options.has("--headlamps") {try QA(session,options).headlamps();return}
        if options.has("--album") {try QA(session,options).albumProof();return}
        if options.has("--studio") {try QA(session,options).studios();return}
        if options.has("--lookbook") {try QA(session,options).lookbook();return}
        if options.has("--gallery") {try QA(session,options).gallery();return}
        if options.has("--crossings") {try QA(session,options).sail();return}
        if options.has("--verify") {try QA(session,options).verify();return}
        if options.has("--bench") {try QA(session,options).bench();return}
        if options.has("--clip") {try QA(session,options).clip();return}
        let app=NSApplication.shared
        let delegate=MacGame(session,flags:options)
        app.delegate=delegate
        withExtendedLifetime(delegate){app.run()}
    }
}
