import Foundation
import Metal
import simd

extension QA {
    func headlamps()throws {
        guard r.ray != nil else {throw GameError.message("Lamp test needs the ray pipeline")}
        s.start()
        s.photoRequested=true
        s.ui.quality=3
        log("Hard Shoulder FM • \(r.device.name) • RT from render \(r.device.supportsRaytracingFromRender)")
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

extension QA {
    // Toggle just the finite segments from a visible fragment to a
    // streetlight. Compare ungraded BGRA data, before bloom or anti-aliasing.
    func streetlights()throws {
        guard r.ray != nil else {throw GameError.message("No Metal ray pipeline")}
        s.start();s.photoRequested=true;s.ui.quality=3
        g.fresh();g.routeEnabled=false
        g.state.hours=22.67;g.state.clock=3.21;g.state.wet=0.22
        let w=g.world,m=w.place("h6s",-51,-2),f=m.f,x=right(f)
        func pt(_ a:Float,_ h:Float,_ b:Float)->V3 {w.groundPoint(m.p+x*a+f*b,h)}
        var car=g.state.parked.removeFirst()
        car.p=m.p;car.yaw=yawOf(f);car.model = .coupe;car.color=car.model.paint
        g.enter(car)
        g.step(1/60,Control())
        s.view=Viewpoint(eye:pt(3.4,2.2,-8.4),target:pt(-1,2.9,8.5),fov:0.8)
        log("Hard Shoulder FM • \(r.device.name) • ray queries from render \(r.device.supportsRaytracingFromRender)")
        func capture(_ name:String,_ skip:Bool=false)throws->Data {
            _=try frame(name,sync:true,omitStreet:skip)
            return pixels(s.composer.color)
        }
        func check(_ a:Data,_ b:Data,_ title:String)throws->Int {
            var dark=0,light=0,maximum=0
            var diff=Data(repeating:255,count:a.count)
            for j in stride(from:0,to:a.count,by:4) {
                let delta0=Int(a[j])-Int(b[j]),delta1=Int(a[j+1])-Int(b[j+1]),delta2=Int(a[j+2])-Int(b[j+2])
                let change=max(delta0,delta1,delta2)
                dark+=change>0 ? 1:0;light+=min(delta0,delta1,delta2)<0 ? 1:0
                maximum=max(maximum,change)
                let channel=UInt8(clamping:change*4)
                diff[j]=channel;diff[j+1]=channel;diff[j+2]=channel
            }
            log("\(title) • \(dark) darker • \(light) brighter • max channel change \(maximum)/255")
            guard light==0 else {throw GameError.message("Street occlusion made a surface brighter")}
            if dark>0 {
                try writePNG(diff,s.composer.color.width,s.composer.color.height,out.appendingPathComponent(title+"-mask.png"))
            }
            return dark
        }
        let a=try capture("street-fill",true),b=try capture("street-rays")
        let changed=try check(a,b,"night")
        let lights=r.stream.batches(s.view,s.ui.preset).casters.flatMap{$0.lamps}
        guard let pole=lights.min(by:{distance($0,s.view.eye)<distance($1,s.view.eye)}) else {throw GameError.message("No visible streetlights")}
        log(String(format:"Nearest streamed bulb %.2f, %.2f, %.2f",pole.x,pole.y,pole.z))
        let frames=clamp(opt.int("--frames",240),0,4000)
        if frames>0 {
            var cpu=[[Double](),[Double]()],gpu=cpu
            for j in 0..<(2*frames+80) {
                let index=(j ^ (j>>1)) & 1
                let pair=try autoreleasepool {try frame(omitStreet:index==0)}
                if j>=80 {cpu[index].append(pair.0);gpu[index].append(pair.1)}
            }
            log("ABBA • \(frames) per condition after 80 warm-ups")
            for index in [0,1] {
                log("Lamp shadows \(index==1 ? "on":"off") • CPU encode "+describe(cpu[index]))
                log("Lamp shadows \(index==1 ? "on":"off") • GPU "+describe(gpu[index]))
            }
        }
        s.view=Viewpoint(eye:pt(5.8,8.4,-8.4),target:pt(-2,0,3.2),fov:1.17)
        let overhead=try check(capture("above-fill",true),capture("above-rays"),"above")
        g.state.hours=12;g.state.wet=0
        let noon=try check(capture("",true),capture("sun"),"day")
        try saveLog("streetlights.txt")
        guard min(changed,overhead)>400,noon==0 else {throw GameError.message("Insufficient night shadow coverage or daylight changed")}
        log("PASS • shadows at street level and from overhead, dry noon bit-identical")
        try saveLog("streetlights.txt")
    }
}
