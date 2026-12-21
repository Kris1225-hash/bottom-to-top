import Foundation
import simd

extension Canvas {
    func showPanel(_ ui:Panels,_ s:Run,_ lamp:Projector) {
        let navy=0x101e26,ivory=0xffefd0,gold=0xffbd47
        let hit=ui.hint("E","A"),back=ui.hint("F","Y")
        let speed=ui.hint("W","RT")+"  Faster      "+ui.hint("S","LT")+"  Slower"
        let colour=lamp.steady ? mint:lamp.drag>0.43 ? coral:gold
        if lamp.replay && lamp.started {return}
        fade(0,0,1600,147,0x07131d,0.89,0)
        fade(0,684,1600,216,0x06151d,0,0.98)
        // Paired reels flank the programme. The HUD advances at the
        // same rate as the projector wheels and the film on the cloth.
        for i in 0..<2 {
            let p=V2(65+Float(i)*47,64),turn=lamp.frames*(i==0 ? 0.217:0.27776)
            disc(p,21,ivory)
            for j in 0...4 {disc(p+dir(turn+tau*Float(j)/5)*12.1,5.6,navy)}
            disc(p,4,gold)
        }
        text("COURTYARD CINEMA",155,40,18,ivory,.black,.left,1,0.68)
        text(lamp.far ? "STARLIGHT    /    PRINT 02":"WHISTLE    /    PRINT 01",155,72,12,gold,.bold,.left,1,1.05)
        if lamp.started {
            text(lamp.title.uppercased(),800,43,23,ivory,.black,.center,1,1.93)
            for i in 0..<5 {
                let x:Float=625+Float(i)*71
                box(x,83,66,4,0x455056)
                let w:Float=66*sat(lamp.progress*5-Float(i))
                if w>0 {box(x,83,w,4,gold)}
            }
        }
        text(lamp.replay ? "FROM THE ARCHIVE":"SPLICES LEFT",1542,42,13,ivory,.black,.right,1,1.27)
        if !lamp.replay {
            for i in 0..<3 {
                let x=1450+Float(i)*33
                let tint=i<3-lamp.tears ? gold:0x5a3a33
                box(x,70,25,15,tint)
                box(x+9,70,2,15,navy)
                for y:Float in [72,80] {box(x+4,y,3,3,navy);box(x+18,y,3,3,navy)}
            }
        }
        if !lamp.started {
            panel(160,728,1280,126,13,navy,0.98)
            let line=lamp.replay ? "Automatic screening":speed+"     /     Let go to hold speed"
            text(line,800,750,19,ivory,.black,.center,1,0.43)
            let tip=lamp.replay ? (s.prints==3 ? ui.hint("G","→")+"    Change film":""):"Match the gold band. Three tears spoil the print."
            text(back+"    Step away",193,800,16,ivory,.bold,.left,1,0,0,252)
            text(tip,800,800,16,mint,.bold,.center,1,0,0,636)
            text(hit+"    Start film",1407,797,19,gold,.black,.right,1,0,0,250)
            return
        }
        panel(157,737,1286,126,14,navy,0.967)
        let note=lamp.flash>0 ? "SPLICED":lamp.steady ? "ON SPEED":lamp.speed<lamp.target ? "FASTER":"SLOWER"
        text(note,190,755,14,colour,.black,.left,1,1.3)
        text(String(format:"%04.1f",lamp.speed),186,781,37,ivory,.black,.left,1,0,0,112)
        text("FPS",307,804,13,colour,.bold)
        let ox:Float=373,b:Float=790
        func x(_ fps:Float)->Float {ox+(fps-10)*44.7}
        box(ox,b-10,805,20,0x354751)
        box(x(lamp.target-lamp.tolerance),b-10,lamp.tolerance*89.4,20,gold)
        for i in 10...28 {
            let px=x(Float(i))
            let wide=i%2==0
            line(V2(px,b),V2(px,b+(wide ? 10:5)),2,navy)
            if wide {text(String(i),px,b-37,13,Float(i)==lamp.target ? gold:ivory,.mono,.center)}
        }
        let now=x(lamp.speed)
        line(V2(now,b-16),V2(now,b+14),4.2,ivory)
        tri(V2(now-7,b+17),V2(now+7,b+17),V2(now,b+9),ivory)
        box(ox,819,805,3,0x314244)
        if lamp.drag>0 {box(ox,819,805*lamp.drag,3,coral)}
        text(speed,774,833,13,ivory,.bold,.center)
        text("TARGET   "+String(Int(lamp.target)),1412,757,17,gold,.black,.right)
        if let next=lamp.next {text("Next   "+String(Int(next))+" fps",1412,788,14,mint,.bold,.right)}
        text(back+"   Stop",1412,824,13,ivory,.bold,.right)
    }

    func redwayLines(_ map:(V2)->V2,_ scale:Float,_ center:V2,_ radius:Float) {
        guard scale>0.14,Redway.near(center,radius) else {return}
        let w=max(2.31,scale*3.69)
        for route in Redway.paths {
            for (a,b) in zip(route,route.dropFirst()) {
                guard abs((a+b)*0.5-center).max()<radius+31 else {continue}
                let u=map(a),v=map(b)
                line(u,v,w,0xc05343)
                disc(u,w*0.5,0xc05343,1,7)
            }
        }
    }
    func redwayPrompt(_ g:Game)->(String,String)? {
        let s=g.state,p=s.pos
        if g.closest?.id==Redway.finish && !s.motoring && !g.deliveringFilm {
            return ("E","Screen a film from the archive")
        }
        guard let j=s.job,let reel=j.film else {return nil}
        if s.cycling {
            if j.stage==1 && distance_squared(p,Redway.lantern)<sq(12) {return ("F","Park and walk to the projector")}
            if j.stage==0 {
                let far=distance_squared(p,Redway.eastBox)<sq(6.3)
                if far || distance_squared(p,Redway.westBox)<sq(6.3) {
                    if reel.far==far && reel.released {return ("F","Step off  /  "+reel.printTitle)}
                    if abs(s.speed)>2.4 {return ("SPACE","Stop beside the locker")}
                    if far {return ("B",reel.rings==1 ? "Ring again  /  Starlight":"Ring twice  /  Starlight")}
                    return ("B","Ring once  /  Whistle")
                }
                if distance_squared(p,Redway.fork)<sq(41) && p.x<5469 {return ("G","Switch archive  /  Starlight +£550")}
            }
            if abs(s.speed)<0.87 {return ("F","Park the Plover")}
        } else if j.stage==0,reel.open,let m=g.closest,m.id==j.goals[reel.far==true ? 1:0] {
            return ("E","Take the tin  /  "+reel.printTitle)
        } else if j.stage==1,let m=g.closest,m.id==Redway.finish {
            return ("E",(reel.stopped == nil ? "Thread the projector  /  ":"Resume film  /  ")+reel.printTitle)
        } else if g.bikeInReach {return ("F",j.stage==0 ? "Ride the Plover":"Take the print to the cinema")}
        else if let b=s.bike?.stand,distance_squared(b,p)<sq(6.4) {return ("WASD","Walk back to the bike")}
        return nil
    }
}
