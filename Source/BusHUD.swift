import Foundation
import simd

extension Canvas {
    func dutyBook(_ g:Game,_ ui:Panels) {
        let east=g.viaWicker,trip=BusShift(east:east),c=contracts[BusShift.job]
        let paper=0xffedc7,ink=0x132d35,blue=0x16615e,yellow=0xffb646,clay=0xa13e2b
        let accent=east ? yellow:mint
        panel(253,112,1107,690,17,0x07101a,0.40)
        panel(246,102,1108,690,17,tar,0.99)
        box(284,151,7,21,accent)
        text("STEEL VALLEY   /   SHEFFIELD",307,154,14,accent,.black,.left,1,1.93)
        text("CLOCKING OFF",282,202,45,parchment,.black,.left,1,-1.25,0.058,489)
        paragraph(c.brief,287,274,16.1,484,parchment,.bold)
        for i in 0...1 {
            let active=east==(i==1)
            let fare=money(c.payment+(i==0 ? 0:470))
            let y:Float=411+Float(i)*107
            let line=i==0 ? mint:yellow
            let letters=active ? tar:parchment
            panel(284,y,491,94,9,active ? line:0x22333e)
            text(i==0 ? "24":"24A",327,y+33,22,active ? ink:line,.black,.center,1,-0.46,0.038,71)
            box(370,y+20,1.2,54,active ? tar:paper,0.31)
            text(i==0 ? "West Street":"Wicker Arches",390,y+19,19,letters,.black,.left,1,0,0,230)
            text(i==0 ? "5 STOPS    /    8 PASSENGERS":"6 STOPS    /    10 PASSENGERS",391,y+57,11.6,letters,.bold,.left,0.86,0.47,0,225)
            text(fare,753,y+35,18.2,letters,.black,.right,1,0,0,117)
        }
        text("Clean stops earn £40 each. Smooth driving adds up to £240.",286,644,15.2,grayText,.bold,.left,1,0,0,495)
        // A pocket timetable with two coloured branches. The active
        // branch is in ink and the other remains visible as a fine line.
        let route=trip.east ? clay:blue
        panel(818,142,496,533,7,paper)
        let header=0x163e45
        box(818,149,496,91,header)
        box(818,236,496,5,yellow)
        text("LAST CONNECTION",845,168,20,paper,.black,.left,1,-0.42,0.04,293)
        text("RIVER STREET     /     "+duration(c.seconds)+"  SHIFT",845,204,11.5,yellow,.black,.left,1,0.99,0,291)
        // Wren in profile, set in the masthead like a printed operator logo.
        panel(1164,173,119,43,5,paper)
        panel(1174,170,52,5,2,paper)
        for k in 0..<6 {panel(1169+Float(k)*15,178,13,16,2,ink)}
        panel(1259,178,19,32,2,ink)
        box(1267,178,2,31,paper)
        box(1164,203,91,8,blue)
        box(1164,211,119,5,yellow)
        box(1191,195,12,16,yellow,1,23)
        for x:Float in [1185,1244] {
            disc(V2(x,215),10,header);disc(V2(x,215),6,paper);disc(V2(x,215),3,ink)
        }
        let spine:Float=1066
        let left:Float=993,right:Float=1139
        func node(_ x:Float,_ y:Float,_ active:Bool,_ color:Int) {
            disc(V2(x,y),active ? 8.2:6.1,color)
            disc(V2(x,y),active ? 4.15:3.56,paper)
        }
        line(V2(spine,275),V2(spine,329),6,route)
        for k in 0...1 {
            let side=k==1,active=side==east,x=side ? right:left
            let color=active ? route:0x998e76
            let width:Float=active ? 6:2
            let points=[V2(spine,329),V2(x,373),V2(x,506),V2(spine,553)]
            for (a,b) in zip(points,points.dropFirst()) {line(a,b,width,color)}
            for p in points {disc(p,width/2,color)}
            let stops=side ? [4,5,6]:[2,3]
            for (idx,id) in stops.enumerated() {
                let y=mix(392,483,Float(idx)/Float(stops.count-1))
                node(x,y,active,color)
                text(g.catalog.steel.stops[id].title,x+(side ? 15:-15),y-9.8,15.5,active ? ink:0x76684f,.black,side ? .left:.right,1,0,0,141)
            }
            text(side ? "24A":"24",x+(side ? -37:37),427,15,color,.black,.center,1,-0.1,0.033,43)
        }
        for (idx,y) in [(0,Float(275)),(1,Float(329)),(7,Float(553))] {
            node(spine,y,true,route)
            text(g.catalog.steel.stops[idx].title,spine+18,y-10,16,ink,.black)
        }
        box(842,590,450,1,ink,0.26)
        text("PENNINE RAIL",845,613,12,route,.black,.left,1,1.34)
        text("Steel End    →    Moor Gate",845,638,16.5,ink,.black,.left,1,0,0,319)
        text(trip.code,1286,617,30,route,.black,.right,1,-0.76,0.031,101)
        box(286,708,1026,1,0x416169)
        text(ui.hint("A   D","←   →")+"     Select service",286,741,17,parchment,.black)
        text(ui.hint("ESC","B")+"     Leave",800,741,17,grayText,.bold,.center)
        text(ui.hint("E","A")+"     Clock in",1312,741,18,accent,.black,.right)
    }
}

extension Canvas {
    func dutyCard(_ g:Game,_ ui:Panels,_ j:ActiveJob,_ t:BusShift) {
        let highlight=t.east ? 0xffb646:mint
        let dark=0x213942
        let name=g.catalog.steel.stops[t.stop].title
        let title=j.stage==0 ? "River Street":j.stage==1 ? name:"Steel End"
        panel(38,36,436,127,10,tar,0.94)
        panel(54,50,65,33,4,highlight)
        text(t.code,86,58,17.3,tar,.black,.center,1,-0.25,0.033,55)
        text(title,132,54,21,parchment,.black,.left,1,-0.32,0.036,240)
        text(duration(j.time),455,56,18,j.time<=35 ? coral:lemon,.mono,.right)
        var top=t.instruction(j.stage)
        var lower=metric(g.nav.distance)+"     /     "+String(t.riders)+" ON BOARD"
        let score="RIDE  "+String(Int(ceil(j.quality)))+"%"
        let colour:Int
        var progress:Float
        if j.stage==0 {
            lower="VIA "+t.via.uppercased()+"     /     "+ui.hint("G","→")+"   SWITCH"
            colour=highlight;progress=1
        } else if j.stage==1,let age=t.dwell {
            let done=t.riders
            let closing=age>=t.closing
            top=closing ? "Doors closing":age<BusShift.unlock ? "Opening doors":t.final ? "Changing for Moor Gate":"Boarding at "+name
            lower=t.final ? String(t.total-done)+" / "+String(t.total)+" OFF":String(done-t.aboard)+" / "+String(t.waiting)+" FARES"
            lower+="     /     "+String(done)+" ON BOARD"
            colour=closing ? lemon:mint;progress=sat(age/t.duration)
        } else if j.stage==1 {
            if let fit=g.fit,fit.inRange {
                top=fit.tip
                let x:Float=56,y:Float=138
                let mark:Float=x+90
                box(x,y-2,180,4,0x425761)
                box(mark-29,y-3,58,6,0x287164)
                box(mark-11.5,y-3,23,6,mint)
                let cursor=mark+clamp(fit.along*15,-88,88)
                tri(V2(cursor-5,y-11),V2(cursor+5,y-11),V2(cursor,y-3),parchment)
                box(cursor-1,y-2,2,8,parchment)
                let ok=fit.gap > -0.108 && fit.gap<1.46
                let value=fit.gap<0 ? "ON KERB":String(format:"GAP  %.2f m",fit.gap)
                text(value,254,129,13,ok ? mint:lemon,.mono)
                text(fit.ready ? (fit.neat ? "CLEAN":"READY"):"DOCK",455,129,13,fit.ready ? mint:lemon,.black,.right,1,0.51)
                text(top,56,97,16,fit.ready ? mint:parchment,.bold)
                return
            }
            top=(t.bell ? "Stop requested":"Next on the "+t.code)+"    /    "+metric(g.nav.distance)
            lower=String(t.riders)+" ON BOARD    /    "+String(t.index+1)+" OF "+String(t.route.count)+" STOPS"
            colour=highlight;progress=j.time/j.contract.seconds
        } else {
            let boarded=(0..<t.total).filter{(t.walk ?? 0)>=t.trainTime($0)}.count
            let entered=j.stage==3 && t.insert==nil
            if j.stage==2 && g.state.driving {top="Get out and take the brass staff"}
            lower=String(boarded)+" / "+String(t.total)+" ON TRAIN    /    "+(entered ? "STAFF IN":t.insert==nil ? "STAFF HELD":"LOCKING")
            if let tap=t.firstTap {
                lower="ONE BELL    /    RING AGAIN"
                progress=1-tap/1.9
            } else {progress=Float(boarded)/Float(t.total)}
            colour=entered && t.railReady ? mint:lemon
            let lamp=entered && t.railReady ? mint:coral
            disc(V2(446,133),10,lamp,0.17);disc(V2(446,133),5.5,lamp)
        }
        text(top,56,95,16,parchment,.bold,.left,1,0,0,396)
        text(lower,56,128,12.2,colour,.black,.left,1,0.67,0,j.stage==1 ? 268:355)
        if j.stage==1 {text(score,455,128,12.2,j.quality>50 ? mint:coral,.black,.right,1,0.5)}
        box(56,151,400,3,dark);box(56,151,400*sat(progress),3,colour)
    }
    func dutyHint(_ g:Game,_ j:ActiveJob,_ trip:BusShift)->(String,String) {
        if g.transfer != nil || trip.insert != nil {return ("","")}
        if j.stage==0 {
            if let i=g.nearbyCar,g.state.parked[i].id==j.carID {return ("F","Board the Wren")}
            return ("WASD","Walk to the front doors")
        }
        if j.stage==1 {
            if trip.locked {return ("","")}
            if let fit=g.fit,fit.inRange {
                if fit.ready {return ("E",trip.final ? "Let everyone off":"Open doors   /   "+trip.prompt)}
                if fit.aligned {return ("SPACE","Brake at the flag")}
                return ("","")
            }
            if trip.changeable {return ("G",trip.east ? "Switch to 24 via West Street":"Switch to 24A via Wicker")}
            return ("","")
        }
        if g.state.driving {return ("F","Take the brass staff")}
        if !g.atRelease {return ("WASD","Walk to the staff box   /   "+metric(g.nav.distance))}
        if j.stage==2 {return ("E","Insert the brass staff")}
        if trip.railReady {return ("E",trip.firstTap==nil ? "Give the guard two bells":"Ring the second bell")}
        return ("","")
    }
}
