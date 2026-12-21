import Foundation
import simd

// A transient shot. The world clock, parked cars and the book are part
// of the journey, but the bulb is always lit again when a journey loads.
struct SmallLight {
    let start:V2
    let replies:[Int]
    let driving:Bool
    var age:Float=0
    var off:Float {max(3,1.4+Float(replies.count-1)*0.78+1.44)}
    var on:Float {off+3.4}
    var lit:Bool {age<off || age>=on}
    var end:Float {on+1.64}

    // Local +Z faces the approaching player, towards Cornwall.
    static func post(_ c:Catalog)->V2 {c.keeper.post}
    static let walkerRange:Float=3.51
    static let carRange:Float=26
}

extension Run {
    var coastEntry:AirLine {
        story?.ending?.coda ?? AirLine("tape","The entry above yours says ‘Long way. Light was on.’ You’ve put ‘Ditto.’")
    }

    var northReply:(String,[AirLine])? {
        if car?.model == .wren {return ("bus",[AirLine("sal","Is that the 24? It’s meant to be in Sheffield.")])}
        switch story?.ending {
        case .confession:
            return ("record",[AirLine("nel","I’m writing this one down myself. Lizard to Dunnet. No charge.")])
        case .press:
            return ("press",[AirLine("mae","‘Driver gets home.’ Nobody’ll buy that. It’s going on the front.")])
        case .collect where story?.consent==true:
            return ("collect",[AirLine("mags","Five hours I waited at that bus stop. What kept you?")])
        default:
            if !done.isEmpty {return ("north",[AirLine("nel","Two pips from Dunnet. You’ve run out of road, Jo.")])}
            if story?.heard.contains("intro")==true {
                if car?.id==0 {
                    return ("intro",[AirLine("jo","Nel? It’s Jo. You were right about my car being in Scotland."),
                                     AirLine("nel","Did you pick that tape up?")])
                }
                if parked.contains(where:{$0.id==0 && $0.p.y<90 && abs($0.p.x)<100}) {
                    return ("intro",[AirLine("jo","Nel? It’s Jo. I’m in Scotland. My car’s still outside the pub."),
                                     AirLine("nel","Did you pick that tape up?")])
                }
            }
            return nil
        }
    }
}

extension Game {
    var atSmallLight:Bool {
        let s=state
        guard s.pos.y>36270 && mode == .street && !s.aboard && !s.cycling && s.law.level==0 &&
              s.job==nil && s.blackbird?.order==nil && s.ride==nil && transfer==nil && mounting==nil &&
              !s.projecting && !flightView && lens==nil && !s.atScope && !s.atDeck && !s.atOche else {return false}
        if s.driving {
            return abs(s.speed)<0.85 && abs(s.slide)<0.55 &&
                distance_squared(s.pos,SmallLight.post(catalog))<sq(SmallLight.carRange)
        }
        return length_squared(s.velocity)<0.16 && atBookOnFoot
    }
    var atBookOnFoot:Bool {
        let s=state
        return !s.motoring && s.lift<0.03 && s.job==nil && s.ride==nil &&
            s.blackbird?.order==nil && distance_squared(s.pos,SmallLight.post(catalog))<sq(SmallLight.walkerRange)
    }
    func firstPipFromBook() {
        guard mode == .arrived,atBookOnFoot else {return}
        state.velocity = .zero
        action()
        hornClock=0.55;coastPip=2.35;pipGap=0;pipHeld=true;heldBell=true
        sound?(.beep)
    }

    // Only two fresh presses at the post qualify. Arriving on the second
    // note of a normal radio call must not grab the camera.
    func signalCoast(_ input:Control,_ dt:Float)->Bool {
        if !atSmallLight {coastPip=0;return false}
        coastPip=max(0,coastPip-dt)
        if input.horn && !pipHeld && hornClock>=0.54 {
            pipGap=0
            if coastPip>0 {
                coastPip=0
                noticeClock=0;regionClock=0
                littleLight=SmallLight(start:state.pos,replies:state.lifts?.home ?? [],driving:state.driving)
                emit("Two pips at Dunnet Head")
            } else {coastPip=2.35}
        }
        return true
    }

    func holdCoast(_ input:Control,_ dt:Float) {
        guard var light=littleLight else {return}
        let move=abs(input.gas)>0.048 || abs(input.steer)>0.048 || input.jump || input.run ||
            length_squared(input.movement ?? .zero)>0.001 || (input.horn && !pipHeld)
        guard !move,atSmallLight,distance_squared(light.start,state.pos)<0.55,
              state.driving==light.driving else {
            littleLight=nil;return
        }
        pipHeld=input.horn
        light.age+=dt
        if light.age>=light.end {
            littleLight=nil
            guard let (key,lines)=state.northReply else {return}
            let id="smallLight/"+key
            if state.story?.heard.contains(id) != true {
                logCut("Dunnet Head   /   Two pips",lines)
                state.story?.heard.insert(id)
            }
        } else {littleLight=light}
    }
}
