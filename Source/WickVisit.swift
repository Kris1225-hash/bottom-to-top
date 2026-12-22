import Foundation
import simd

/// The letter is physical. Passing the sign, even slowly, never claims it.
/// Time is relative to the fixed game step, so a read can survive a save.
struct WickVisit:Codable {
    enum Kind:String,Codable {case mail,compare,home}
    let kind:Kind
    var age:Float=0
    var turning:Float?
    var finish:Float {switch kind {case .mail:return 2.35;case .compare:return 6.3;case .home:return 3.23}}
    var valid:Bool {
        (0...finish).contains(age) && (turning.map{kind == .compare && (0...age).contains($0)} ?? true)
    }
    var turn:Float {turning.map{ease(0,0.63,age-$0)} ?? 0}
    var rise:Float {ease(0,0.82,age)*(1-ease(finish-0.55,finish,age))}
}

extension Game {
    var nearWick:WickPost.Layout? {
        guard let here=catalog.wickPost,state.february?.second != nil,mode == .street,
              state.job==nil,state.law.level==0,!state.motoring,state.lift<0.05,
              distance_squared(state.pos,xz(here.face.p))<sq(9) else {return nil}
        return here
    }
    var wickChoice:(WickVisit.Kind,String)? {
        guard let roll=state.february,let place=nearWick else {return nil}
        if let open=roll.visit {
            if open.kind == .compare && open.age>3 && open.age<5.3 && open.turning==nil {
                return (.compare,"Turn over the print")
            }
            return nil
        }
        if roll.delivery == .post && distance_squared(state.pos,xz(place.mail.p))<sq(WickPost.readRadius) {
            return (.mail,"Open the envelope")
        }
        if distance_squared(state.pos,xz(place.compare.p))<sq(WickPost.readRadius) {
            if roll.wick,let car=state.ladyCar,roll.home != true,
               state.parked.contains(where:{$0.id==car && distance_squared($0.p,xz(place.face.p))<sq(29)}) {
                return (.home,"Stand the lady beside the sign")
            }
            if roll.ownPrint {return (.compare,"Hold up the photograph")}
        }
        return nil
    }
    func wickAction()->Bool {
        guard let kind=wickChoice?.0 else {return state.february?.visit != nil && nearWick != nil}
        if var visit=state.february?.visit {
            visit.turning=visit.age;state.february?.visit=visit
        } else {
            state.february?.visit=WickVisit(kind:kind)
            state.velocity = .zero
            switch kind {
            case .mail:
                state.february?.delivery = .album;state.february?.posted=true
            case .home:
                state.ladyCar=nil;state.february?.home=true
                logCut("Wick",Morning.lines("wick/lady"))
            case .compare:break
            }
        }
        noticeClock=0
        return true
    }

    func wickStep(_ dt:Float) {
        guard let photo=state.february,let stop=catalog.wickPost else {return}
        if var v=photo.visit {
            guard nearWick != nil,length_squared(state.velocity)<0.09 else {
                state.february?.visit=nil
                return
            }
            let previous=v.age
            v.age+=dt
            if v.kind == .compare && previous<3 && v.age>=3 {
                // Remember the weather on the first visit, even if Jo returns later.
                let wet=photo.damp ?? (state.rain>0.095)
                state.february?.wick=true;state.february?.damp=wet
                if !photo.wick {logCut("Wick",Morning.lines(wet ? "wick/wet":"wick/dry"))}
            }
            if v.age<v.finish {
                state.february?.visit=v
            } else {
                state.february?.visit=nil
                if v.kind == .mail {say("From Loveday    /    Stand in front of the sign with the print",5.5)}
            }
            return
        }
        guard photo.arrived != true,state.job==nil,state.law.level==0,mode == .street,
              distance_squared(state.pos,xz(stop.face.p))<sq(93),photo.second != nil else {return}
        if photo.delivery == .post {
            say("Wick    /    There’s an envelope tucked behind the sign",6.5)
        } else if photo.ownPrint {
            say("Wick    /    Park on the left to line up Loveday’s photograph",6.5)
        } else {return}
        state.february?.arrived=true
    }
}
