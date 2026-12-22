import Foundation
import simd

enum CabJumpTests {
    static func run(_ map:Catalog)throws {
        var count=0,fails=0
        func check(_ ok:Bool,_ why:String) {
            count+=1;if !ok {fails+=1}
            print((ok ? "ok    ":"FAIL  ")+why)
        }
        let dt:Float=1/60,truck=CabJump.centre
        let floor:(V2)->Float={map.contactY($0)}
        let lift=CabJump.skidLength*sin(CabJump.rampPitch)
        let rampRoot=CabJump.hingeY+CabJump.bedHeight
        check(abs((rampRoot-lift)-CabJump.toeY)<0.0001 &&
              abs(CabJump.surface(CabJump.hinge,15.1)-rampRoot)<0.0001,"packed skids meet the apron and deck at the two real joints")
        check(CabJump.surface(CabJump.crest,15.1)>CabJump.hingeY+CabJump.cabTop+0.20 &&
              CabJump.at(0,CabJump.toe).x>MultiStorey.opening(.east).x+2 &&
              CabJump.at(0,CabJump.cabEnd).x<MultiStorey.roadLip(.east).x-4,
              "the raised deck clears the rack and the whole truck remains outside the mouth")

        for side:Float in [-1,1] {
            let clear=(-33...18).allSatisfy {
                length_squared(CabJump.footPush(CabJump.at(side*1.72,Float($0)*0.25),0.37))<0.0001
            }
            let hull=OBB(CabJump.at(side*1.72,-4.6),V2(CairnSix.width,CairnSix.length),CabJump.yaw)
            check(clear && CabJump.obstruction(hull,fullTruck:true),
                  "\(side<0 ? "north":"south") foot gap stays open but a Cairn cannot bypass the skids")
        }
        var heights=[Float]()
        for k in 0...110 {
            let x=5880+Float(k)*0.25
            heights.append(map.contactY(V2(x,8557)))
        }
        check((heights.max() ?? 99)-(heights.min() ?? 0)<0.55,"the planned arcade and run-out have a short, level bed")

        var simulated=0
        for mph:Float in [25,28,30,32,34,36,39,44] {
            var jump=CabJump(carID:9797)
            var car=CabJump.Motion(p:CabJump.at(0.08,CabJump.toe-3.3),yaw:CabJump.yaw,speed:mph/2.23694,slide:0)
            var clearance:Float=99,airTime:Float=0,peak:Float=0,damage:Float=0,events=0
            for _ in 0..<360 {
                let next:CabJump.Output
                if jump.phase == .airborne {
                    next=jump.fly(car,dt:dt,steer:mph==34 ? 0.7:0,brake:false,floor:floor)
                    airTime+=dt
                } else {
                    let wanted=CabJump.Motion(p:car.p+CabJump.heading*car.speed*dt,yaw:car.yaw,speed:car.speed,slide:car.slide)
                    next=jump.ground(from:car,to:wanted,dt:dt,floor:floor)
                }
                car=next.motion
                if let pose=jump.pose {
                    clearance=min(clearance,CabJump.cabClearance(car,pose))
                    peak=max(peak,pose.y-CabJump.hingeY)
                }
                if next.event == .takeoff {events+=1}
                if case let .touchdown(_,hit)=next.event {
                    damage=hit;events+=1;break
                }
                if next.event == .shortRun {break}
            }
            let expected:CabJump.Grade=mph>=28 && mph<=36 ? .clean:.rough
            print(String(format:"  %.0f mph • %.2fs • landing x/z %.2f/%.2f • %.2fm high • %.2fm rack • %.1fmph out • %.1f damage",
                         mph,airTime,car.p.x,car.p.y,peak,clearance,jump.landingMPH ?? 0,damage))
            check(jump.result==expected && events==2 && jump.valid && airTime>0.9 && airTime<2.4 &&
                  peak>3.55 && clearance>0.08 && (5866.0...5871.2).contains(car.p.x) &&
                  abs(car.p.y-truck.y)<2.23 && (expected == .clean ? damage==0:damage>=6),
                  "\(Int(mph)) mph airborne envelope and landing result")
            simulated+=1
        }
        check(simulated==8,"eight distinct approach speeds clear the real cab height")

        // Archive a leap in progress and drive the exact inputs again.
        var source=CabJump(carID:9797)
        var original=CabJump.Motion(p:CabJump.at(0.05,CabJump.toe-3.0),yaw:CabJump.yaw,speed:14.3,slide:0)
        for _ in 0..<160 where source.phase != .airborne {
            let next=CabJump.Motion(p:original.p+CabJump.heading*original.speed*dt,
                yaw:original.yaw,speed:original.speed,slide:original.slide)
            original=source.ground(from:original,to:next,dt:dt,floor:floor).motion
        }
        for _ in 0..<23 {original=source.fly(original,dt:dt,steer:-0.16,brake:false,floor:floor).motion}
        let saved=try JSONEncoder().encode(source)
        var loaded=try JSONDecoder().decode(CabJump.self,from:saved)
        var replay=original
        var consistent=loaded.valid && loaded.phase == .airborne
        for _ in 0..<140 where source.phase == .airborne {
            let a=source.fly(original,dt:dt,steer:0.17,brake:false,floor:floor)
            let b=loaded.fly(replay,dt:dt,steer:0.17,brake:false,floor:floor)
            consistent = consistent && source==loaded && a.motion.p==b.motion.p &&
                a.motion.speed==b.motion.speed && a.event==b.event
            original=a.motion;replay=b.motion
        }
        check(consistent && loaded.result == .clean,"airborne save resumes position, tilt, steering and the one landing")

        check(map.clearForFoot(CodShop.site,0.37) && !map.clearForFoot(CodShop.south.p,0.37) &&
              !map.clearForFoot(CodShop.pier.p,0.37) &&
              map.clearForFoot(CodShop.counter,0.37),"south shop and north pier enclose a usable arcade")
        let game=Game(map,SaveBank(URL(fileURLWithPath:"Build/CabJumpFixture")))
        game.fresh();game.automatic=false
        game.state.pos=CodShop.counter;game.state.car=nil
        let price=game.state.cash
        game.action();game.action()
        check(game.state.hotChips && price-game.state.cash==3,"the chip shop serves one cone at a time")
        game.state.clock+=91
        check(!game.state.hotChips,"sprint boost expires")
        func setup() {
            game.fresh();game.automatic=false;game.routeEnabled=false;game.crowdClock=900
            let p=CabJump.at(0,-32)
            game.enter(Parked(id:9797,p:p,yaw:CabJump.yaw,model:.cairn,color:CairnSix.factoryColour,storey:.deck(0)))
            game.state.cabJump=CabJump(carID:9797)
        }
        func pace(_ mph:Float)->Control {
            let target=mph/2.23694
            let j=game.state.cabJump
            let grade=game.state.carrierPose.map{sin($0.pitch)*0.52} ?? 0
            let pedal=clamp((target-game.state.speed)*0.55+0.04+grade,-0.65,1)
            let steer=clamp(-CabJump.local(game.state.pos).x*0.22,-0.25,0.25)
            return Control(gas:pedal,steer:j?.phase == .airborne ? 0:steer)
        }
        for mph:Float in [28,32,36] {
            setup()
            var landed=false,landedAt:V2?,covered=false,contactInAir=false,phases=Set<CabJump.Phase>()
            for _ in 0..<850 where game.mode == .street {
                let before=game.state.contacts
                if let j=game.state.cabJump {
                    phases.insert(j.phase)
                    if j.phase == .airborne {
                        covered = covered || !game.onPublicStreet
                        if !covered {contactInAir=true}
                    }
                }
                game.step(dt,landed ? Control(gas:1):pace(mph))
                if game.state.cabJump?.phase == .airborne && game.state.contacts>before {contactInAir=true}
                if !landed && game.state.cabJump?.result != nil {
                    landed=true;landedAt=game.state.pos
                }
                if landed && game.state.pos.x>5896 {break}
            }
            let j=game.state.cabJump
            print("  live \(mph) mph • takeoff \(j?.launchMPH ?? -1), land \(j?.landingMPH ?? -1), at \(landedAt ?? .zero) • end \(game.state.pos) • \(game.state.contacts) hits")
            check(landed && j?.result == .clean && j?.valid == true && covered && !contactInAir &&
                  game.state.pos.x>5896 && game.state.contacts==0 && game.state.storey==nil &&
                  (j?.landingMPH ?? 0)>mph*0.94 && phases.contains(.climbing) && phases.contains(.airborne),
                  "Game.step at \(Int(mph)) mph carries through the arcade on full throttle after landing")
        }

        setup()
        var prompted=0
        game.event={if $0=="V8 carrier • short run" {prompted+=1}}
        for _ in 0..<650 {game.step(dt,pace(17))}
        let stopped=game.state.pos
        check(game.state.cabJump?.phase == .climbing && game.state.cabJump?.needsSpace==true &&
              abs(game.state.speed)<0.15 && prompted==1,"a slow approach stays at the marked lip and gives one retry cue")
        for _ in 0..<260 where CabJump.local(game.state.pos).y > CabJump.toe-8 {
            game.step(dt,Control(gas:-0.55))
        }
        check(game.state.cabJump?.phase == .ready && game.state.pos.x<stopped.x-8 &&
              game.state.car?.hp==100,"a real reverse backs down the ramps without damage or a teleport")
        for _ in 0..<700 where game.state.cabJump?.result==nil && game.mode == .street {
            game.step(dt,pace(32))
        }
        check(game.state.cabJump?.result == .clean && game.state.car?.hp==100,
              "a faster retry lands cleanly in the same attempt")
        game.event=nil

        setup()
        for _ in 0..<600 where game.state.cabJump?.phase != .airborne {game.step(dt,pace(32))}
        if game.state.cabJump?.phase == .airborne {
            let at=game.state.pos
            let hit=map.world.nearest(V2(5860,8557),extended:true)
            let driver=Traffic(ref:LaneRef(id:hit.id),s:hit.along,speed:0,wanted:1,p:at,yaw:0,
                               model:.truck,color:0x23494a,lane:0)
            game.traffic=[driver]
            game.state.law.level=1
            game.state.law.spawn=10
            game.state.law.cops=[Police(p:at,yaw:CabJump.yaw,speed:5)]
            game.step(dt,Control(gas:1))
            check(game.state.contacts==0 && game.state.speed>10 &&
                  game.state.cabJump?.phase == .airborne,"traffic and patrol overlap below the leap without a false shove or hit")
        } else {check(false,"fixture can enter the air before checking ground contacts")}

        print("\(count) cab-jump checks • \(fails) failed")
        if fails>0 {throw GameError.message("V8 cab jump fixture failed")}
    }
}
