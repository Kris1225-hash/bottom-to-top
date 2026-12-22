import Foundation
import Darwin

// Optional diagnostics for the serial packaged replay. Values on either
// side of a phase come from the same caller thread. Thread CPU excludes
// waits and the work of tile workers. GPU timestamps may overlap either
// clock, particularly when a driver schedules a buffer early.
struct FrameStamp {
    let wall:UInt64
    let cpu:UInt64
    init() {
        wall=clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
        cpu=clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
    }
    func elapsed(_ since:FrameStamp)->Double {Double(wall &- since.wall)*1e-6}
    func work(_ since:FrameStamp)->Double {Double(cpu &- since.cpu)*1e-6}
}
final class FrameProbe {
    enum Stage:Int,CaseIterable {
        case start,simulation,prepare,stream,actors,shadow,world,hud,submit,wait
    }
    private var marks=[FrameStamp](repeating:FrameStamp(),count:Stage.allCases.count)
    private(set) var serial=[Double]()
    private(set) var thread=[Double]()
    private(set) var encoding=[Double]()
    private(set) var commits=[Double]()
    private(set) var waits=[Double]()
    private(set) var csv="tick,frame,northing,uploads,pending,triangles,rt_triangles,blas,gpu_ms,serial_ms,thread_ms"
    private let everyFrame:Bool
    init(everyFrame:Bool=false) {
        self.everyFrame=everyFrame
        for phase in Stage.allCases.dropFirst() {
            csv+=",\(phase)_wall_ms,\(phase)_thread_ms"
        }
        csv+="\n"
    }
    @inline(__always) func mark(_ stage:Stage) {marks[stage.rawValue]=FrameStamp()}
    func collect(_ tick:Int,_ z:Float,_ stats:DrawStats,_ pending:Int,_ gpu:Double) {
        let a=marks[0],b=marks[Stage.hud.rawValue],c=marks[Stage.wait.rawValue]
        let wall=c.elapsed(a),work=c.work(a)
        let commit=marks[Stage.submit.rawValue]
        serial.append(wall);thread.append(work);encoding.append(b.elapsed(a))
        commits.append(commit.elapsed(b));waits.append(c.elapsed(commit))
        let frame=serial.count
        // Keep the first frames, regular samples and everything slower than
        // half a 60 Hz interval. Format text after all timed work including
        // the GPU wait and before the next tick. No PNG writes are timed.
        if !everyFrame && frame>3 && frame%120 != 0 && wall<1000.0/120 {return}
        csv+="\(tick),\(frame),\(z),\(stats.uploaded),\(pending),\(stats.triangles),\(stats.rtTriangles),\(stats.rtBLAS)"
        var values=[gpu,wall,work]
        for index in 1..<marks.count {
            let prev=marks[index-1],next=marks[index]
            values.append(next.elapsed(prev));values.append(next.work(prev))
        }
        csv+=values.map{String(format:",%.6f",$0)}.joined()+"\n"
    }
}

// Drawable callbacks can arrive on different threads, out of order, or
// carry a zero timestamp when the compositor did not display that frame.
// Preserve submission indices so consecutive frames and gaps stay distinct.
struct PresentationSamples {
    let requested:Int,missing:Int,dropped:Int,skips:Int
    let intervals:[Double]
    let cadence:Double
    init(_ samples:[Int:Double],_ range:Range<Int>) {
        var last:Double?,first:Double?,ordered=[Double]()
        var absent=0,zero=0,invalid=0
        for frame in range {
            guard let stamp=samples[frame] else {absent+=1;continue}
            guard stamp>0,stamp.isFinite else {zero+=1;continue}
            if let prior=last {
                if stamp<=prior {invalid+=1;continue}
                ordered.append((stamp-prior)*1000)
            }
            if first==nil {first=stamp}
            last=stamp
        }
        requested=range.count
        intervals=ordered;missing=absent;dropped=zero;skips=invalid
        if let a=first,let b=last,b>a {cadence=Double(ordered.count)/(b-a)}
        else {cadence=0}
    }
}
