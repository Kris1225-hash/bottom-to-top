import Foundation
import Metal
import simd

extension QA {
    func headlamps()throws {
        guard r.ray != nil else {throw GameError.message("Lamp test needs the ray pipeline")}
        s.start()
        s.photoRequested=true
        s.ui.quality=3
        log("Bottom to Top • \(r.device.name) • RT from render \(r.device.supportsRaytracingFromRender)")
        let m=g.world.place("h6s",-51,-2)
        let f=m.f,x=right(f),yaw=yawOf(f)
        func road(_ right:Float,_ ahead:Float)->V2 {m.p+x*right+f*ahead}
        func pt(_ right:Float,_ height:Float,_ ahead:Float)->V3 {
            let p=road(right,ahead)
            return v3(p,g.catalog.contactY(p)+height)
        }
        g.fresh()
        g.routeEnabled=false
        g.state.hours=22.67
        g.state.clock=3.21
        g.state.wet=0.64
        g.state.parked=[]
        g.enter(Parked(id:1,p:m.p,yaw:yaw,model:.coupe,color:Vehicle.coupe.paint))
        g.state.parked.append(Parked(id:2,p:road(-1.74,12.55),yaw:yaw-0.03,model:.van,color:0xe6dbc7))
        let lane=LaneRef(id:g.world.nearest(m.p).id)
        g.people=[Walker(ref:lane,s:m.s,p:road(1.15,11),yaw:yaw+1.35,phase:1.82,pace:1.41,timer:0,clothing:3,side:1,height:1.01)]
        s.view=Viewpoint(eye:pt(4.5,12.84,0.24),target:pt(0,0,12),fov:1.21)
        // Fix the whole scene. Only change the two shadow-query bits.
        func capture(_ key:String,_ omit:Int)throws->Data {
            _=try frame(key,sync:true,omitLampShadows:omit)
            // Compare the raw world target. Edge-aware smoothing can
            // sample different neighbours where a shadow edge appeared.
            return pixels(s.composer.color)
        }
        let neither=try capture("unshadowed",3)
        let left=try capture("left",2)
        let rightOnly=try capture("right",1)
        let both=try capture("paired",0)
        var dark=0,onlyLeft=0,onlyRight=0,overlap=0,brighter=0
        let width=s.composer.frame.width,height=s.composer.frame.height
        for i in stride(from:1,to:both.count,by:4) {
            let diff=Int(neither[i])-Int(both[i])
            if diff < -8 {brighter+=1}
            if diff<=8 {continue}
            dark+=1
            let a=Int(neither[i])-Int(left[i])>6,b=Int(neither[i])-Int(rightOnly[i])>6
            if a && b {overlap+=1}
            else if a {onlyLeft+=1}
            else if b {onlyRight+=1}
        }
        log("World pixels before anti-aliasing, both lamps traced vs neither • \(dark) pixels darker and \(brighter) brighter by >8 green")
        log("Left-only occlusion \(onlyLeft) px • right-only \(onlyRight) px • both \(overlap) px")
        let samples=clamp(opt.int("--frames",240),0,4000)
        if samples>0 {
            var cpu=[[Double](),[Double]()],gpu=cpu
            for i in 0..<(2*samples+80) {
                let k=(i ^ (i>>1)) & 1
                let (a,b)=try autoreleasepool {try frame(omitLampShadows:k==0 ? 3:0)}
                if i>=80 {cpu[k].append(a);gpu[k].append(b)}
            }
            log("\(width)×\(height) • \(samples) samples each • 80 warmups • ABBA • completed Metal command buffers")
            for k in [0,1] {
                log(k==0 ? "Lamp rays skipped":"Both beams traced")
                log("  CPU encode   "+describe(cpu[k]))
                log("  GPU          "+describe(gpu[k]))
            }
            log(String(format:"Physical footprint %.1f MiB • Metal %.1f MiB",Double(footprint())/1048576,Double(r.device.currentAllocatedSize)/1048576))
        }
        s.view=Viewpoint(eye:pt(3.4,2.2,-8.4),target:pt(-1,2.9,8.5),fov:0.8)
        try snap("chase")
        s.ui.quality=1
        try snap("touring")
        s.ui.quality=3
        g.traffic=[Traffic(ref:lane,s:m.s,speed:10,wanted:12,p:road(4.38,20.84),yaw:yaw+pi,model:.taxi,color:0x334153,lane:0)]
        g.brakeLights=true
        s.view=Viewpoint(eye:pt(1.42,1.21,-7.8),target:pt(0,2,6.5),fov:0.68)
        try snap("stopped")
        g.people=[]
        g.traffic=[]
        g.state.parked=[]
        g.brakeLights=false
        s.view=Viewpoint(eye:pt(2.8,2.2,-8.4),target:pt(-1,2.3,8.5),fov:0.8)
        try snap("h6")
        g.state.hours=12
        g.state.wet=0
        let day=try capture("dry",0),dayWithout=try capture("",3)
        guard day==dayWithout else {throw GameError.message("Daylight lighting changed with inactive headlights")}
        try saveLog("headlamps.txt")
        let tolerance=max(1,width*height/20000)
        guard dark>10*tolerance,overlap>tolerance,onlyLeft>tolerance,onlyRight>tolerance,brighter==0 else {
            throw GameError.message("The lamp-shadow control did not isolate both emitters")
        }
        log("PASS • each lamp casts a distinct shadow, dry noon is bit-identical")
        try saveLog("headlamps.txt")
    }
}
