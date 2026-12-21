import Foundation
import simd

extension Jobs {
    static func coastBook(_ c:Catalog,_ check:(Bool,String)->Void)throws {
        let slot=URL(fileURLWithPath:"Build/Book-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:slot)}
        let lamp=c.keeper!,guest=c.site("end").p
        func make(_ car:Bool=false)->Game {
            let g=Game(c,SaveBank(slot))
            g.fresh();g.automatic=false;g.showIntro=0;g.people=[];g.traffic=[];g.state.arrival=true
            g.state.pos=guest;g.state.yaw=0
            if car {
                var ride=g.state.parked.removeFirst()
                ride.p=lamp.point(0,-13);ride.yaw=0
                g.enter(ride)
            }
            g.refresh()
            return g
        }
        func advance(_ g:Game,_ n:Int,_ input:Control=Control()) {
            for _ in 0..<n {g.step(1/60,input)}
        }
        let beep=Control(horn:true)
        func signal(_ g:Game) {
            advance(g,4,beep);advance(g,40);advance(g,4,beep);advance(g,2)
        }
        check(c.clearForFoot(guest,0.43) && !c.clearForFoot(lamp.post,0.32),"Walk up to the shelf but never into it")
        let mast=c.site("air").p
        for (a,b) in [(lamp.point(2.2,-11.24),mast),(mast,guest)] {
            let path=(0...100).map{lerp(a,b,Float($0)/100)}
            check(path.allSatisfy{c.clearForFoot($0,0.47)},"Walk from the road to Tide FM and on to the book")
        }
        let g=make()
        check(g.atSmallLight && g.atBookOnFoot && g.closest?.id=="end","Approach the book on foot")
        advance(g,121,beep)
        check(g.littleLight==nil && g.coastPip>0 && g.hornClock<0,"Holding a horn does not sound the second pip")
        advance(g,60);advance(g,2,beep)
        check(g.littleLight==nil,"Expired single note cannot start the light")
        advance(g,42);advance(g,2,beep)
        check(g.littleLight?.lit==true,"Walkers can use the rubber horn")
        advance(g,75);advance(g,1,Control(steer:1))
        check(g.littleLight==nil && g.coastPip==0,"Turn to return from the moment")
        advance(g,70)
        g.action()
        check(g.mode == .arrived && g.state.reached && g.state.story?.tape.last?.lines==[g.state.coastEntry],"Signing works without waiting for a reply")
        g.firstPipFromBook()
        check(g.mode == .street && g.hornClock>0.4 && g.coastPip>2,"First pip leaves the signed book and starts a call")
        advance(g,39);advance(g,1,beep)
        check(g.littleLight?.replies.isEmpty==true,"Nobody answers an empty road book")
        advance(g,188)
        check(g.littleLight?.lit==false,"Off three seconds after the last pip")
        try g.saves.save(g.state,nil)
        let resumed=make()
        resumed.restore(try resumed.saves.load())
        check(resumed.littleLight==nil && resumed.state.reached && resumed.coastPip==0,"A load relights the lamp and keeps the signature")
        advance(g,204)
        check(g.littleLight?.lit==true,"Relit in three and a bit seconds")
        advance(g,108)
        check(g.littleLight==nil && g.state.story?.pips==0 && !g.state.story!.heard.contains("smallLight/north"),"A first visit need not have a postscript")
        for n in 0...6 {
            let car=make(true)
            car.state.lifts=LiftBook(home:Array([3,2,1,4,0,5].prefix(n)))
            car.state.done=[0]
            car.state.story=AirStory()
            car.state.story?.muted=n==4
            let id=car.state.car?.id,start=car.state.pos
            signal(car)
            guard let shot=car.littleLight else {check(false,"Driver signal failed with \(n) lifts");continue}
            check(shot.replies==car.state.lifts?.home && shot.end<12.4 && shot.end>7.95,"Replies preserve the order of \(n) lifts")
            advance(car,Int(shot.off*60)+2)
            check(car.littleLight?.lit==false && car.state.car?.id==id && distance(start,car.state.pos)<0.01,"Safely parked through \(n) replies")
            advance(car,330)
            check(car.littleLight==nil && car.state.story?.heard.contains("smallLight/north")==true &&
                  car.state.story?.tape.last?.lines.first?.voice=="nel" && car.state.story?.pips==0 &&
                  (n != 4 || car.state.story?.nextLine==nil),"No generic call or duplicate pip, mute retained for \(n)")
            // A fresh signal pauses the first caption. Let it finish before
            // proving that the second visit cannot queue anything new.
            advance(car,480)
            check(car.state.story?.queue.isEmpty==true,"The postscript finishes for \(n) lifts")
            let history=car.state.story?.tape.count
            signal(car);advance(car,810)
            check(car.state.story?.tape.count==history && car.state.validStory && car.state.story?.queue.isEmpty==true,
                  "Repeat the lamp without repeating dialogue \(n)")
        }
        let fast=make(true)
        fast.state.speed=3
        check(!fast.atSmallLight,"No camera cut while moving")
        fast.state.speed=0;fast.state.law.level=1
        check(!fast.atSmallLight,"No camera cut under pursuit")
        fast.state.law=Law();fast.state.pos=lamp.point(0,-38)
        check(!fast.atSmallLight,"Two pips still work normally beyond the turnout")
        for cut in Broadcast.allCases {
            let post=make()
            post.state.done=[0,7]
            post.state.story=AirStory(consent:true,ending:cut,editions:[cut])
            check(post.state.coastEntry==cut.coda && post.state.northReply?.1.first?.voice==cut.coda.voice,"Consistent speaker for \(cut.title)")
        }
        let closed=make()
        closed.state.story=AirStory(consent:false,ending:.collect,editions:[.collect])
        check(closed.state.northReply?.1.first?.voice != "mags","No private caller over the air")
        // A v22 player may have parked directly on the location of a new prop.
        var old=Run(c)
        old.revision=22;old.pos=lamp.post
        var drive=old
        var car=drive.parked.removeFirst()
        car.p=lamp.post;drive.car=car;drive.speed=12
        old.parked[0].p=lamp.pole
        let company=old.parked[1].p
        resumed.restore(Archive(run:old,checkpoint:drive,saved:Date()))
        check(resumed.state.revision==Run.currentRevision && c.clearForFoot(resumed.state.pos,0.37) &&
              resumed.state.pos != lamp.post && resumed.state.parked[0].p != lamp.pole &&
              resumed.state.parked[1].p==company,"Old visitor and adjacent parked car clear the post, distant cars are unchanged")
        let again=resumed.checkpoint!
        check(again.speed==0 && again.pos==again.car?.p && again.pos != lamp.post && again.car?.id==car.id &&
              again.revision==Run.currentRevision,"Old driving checkpoint cleared without losing the car")
    }
}
