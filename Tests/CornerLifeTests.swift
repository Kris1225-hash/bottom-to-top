import Foundation
import simd

enum CornerLifeTests {
    static func run(_ c:Catalog) {
        var failed=0,checks=0
        func check(_ ok:Bool,_ name:String) {
            print((ok ? "ok   ":"FAIL ")+name);checks+=1
            if !ok {failed+=1}
        }
        var cadence=CornerLife()
        var heard=Set<String>()
        for i in 0..<6 {
            let now=Float(i)*160+1
            cadence.begin("cornwall",[UInt(i*2+1),UInt(i*2+2)],now)
            if let line=cadence.speech {
                heard.insert(line.text+" "+line.words[1])
                let ends=line.ends
                cadence.advance(ends)
                check(cadence.speech?.speaker==UInt(i*2+2) && cadence.speech?.fade(ends)==0,
                      "second voice takes its own turn after a short pause")
                cadence.advance(ends+5)
            }
        }
        check(heard.count==6,"all six local exchanges play before a repeat")
        cadence.begin("horn",[99],1000,reaction:.horn)
        check(!cadence.ready(1001) && !cadence.rested(99,1020) && cadence.rested(98,1020),
              "street cooldown and per-speaker rest are independent")

        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/CornerLifeTests",isDirectory:true)))
        guard let road=g.world.roads.first(where:{$0.a=="truron" && $0.b=="carland"}),
              let z=g.catalog.zebras[road.id] else {check(false,"Truro road fixture");exit(1)}
        let ref=LaneRef(id:road.id),side=road.style.width*0.5+1.5
        guard let at=stride(from:max(12,z.s-49),to:min(road.meters-10,z.s+49),by:1).first(where:{ station in
            abs(station-z.s)>6 && [-5,-2,0,2,5].allSatisfy { delta in
                let p=road.sample(station+Float(delta),offset:side).p
                return c.clearForFoot(p,0.7) && !g.floorHazard(p) && g.world.pedestrianEdge(p)>0.7
            }
        }) else {check(false,"clear Truro pavement fixture");exit(1)}
        let spot=road.sample(at,offset:side)
        let f=spot.f,r=right(f),dt:Float=1/60
        func reset(_ p:V2) {
            g.fresh();g.automatic=false;g.crowdClock=300;g.showIntro=0
            g.state.parked=[];g.state.pos=p;g.state.yaw=yawOf(f)
            var diary=PennyDiary()
            diary.intro=true;diary.sign=true;g.state.pennyBook=diary
        }
        func person(_ offset:Float,_ coat:Int,_ pace:Float=0)->Walker {
            let p=road.sample(at+offset,offset:side)
            return Walker(ref:ref,s:at+offset,p:p.p,yaw:yawOf(p.f),phase:0,pace:pace,timer:40,
                          clothing:coat,side:side,height:1,nextCross:60)
        }

        reset(spot.p-f*0.9+r*1.05)
        g.people=[person(-1.45,7,0.84),person(0.65,16,0.84)]
        let before=g.people.map{$0.p}
        for _ in 0..<95 {g.step(dt,Control())}
        check(g.corners.speech==nil,"walking by without lingering does not start a conversation")
        for _ in 0..<70 {g.step(dt,Control())}
        let active=g.corners.speech
        check(active?.actors.count==2 && active?.reaction==nil && g.people[0].p != before[0] &&
              g.people[1].p != before[1],"lingering starts a two-person exchange without stopping their walk")
        if let speaker=active?.speaker,let w=g.cornerPose(speaker) {
            g.people.insert(person(6,5),at:0)
            check(g.cornerPose(speaker)?.p==w.p && g.cornerGlance(w) != nil,"a live speaker follows identity across index changes")
            g.people.removeAll{$0.cornerID==speaker}
            g.step(dt,Control())
            check(g.corners.speech==nil,"removing the speaker clears the subtitle")
        } else {check(false,"stable live speaker in fixture")}

        reset(spot.p-f*2.75+r*0.91)
        g.people=[person(0,15)]
        for _ in 0..<100 where g.corners.speech==nil {g.step(dt,Control(run:true,movement:f))}
        check(g.corners.speech?.reaction == .sprint,"a close sprint can draw a reaction without contact")
        reset(spot.p-f*1.35)
        g.people=[person(0,15)]
        for _ in 0..<96 where g.corners.speech==nil {g.step(dt,Control(movement:f))}
        check(g.corners.speech?.reaction == .bump && g.state.law.level==0,"a genuine walking bump gets a bark and no police effect")

        reset(spot.p-f*4)
        g.enter(Parked(id:25001,p:g.state.pos,yaw:yawOf(f),model:.hatch,color:0))
        g.transfer=nil
        g.people=[person(0,14),person(-7,12)]
        g.step(dt,Control(horn:true))
        let bark=g.corners.speech
        check(bark?.reaction == .horn && bark?.speaker==g.people[0].cornerID,"a horn addresses the live pedestrian ahead")
        for _ in 0..<400 {g.step(dt,Control(horn:true))}
        check(g.corners.speech==nil,"holding the horn does not queue another bark")
        g.corners.begin("horn",[g.people[0].cornerID],g.state.clock+100,reaction:.horn)
        g.wanted(1,"Fixture")
        g.step(dt,Control())
        check(g.corners.speech==nil,"a wanted incident clears ambient speech")

        reset(spot.p-f*3.4)
        g.enter(Parked(id:25002,p:g.state.pos,yaw:yawOf(f),model:.hatch,color:0))
        g.state.speed=5.8;g.people=[person(0,15)]
        for _ in 0..<60 where g.corners.speech==nil {g.step(dt,Control(gas:0.45))}
        check(g.corners.speech?.reaction == .car,"a car entering the pedestrian's space draws a local reaction")

        let approach=g.carSample(ref,z.s-10)
        reset(approach.p)
        g.enter(Parked(id:25003,p:approach.p,yaw:yawOf(approach.f),model:.hatch,color:0))
        let verge=z.point(z.half+1.27)
        var crossing=Walker(ref:ref,s:z.s,p:verge,yaw:yawOf(-right(z.f)),phase:0,pace:1.5,
                            timer:10,clothing:1,side:z.half+1.27,height:1)
        crossing.kerb=Kerb(sign:1,wait:0.2)
        g.people=[crossing];g.state.speed=4.4
        for _ in 0..<160 where g.corners.speech==nil {g.step(dt,Control(brake:true))}
        check(g.corners.speech?.reaction == .kindness && g.people[0].kerb?.crossing==true,
              "a deliberate stop earns a crossing reaction from the pedestrian who was waiting")

        reset(spot.p-f*0.9+r*1.05)
        g.people=[person(-1.45,7),person(0.65,16)]
        g.showIntro=60
        for _ in 0..<220 {g.step(dt,Control())}
        check(g.corners.speech==nil && g.corners.pair.isEmpty,"intro suppresses idle conversation")
        g.showIntro=0
        var broadcast=AirStory()
        broadcast.queue=[AirLine("jo","A fixture line.")]
        broadcast.remaining=30
        g.state.story=broadcast
        for _ in 0..<220 {g.step(dt,Control())}
        check(g.corners.speech==nil && g.corners.pair.isEmpty,"on-air dialogue takes priority")
        g.resetScene()
        check(g.corners.speech==nil && g.corners.pair.isEmpty && g.corners.identity==0,"scene reset removes speech and ephemeral actor state")
        print("\(checks-failed) corner checks • \(failed) failed")
        if failed>0 {exit(1)}
    }
}
