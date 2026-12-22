import Foundation
import simd

extension RagStall {
    var rail:[Outfit] {
        switch region {
        case .cornwall:return [.breakwater,.lamp,.mackerel]
        case .milton:return [.marshal,.paddock,.rain]
        case .yorkshire:return [.charcoal,.marshal,.breakwater]
        case .glasgow:return [.midnight,.charcoal,.tobacco]
        case .highland:return [.mackerel,.tobacco,.rain]
        }
    }
    var work:String {
        switch region {
        case .cornwall:return "Net loft"
        case .milton:return "Race day"
        case .yorkshire:return "West Street"
        case .glasgow:return "Dance hall"
        case .highland:return "Ferry road"
        }
    }
    var order:[Outfit] {
        let first=rail
        return first+Outfit.allCases.filter{!first.contains($0)}
    }
}

struct Fitting {
    let stall:RagStall
    var index:Int
    var jacket:Outfit {stall.order[index]}
    var trousers:Outfit?
    var sample:RigOut {RigOut(jacket,trousers)}
    var turn:Float=0
    var yaw:Float=0
    var duration:Float=0
    var confirmed=false
    var feedback=""
    var messageFor:Float=0
    func fare(_ run:Run)->Int {
        if run.clothes.owns(jacket) {return 0}
        return max(10,jacket.price-(stall.rail.contains(jacket) ? 25:0)-(run.done.isEmpty ? 0:15))
    }
    mutating func say(_ message:String) {messageFor=2.75;feedback=message}
    mutating func choose(_ n:Int) {
        guard stall.order.indices.contains(n) else {return}
        index=n;trousers=nil;confirmed=false;messageFor=0
    }
    mutating func tick(_ dt:Float) {
        messageFor=max(0,messageFor-dt);duration+=dt
        yaw=mix(yaw,turn,1-exp(-10*dt))
        if turn>=2*tau && yaw>tau {turn-=tau;yaw-=tau}
    }
}

extension Run {
    var clothes:Wardrobe {wardrobe ?? Wardrobe()}
    var inOilskins:Bool {clothes.wearing.coat.cut==1}
}

extension Game {
    var ragNearby:RagStall? {
        let s=state
        guard freeToRead,reader==nil,biscuitVisit==nil,s.job==nil,s.ride==nil,mode == .street,
              s.helm==nil,!s.cycling,!s.projecting,!s.atOche else {return nil}
        for stall in catalog.ragStalls where abs(s.pos.y-stall.spot.y)<2 {
            let p=stall.local(s.pos)
            if abs(p.x)<1.54 && abs(p.y-2.64)<1.41 && abs(catalog.contactY(s.pos)-stall.spotY)<0.32 {return stall}
        }
        return nil
    }
    var dressed:RigOut {fitting?.sample ?? visible.clothes.wearing}
    @discardableResult func enterStall()->Bool {
        guard fitting==nil,let shop=ragNearby else {return false}
        let at=shop.spot
        guard catalog.clearForFoot(at,0.36),
              !state.parked.contains(where:{$0.box.distanceTo(at)<0.42}),
              !traffic.contains(where:{$0.box.distanceTo(at)<0.42}) else {
            say("Leave the space by the mirror clear");return true
        }
        let wearing=state.clothes.wearing
        fitting=Fitting(stall:shop,index:shop.order.firstIndex(of:wearing.coat) ?? 0,
                        trousers:wearing.legs==wearing.coat ? nil:wearing.legs)
        state.pos=shop.spot;state.yaw=shop.yaw;state.velocity = .zero;state.lift=0
        displayed=nil;noticeClock=0;sound?(.latch)
        emit("On the rail • "+shop.town)
        return true
    }

    func fitKey(_ key:String) {
        guard var visit=fitting else {return}
        let order=visit.stall.order,n=order.count
        var book=state.clothes
        let fare=visit.fare(state)
        switch key {
        case "escape","backspace":
            if visit.confirmed {visit.confirmed=false}
            else {fitting=nil;sound?(.latch);return}
        case "up","w","left","a","[":visit.choose((visit.index+n-1)%n);sound?(.blip)
        case "down","s","right","d","]":visit.choose((visit.index+1)%n);sound?(.blip)
        case "f":visit.turn+=pi/2;visit.confirmed=false
        case "b","t":
            let choices=[visit.jacket]+order.filter{$0 != visit.jacket && book.owns($0)}
            let position=choices.firstIndex(of:visit.sample.legs) ?? 0
            let next=choices[(position+1)%choices.count]
            visit.trousers=next==visit.jacket ? nil:next
            visit.confirmed=false;sound?(.blip)
            visit.say("Trouser colour    /    "+next.name)
        case "return","e","space":
            if fare>state.cash {
                visit.say("£\(fare-state.cash) short. Try something you own.");sound?(.wrong)
            } else if fare>0 && !visit.confirmed {
                visit.confirmed=true;visit.messageFor=0;sound?(.beep)
            } else {
                if fare>0 {book.bought.append(visit.jacket);state.cash-=fare}
                book.wearing=visit.sample
                state.wardrobe=book
                visit.confirmed=false
                visit.say(fare==0 ? "Wearing "+visit.jacket.name:"Paid £\(fare)   /   Yours to keep")
                emit("Wearing "+visit.jacket.name+" • £\(fare)")
                sound?(.pickup);store(true)
            }
        default:break
        }
        fitting=visit
    }
}
