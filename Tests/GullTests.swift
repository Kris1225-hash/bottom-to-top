import Foundation
import simd

extension Assemblies {
    static func roosts(_ c:Catalog,_ models:ArtLibrary)throws {
        func check(_ ok:Bool,_ reason:String)throws {
            if !ok {throw GameError.message("At the water's edge • "+reason)}
        }
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/CoastSaves")))
        g.fresh();g.automatic=false;g.routeEnabled=false
        let birds=g.gulls
        let rests=birds.places.flatMap(\.rests)
        let quay=rests.filter {FishQuay.gullFeet.contains($0.feet)}
        try check(birds.places.count==9 && rests.count==13 && quay.count==3 &&
                  Set(quay.map(\.feet))==Set(FishQuay.gullFeet),"missing roosts")
        let arm=GullRig.shoulder,tip=GullRig.wrist
        let flying=models["gull",0]!,resting=models["quaygull",0]!
        try check(flying.parts.count==6 && resting.parts.count==2,"rig")
        for lod in 0...2 {
            let model=models["gull",lod]!
            let ends=model.parts.flatMap {part in
                part.pieces.flatMap{$0.faces}.flatMap{[$0.a.x+part.pivot.x,$0.b.x+part.pivot.x,$0.c.x+part.pivot.x]}
            }
            try check(abs(ends.max()!-ends.min()!-GullRig.span)<0.002,"wingspan, level \(lod)")
        }
        var total=0,least:Float=1000,worst:Float=0,fastest:Float=0
        for bank in birds.places {
            try check(bank.flying.count==4,"missing orbit")
            for perch in bank.rests {
                var a=perch,arrived=false,triggers=0
                let dt:Float=1/60
                for i in 0..<3600 {
                    // Do not let them settle as long as the player stands underneath.
                    let present=i<1230
                    let who=xz(perch.feet)+(present ? .zero:V2(-52,14))
                    let (pose,start)=a.update(dt,Float(i)*dt,who,3,false)
                    if start {triggers+=1}
                    fastest=max(fastest,length(pose.velocity))
                    if pose.standing && i>60 {
                        try check(!present && pose.p==perch.feet,"early or displaced landing on \(bank.place)")
                        arrived=true;break
                    }
                    if pose.standing {continue}
                    total+=1
                    let port=pose.wing("armR",arm)
                    let wrist=pose.wing("tipR",tip)
                    let gap=distance(port.at(tip-arm),wrist.p)
                    worst=max(worst,gap)
                    try check(pose.stroke >= -0.456 && pose.stroke<0.716 && abs(pose.flex)<0.472,"broken wing")
                    if i%3==0 {
                        let q=pose.p
                        least=min(least,q.y-c.contactY(xz(q)))
                        let wingtip=wrist.at(V3(0.395,-0.016,-0.158))
                        let span=distance(q,wingtip)
                        try check(span>0.62 && span<0.80 && gap<0.005,"shoulder and wrist at \(bank.place)")
                    }
                }
                try check(arrived && triggers==1,"failed to settle at \(bank.place)")
            }
        }
        print("Gulls • \(total) poses • speed \(fastest) m/s • minimum centre clearance \(least) m • wrist error \(worst) m")
        try check(least>0.18 && fastest<14,"clearance or velocity spike")
        // A horn at twelve metres launches both birds. Sound moves with
        // the view. The inactive area has neither any calls nor any birds.
        let beach=birds.places[0]
        let at=xz(beach.rests[0].feet)
        g.state.pos=at+V2(12,0);g.hornClock=0
        birds.step(g,1/60)
        try check(birds.birds.count==6 && birds.birds.prefix(2).allSatisfy{$0.standing},"undisturbed")
        let serial=birds.serial
        g.step(1/60,Control(horn:true))
        try check(birds.perches.allSatisfy{$0.airborne} && birds.kind==1 && birds.serial==serial+1,"horn response")
        let front=GullMic(g,Viewpoint(eye:.zero,target:V3(0,0,1)))
        let back=GullMic(g,Viewpoint(eye:.zero,target:V3(0,0,-1)))
        try check(front.pan < -0.8 && back.pan>0.8 && front.gain>0.3 && front.serial==birds.serial,"listener")
        g.state.pos=V2(4000,25000);birds.step(g,1/60)
        try check(birds.birds.isEmpty && birds.perches.isEmpty && GullMic(g,nil).gain==0,"inland")
        for d in c.world.districts {
            for returning in [false,true] {
                var trip=Passage(plan:d,returning:returning)
                for i in 0...120 {
                    trip.elapsed=trip.total*Float(i)/120
                    g.passage=trip;g.state.clock=trip.elapsed
                    birds.step(g,1/60)
                    try check(birds.birds.count==4 && birds.birds.allSatisfy {
                        abs(dot(xz($0.p)-trip.boat,right(trip.direction)))>8 && $0.p.y>4
                    },"funnel clearance near \(d.port)")
                }
                g.passage=nil;birds.step(g,1/60)
            }
        }
        g.fresh()
        try check(birds.caller==nil && birds.birds.isEmpty && birds.active==nil,"clean restart")
        print("PASS • ten takeoffs and returns, a car horn, stereo image, both ferry directions and inland silence")
    }
}
