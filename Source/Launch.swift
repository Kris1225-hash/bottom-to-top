import AppKit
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
            fputs("Bottom to Top • \(error.localizedDescription)\n",stderr)
            exit(1)
        }
    }
    static func boot()throws {
        let options=Options()
        let testing=["--album","--studio","--controller-check","--smoke","--lookbook","--benchmark-window","--gallery","--crossings","--verify","--bench","--clip","--audit","--record"].contains(where:options.has)
        if testing {try FileManager.default.createDirectory(at:options.out,withIntermediateDirectories:true)}
        let bank=SaveBank(testing ? options.out.appendingPathComponent("TestProfile"):nil)
        let c=Catalog(Network()),session=try Session(c,bank)
        let r=session.composer.renderer
        if !r.warning.isEmpty {print(r.warning)}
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
