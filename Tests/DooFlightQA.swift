import simd

/// Optional CPU QA entry point for SIM.
enum DooFlightQA {
    enum Mode:String,CaseIterable {case win,idle,early,launchPress,hold,shoo,twoShoos,wrongWay,random}
    struct Result {
        var d:Doo
        var firstCall:Float?
        var firstCue:Float?
        var sameBeat:Float?
        var shoos=[Float]()
        var delivered:Float?
        var peakDistance:Float=0
        var smallestPair:Float=100
        var smallestFlyingPair:Float=100
        var smallestClearPair:Float=100
        var furthest=V3.zero
        var xPeak=0 as Float
        var zPeak=0 as Float
        var minimumHeight=Float.infinity
        var firstExit:Float?
        var nearLoftClip:V3?
        var fastest:Float=0
        var fastestT:Float=0
        var fastestCase=""
    }

    static func run(_ n:Int,_ mode:Mode,_ dt:Float=1/60,_ lag:Float=0.18,_ beat:Float=0.62,
                    record:((Doo)->Void)?=nil)->Result {
        var result=Result(d:Doo(wins:n))
        var d=result.d,previous=d
        var pilot=DooPilot(react:lag,waitForBeat:beat)
        var rng=RNG(6000+n)
        var player=V2(0,-31.66)
        var towardWater=true
        var response=DooPilotInput(),lastRandom:Float = -3
        var randomTarget=DooPilotInput()
        while d.clock<75 && d.stage != .over {
            let cue = d.cue
            if cue == .call && result.firstCue==nil {result.firstCue=d.clock}
            if cue == .call && result.sameBeat==nil && d.together>=0.95 &&
                abs(angle(d.first.phase-d.second.phase))<0.23 {
                result.sameBeat=d.clock
            }
            response=pilot.input(cue,dt)
            if mode == .idle {response=DooPilotInput()}
            if mode == .early {
                response=DooPilotInput(call:d.stage == .circling && result.firstCall==nil)
            }
            if mode == .hold {response=DooPilotInput(call:true)}
            if mode == .launchPress && d.clock==0 {response.call=true}
            if mode == .wrongWay {
                response=DooPilotInput(steer:1,pitch:1)
            }
            if mode == .random {
                if d.clock-lastRandom>0.43 {
                    lastRandom=d.clock
                    randomTarget=DooPilotInput(steer:rng.range(-1,1),pitch:rng.range(-1,1))
                }
                let horizon=6+Float(n%38)
                response=randomTarget
                response.call=d.outcome==nil && d.clock>=horizon
            }
            var moving=false
            if mode == .shoo || mode == .twoShoos {
                // Start at the safe mark, then physically walk along the
                // outside of the loft's foundation. Stay on the quay.
                if d.outcome != nil {
                    let shooAgain=d.shoos==0 || (mode == .twoShoos && d.shoos<2)
                    let target:V2
                    if shooAgain && player.x<2.69 {target=V2(2.7,-31.66)}
                    else if shooAgain {
                        if towardWater && player.y > -28.99 {towardWater=false}
                        if !towardWater && player.y < -30.15 {towardWater=true}
                        target=V2(2.7,towardWater ? -28.95:-30.18)
                    }
                    else {target=V2(2.7,-32.45)}
                    let offset=target-player
                    let travel=min(length(offset),1.57*dt)
                    player+=unit(offset)*travel
                    moving=travel>0.00001
                }
            }
            if result.firstCall==nil && response.call {result.firstCall=d.clock}
            d.step(dt,response.steer,response.pitch,response.call,player,moving)
            if d.outcome != nil && result.delivered==nil {result.delivered=d.clock}
            if d.shoos>previous.shoos {result.shoos.append(d.clock)}
            let dist=distance(d.first.p,d.second.p)
            result.smallestPair=min(result.smallestPair,dist)
            if !d.first.perched && !d.second.perched {
                result.peakDistance=max(result.peakDistance,dist)
                result.smallestFlyingPair=min(result.smallestFlyingPair,dist)
                if d.first.p.y>3.1 && d.second.p.y>3.1 {
                    result.smallestClearPair=min(result.smallestClearPair,dist)
                }
            }
            for (bird,old) in [(d.first,previous.first),(d.second,previous.second)] {
                result.xPeak=max(result.xPeak,abs(bird.p.x))
                result.zPeak=max(result.zPeak,abs(bird.p.z))
                result.minimumHeight=min(result.minimumHeight,bird.p.y)
                if abs(bird.p.z)>28.3 && result.firstExit==nil {result.firstExit=d.clock}
                if abs(bird.p.z)>28.54 && bird.p.y<3.49 && abs(bird.p.x)<1.8 {
                    result.nearLoftClip=bird.p
                }
                let speed=distance(bird.p,old.p)/dt
                if speed>result.fastest {result.fastest=speed;result.fastestT=d.clock
                    result.fastestCase="\(old.p) to \(bird.p) \(d.stage) \(d.outcome?.rawValue ?? "-")"
                }
            }
            previous=d
            record?(d)
        }
        result.d=d
        return result
    }


    static func checks(_ check:(Bool,String)->Void) {
        func home(_ r:Result,_ outcome:Doo.Outcome)->Bool {
            let d=r.d
            let a=outcome == .lost ? Doo.tam+V3(-Doo.berth,0,0):Doo.senga
            let b=outcome == .won ? Doo.senga+V3(-Doo.berth,0,0):Doo.tam
            return d.stage == .over && d.outcome==outcome && d.clock<65 &&
                d.first.perched && d.second.perched && distance(d.first.p,a)<0.001 &&
                distance(d.second.p,b)<0.001
        }

        for hz:Float in [30,60,120] {
            for reaction:Float in [0,0.18,0.30,0.45,0.60,0.70] {
                let games=(0..<24).map{run($0,.win,1/hz,reaction,0.62)}
                let failures=games.indices.filter{!home(games[$0],.won)}
                check(failures.isEmpty,"Doo cue pilot at \(Int(hz)) hz / \(reaction)s: \(24-failures.count)/24 wins")
            }
        }
        let neutral=(0..<24).map{run($0,.idle)}
        check(neutral.allSatisfy{home($0,.lost)},"Doo neutral input gives Tam both birds")
        let wrong=(0..<24).map{run($0,.wrongWay)}
        check(wrong.allSatisfy{home($0,.lost)},"Doo wide/high holds still time out")
        let early=(0..<24).map{run($0,.early)}
        check(early.allSatisfy{home($0,.alone)},"Doo premature calls return one bird to each loft")
        let solo=run(0,.launchPress)
        check(solo.firstCall==0 && home(solo,.won),"Doo ignores the launch button edge")
        let held=run(0,.hold)
        check(home(held,.alone),"Doo accepts a repeated key as a premature call after launch")
        let shoo=run(0,.shoo)
        check(shoo.d.shoos==1 && home(shoo,.won),"Doo first shoo restarts the approach")
        let two=run(0,.twoShoos)
        check(two.d.shoos==2 && home(two,.alone),"Doo second shoo sends the visitor home")
        let all=neutral+wrong+early+[solo,held,shoo,two]
        check(all.allSatisfy{$0.minimumHeight>2.47 && $0.xPeak<20 && $0.zPeak<28.31 &&
                            $0.fastest.isFinite && $0.smallestFlyingPair>0.9},
              "Doo centers and airborne pair spacing stay inside the measured envelope")

        func step(_ d:inout Doo,_ dt:Float,_ s:Float=0,_ p:Float=0) {
            d.step(dt,s,p,false,V2(0,-31.66),false)
        }
        var neutralControl=Doo(wins:0),invalid=neutralControl
        for _ in 0..<540 {
            step(&neutralControl,1/60)
            step(&invalid,1/60,Float.nan,Float.infinity)
        }
        check(neutralControl==invalid,"Doo invalid analogue values behave as neutral input")
        let frozen=invalid
        step(&invalid,Float.nan,1,1)
        step(&invalid,-1,1,1)
        check(invalid==frozen,"Doo skips non-finite and negative frame spans")
        var hitch=Doo(wins:0),split=hitch
        for _ in 0..<15 {step(&split,1/60)}
        step(&hitch,0.25)
        check(hitch==split,"Doo subdivides a long frame identically to 60 hz")
        var landed=two.d
        let a=landed.first.p,b=landed.second.p,o=landed.outcome
        for _ in 0..<240 {landed.step(1/60,-1,1,true,V2(0,-28),true)}
        check(landed.first.p==a && landed.second.p==b && landed.outcome==o && landed.stage == .over,
              "Doo post-result input leaves both perches and result fixed")
    }
}
