import Foundation
import simd

enum SlipwayStoriesTests {
    typealias Check=(Bool,String)->Void
    private static func road()->SlipwayRoad {
        SlipwayRoad(clock:0,hours:16,tuned:true,drive:true,quiet:true,busy:false,parked:false,rainy:false,
                    besideBoat:false,contacts:0,escapes:0,penny:true,region:.yorkshire)
    }
    private static func step(_ s:inout SlipwayStory,_ r:inout SlipwayRoad,_ dt:Float=0.25) {
        r.clock+=dt
        s.advance(dt,r)
    }
    private static func setHeard(_ s:inout SlipwayStory,_ links:[SlipwayLink]) {
        for link in links {s.heard |= link.bit}
    }
    private static let boat=Array(SlipwayLink.allCases[0...10])
    private static let loudPart:[SlipwayLink]=[.loudLine,.loudTicket,.loudWho,.loudShug]
    private static let quietPart:[SlipwayLink]=[.quietLine,.quietPressure,.quietDrums,.quietTicket]

    static func run(_ c:Catalog,_ check:Check)throws {
        let spoken=Set(SlipwayLink.allCases.prefix(55).map(\.key))
        check(spoken.count==55 && spoken==Set(ClydeLinks.scenes.keys),"all 55 story links have exactly one stable saved key")
        check(SlipwayLink.hello.rawValue==0 && SlipwayLink.aerial.rawValue==21 &&
              SlipwayLink.quietFound.rawValue==43 && SlipwayLink.afterDress.bit==1<<54 &&
              SlipwayLink.horn.rawValue==59,"road-book bit assignments and band links are stable")
        check(SlipwayLink.allCases.allSatisfy { link in
            let lines=link.captions(false)
            return !lines.isEmpty && lines.count<=6 &&
                TapeCut(title:link.title,lines:lines).valid &&
                TapeCut(title:link.title,lines:link.captions(true)).valid
        },"every link has valid tape text, a known caption voice, and bounded length")
        check(AirLine("beattie","A soft egg").name=="MRS BEATTIE","Mrs Beattie's caption uses her full name")
        check(SlipwayLink.doors.captions(false).contains{$0.words.contains("There’s a fault with the doors.")} &&
              SlipwayLink.held.captions(false).contains{$0.words.contains("There’s a fault with the doors.")},
              "the last bus callback keeps the same wording")
        let herring=SlipwayLink.herring.captions(false)
        check(herring.filter{$0.words.contains("You told me you knew the way")}.map(\.voice)==["donnie","dot"],
              "Donnie and Dot use the same interruption")

        for loud in [false,true] {
            var show=SlipwayStory(loud:loud),r=road(),order=[SlipwayLink](),valid=true
            var twoAt:Int?,forkAt:Int?,stackAt:Int?,herringAt:Int?,runDelay:Float?,herringDelay:Float?
            var themes=[SlipwayLink:Float]()
            for _ in 0..<35_000 {
                r.hours=show.has(.traffic) ? 14:show.has(.ten) ? 22.55:16
                let old=show.heard
                step(&show,&r)
                if show.active == .run && runDelay==nil {runDelay=show.pause}
                if show.active == .herring && herringDelay==nil {herringDelay=show.pause}
                if show.active == .caller && show.line>0 {themes[.caller]=show.recordGain}
                if show.active == .herring && show.pause>0 {themes[.herring]=show.recordGain}
                if old != show.heard {
                    guard let link=SlipwayLink(rawValue:(show.heard & ~old).trailingZeroBitCount) else {break}
                    order.append(link)
                    if link == .two {twoAt=show.plays}
                    if link == .fork {forkAt=show.plays}
                    if link == .stack {stackAt=show.plays}
                    if link == .herring {herringAt=show.plays}
                }
                valid=valid && show.valid
                if show.has(.afterDress) {break}
            }
            let tone=loud ? "118":"docket"
            check(valid && show.has(.afterDress),"\(tone) broadcast stays valid through the full story")
            check(order.filter{boat.contains($0)}==boat,"\(tone) boat story starts with hello and runs in order")
            check(loud ? order.filter{loudPart.contains($0)}==loudPart && !show.has(.quietLine):
                    order.filter{quietPart.contains($0)}==quietPart && !show.has(.loudLine),
                  "\(tone) picks only the matching sequence of calls")
            check(order.firstIndex(of:.caller).map{$0>(order.firstIndex(of:.jokeTwo) ?? .max)}==true,
                  "\(tone) gets the boat story before the first ticket call")
            check(twoAt != nil && forkAt==twoAt.map{$0+2} && stackAt != nil && herringAt==stackAt.map{$0+2},
                  "\(tone) both record stacks run exactly twice")
            check(runDelay==2 && herringDelay==5 && themes[.herring]==0 && themes[.caller]==0.18,
                  "\(tone) keeps both authored pauses and Dot's dial-down")
            check(order.contains(.gone) && order.contains(.under) && order.contains(.wave),
                  "\(tone) plays the finale and the later calls")
        }

        var show=SlipwayStory(loud:false),r=road()
        setHeard(&show,boat+[.aerial,.caller,.two,.fork])
        show.quietReprise()
        check(show.penBeforeLine==true && show.breakPlan(r).last == .loudLine,
              "early quiet pen replaces the first line-two call")
        setHeard(&show,[.loudLine,.quietTicket])
        check(show.breakPlan(r).last == .ten && !show.has(.quietLine) && !show.has(.quietFound),
              "early quiet pen skips the outdated report and found callback")
        show=SlipwayStory(loud:false)
        setHeard(&show,boat+[.aerial,.caller,.two,.fork,.quietLine])
        show.quietReprise()
        check(show.penBeforeLine==false && show.breakPlan(r).last == .quietTicket,
              "late quiet pen skips pressure and drums after the caller has spoken")
        setHeard(&show,[.quietTicket])
        check(show.breakPlan(r).last == .quietFound,"late quiet pen adds the found callback")
        show=SlipwayStory(loud:false)
        setHeard(&show,boat+[.aerial,.caller,.two,.fork,.quietLine,.quietPressure])
        check(show.breakPlan(r)==[.tempo,.quietDrums],"the drum link cues the band tempo first")

        show=SlipwayStory(loud:true)
        setHeard(&show,boat+[.aerial,.caller,.two,.fork,.ten,.held,.stack])
        show.recordsToPlay=2;show.playhead=99
        r.quiet=false;r.tuned=false
        step(&show,&r)
        check(show.returnToSecond && show.cue==nil,"turning away preserves a pending last-record restart")
        r.quiet=true;r.tuned=true
        step(&show,&r)
        check(show.active == .gone && show.recordsToPlay==1 &&
              show.playhead>=SlipwayStory.quietStart && show.playhead<SlipwayStory.quietStart+1,
              "returning seeks to bar 64 of the second record and plays Gone")

        show=SlipwayStory(loud:true)
        setHeard(&show,boat+[.aerial,.caller,.two,.fork,.ten,.first])
        r=road();r.hours=22.35
        step(&show,&r)
        r.hours=22.55
        step(&show,&r)
        check(show.active == .held && show.playhead>=SlipwayStory.quietStart,
              "after 22:31 the missed quiet bit turns into a seek")
        var late=SlipwayStory(loud:true)
        setHeard(&late,boat+[.aerial,.first,.ten])
        r.hours=23;late.lastHour=23
        r.tuned=false;step(&late,&r)
        r.tuned=true;step(&late,&r)
        r.tuned=false;step(&late,&r)
        r.tuned=true;late.playhead=132;step(&late,&r)
        check(late.tenDrives==2 && late.active == .held,"two missed drives give the bus a night-time fallback")

        show=SlipwayStory(loud:false)
        setHeard(&show,boat+[.aerial,.first])
        show.playhead=195;r=road();r.region = .orkney
        step(&show,&r)
        check(show.active == .orkney,"an unheard advert from the current region leads the break")
        for _ in 0..<75 {step(&show,&r)}
        check(show.has(.orkney) && !show.due(.orkney),"regional adverts respect the ten-record repeat gap")
        show.plays+=10
        check(show.due(.orkney),"an old regional advert may return after ten plays")
        show=SlipwayStory(loud:true)
        setHeard(&show,boat+[.aerial,.first])
        show.playhead=131;r=road()
        show.signal(.ferry,0)
        step(&show,&r)
        check(show.active == .caller,"the main story gets an available quiet bit before incidental links")
        setHeard(&show,[.caller]);show.interrupt()
        show.quietUsed=false;show.playhead=131
        step(&show,&r)
        check(show.active == .ferry,"a fresh landing gets the next free quiet slot")
        show.interrupt();r.clock=61;show.quietUsed=false;show.playhead=132
        step(&show,&r)
        check(!show.pending.contains{$0.link == .ferry},"the immediate landing cue expires after a minute")
        show=SlipwayStory(loud:true);setHeard(&show,[.hello]);r=road()
        r.quiet=false;r.parked=true;r.hours=23;show.parkedFor=59.9
        step(&show,&r)
        check(show.active == .parked && show.cue != nil,"one minute parked at night opens the stationary link")

        let bank=SaveBank(URL(fileURLWithPath:"Build/SlipwayQA",isDirectory:true))
        let g=Game(c,bank)
        g.fresh();g.automatic=false;g.showIntro=0;g.routeEnabled=false
        g.state.slipwayOpen=true
        check(!g.state.availableStations.contains(SlipwayRadio.dial),"Slipway is locked until Box office is completed")
        var book=HallDiary()
        book.gigs=1;book.intro=true;book.met=true;book.loud=false
        g.state.hallBook=book;g.state.done=[Platers.job]
        g.state.station=SlipwayRadio.dial
        g.enter(Parked(id:9783,p:V2(901,23070),yaw:pi,model:.hatch,color:0))
        g.state.speed=7.2;g.crowdClock=1200
        g.step(1/60,Control(gas:0.37))
        check(g.state.story?.slipway?.active == .hello && g.state.story?.nextLine?.voice=="dot",
              "a real street tick starts Dot's introduction")
        check(g.state.story?.queue.isEmpty==true && g.state.story?.tape.isEmpty==true,
              "station captions use neither the mission queue nor unfinished tape entries")

        for _ in 0..<60 {g.tickAir(1/60,Control())}
        let saved=g.state.story?.slipway
        try bank.save(g.state,nil)
        let copy=try bank.load()
        g.restore(copy)
        check(saved != nil && g.state.story?.slipway==saved,"manual road book restores the exact live record and caption")
        g.state.story?.muted=true;g.tickAir(1/60,Control())
        check(g.state.story?.nextLine==nil && g.state.story?.slipway?.active==nil &&
              g.state.story?.slipway?.has(.hello)==false,"muting drops the unfinished link and keeps it eligible")
        g.state.story?.muted=false
        g.tickAir(1/60,Control())
        check(g.state.story?.slipway?.active == .hello && g.state.story?.slipway?.line==0,
              "unmuting starts the interrupted introduction again")
        g.wanted(1,"fixture");g.tickAir(1/60,Control())
        check(g.state.story?.slipway?.active==nil && g.state.story?.slipway?.recordGain==1,
              "patrol dispatch interrupts the break with a live record")
        g.state.law=Law()
        g.tickAir(1/60,Control())
        g.logCut("Fixture call",[AirLine("nel","Keep moving, Jo.")],interrupt:true)
        g.tickAir(1/60,Control())
        check(g.state.story?.nextLine?.voice=="nel" && g.state.story?.slipway?.active==nil,
              "a job or emergency call has priority over Slipway")
        g.state.story?.stop();g.state.speed=7
        g.tickAir(1/60,Control())
        g.recover()
        check(g.state.story?.slipway?.active==nil && g.state.story?.slipway?.has(.hello)==false,
              "real roadside rescue drops the current link without marking it heard")

        g.state.speed=7
        let tapesBefore=(g.state.story?.tape.count ?? 0)
        for _ in 0..<1300 {g.tickAir(1/60,Control())}
        check(g.state.story?.slipway?.has(.hello)==true && g.state.story?.tape.count==tapesBefore+1,
              "completed story links file one tape entry")
        var advert=SlipwayStory(loud:false)
        setHeard(&advert,boat+[.aerial,.first])
        advert.playhead=195
        g.state.story?.slipway=advert
        for _ in 0..<1050 {g.tickAir(1/60,Control())}
        check(g.state.story?.slipway?.heard ?? 0 != advert.heard && g.state.story?.tape.count==tapesBefore+1,
              "an aired advert spends a bit but takes no space in the tape box")

        var corrupt=g.state
        corrupt.story?.slipway?.heard |= 1<<63
        check(!corrupt.validStory,"the road book rejects unknown Slipway state bits")
        corrupt=g.state;corrupt.story?.slipway?.breakLinks=[.egg,.chips,.run]
        check(!corrupt.validStory,"the road book rejects an oversized or incoherent break")
        corrupt=g.state;corrupt.story?.slipway?.playhead = -.infinity
        check(!corrupt.validStory,"the road book rejects an invalid record position")
        corrupt=g.state;corrupt.done=[]
        check(!corrupt.validStory,"a locked station cannot have persisted story progress")
        let badBank=SaveBank(URL(fileURLWithPath:"Build/SlipwayCorrupt",isDirectory:true))
        try badBank.save(corrupt,nil)
        check((try? badBank.load())==nil,"SaveBank rejects an on-dial locked station")

        g.ticketTalk("again/quiet/pen",true)
        check(g.state.story?.slipway?.penBeforeLine==true,"the real Box office follow-up records the early pen event")
        var old=Run(c);old.story=AirStory()
        try bank.save(old,nil,auto:true)
        check(try bank.load(auto:true).run.story?.slipway==nil,"a pre-Slipway road book needs no migration")
    }
}
