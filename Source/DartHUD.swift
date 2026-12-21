import Foundation
import simd

extension Canvas {
    private func dartMark(_ centre:V2,_ height:Float,_ ink:Int,_ angle:Float=0) {
        let p=V2(sin(angle),-cos(angle))*height,q=V2(-p.y,p.x)
        func v(_ x:Float,_ y:Float)->V2 {centre+p*y+q*x}
        tri(v(0,-0.55),v(-0.037,-0.29),v(0.037,-0.29),ink)
        line(v(0,-0.31),v(0,0.18),height*0.045,ink)
        line(v(0,-0.28),v(0,-0.043),height*0.092,ink)
        for s:Float in [-1,1] {
            quad(v(0,0.112),v(0.154*s,0.244),v(0.107*s,0.492),v(0.018*s,0.411),ink)
        }
    }

    private func dartPointer(_ d:DartLeg,_ view:Viewpoint) {
        // Add the sub-centimetre offsets after subtracting the camera.
        // The origin of the board is over 31 km from the Lizard.
        let root=OldFerry.target
        func position(_ offset:V2)->V2 {
            let q=root.p-view.eye+root.x*offset.x+root.y*offset.y
            return V2(800,450)+V2(dot(q,view.horizontal),-dot(q,view.vertical))*(450/(dot(q,view.forward)*tan(view.fov*0.5)))
        }
        if d.ready {
            let p=position(d.aim)
            let live=d.phase == .draw
            let moving=position(d.cross)
            let tint=live && abs(d.release)<0.067 ? mint:lemon
            for i in 0..<4 {
                let a=Float(i)*pi*0.5,f=V2(sin(a),cos(a))
                line(p+f*5.5,p+f*15,5,tar,0.86)
                line(p+f*6,p+f*14,2.5,parchment)
            }
            if live {
                disc(p,1.8,parchment)
                if distance(p,moving)>20 {line(p,moving,1.38,parchment,0.66)}
                ring(moving,7.3,5,tar,0.95)
                ring(moving,7.3,2.45,tint)
            }
            disc(moving,3.4,tar)
            disc(moving,2.15,tint)
        } else if (d.phase == .landed || d.over) && d.elapsed<0.49 {
            let f=sat(d.elapsed/0.49)
            ring(position(d.landing),13+f*19,2.7,d.bust ? coral:d.away ? mint:lemon,1-f)
        }
    }

    func dartPanel(_ g:Game,_ ui:Panels,_ d:DartLeg,_ view:Viewpoint) {
        let ink=0x0b2727,cream=0xffefce,honey=0xffbf5b,pale=0xa5ccc0
        let state=g.state
        let hit=ui.hint("E","A"),exit=ui.hint("F","B"),again=ui.hint("R","X")
        let practice=d.practice
        let title=d.phase == .invite
        let win=d.phase == .won
        let winner=win ? honey:mint
        let tint=d.away ? mint:honey
        let flip=ui.padActive ? "←   →":"A   D"
        fade(0,0,1600,title ? 311:223,0x020e13,title ? 0.97:0.89,0)
        fade(0,645,1600,255,0x020e13,0,0.87)
        // Copper and cream pub crest. Leave both physical slates visible.
        for i in -1...1 {dartMark(V2(79+Float(i)*14,70+Float(abs(i))*3),50,honey,Float(i)*0.36)}
        text("THE OLD FERRY",123,44,23,cream,.black,.left,1,-0.3,0.03)
        text("NORTH KESSOCK",124,82,12,honey,.black,.left,1,2.1)
        let wins=state.pubWins ?? 0
        let success=String(wins)+(wins==1 ? " WIN":" WINS")
        text(success+"   /   "+String(state.playedLegs ?? 0)+" PLAYED",1548,49,15,cream,.black,.right,1,1.06)
        text(state.bestLeg.map{"BEST    \($0) DARTS"} ?? "FIRST WIN    "+money(state.nextPurse),1548,80,14,honey,.bold,.right,1,1.1)
        if title {
            text("LAST ORDERS",800,56,48,cream,.black,.center,1,-1.42,0.087)
            text("THREE DARTS PER VISIT    /    DOUBLE TO FINISH",800,132,14,honey,.black,.center,1,1.75)
            panel(379,657,842,127,14,ink)
            for i in 0...1 {
                let selected=practice==(i==1),x=389+Float(i)*414
                if selected {panel(x,667,408,107,9,honey)}
                text(i==0 ? "301  /  ISLA":"PRACTICE",x+24,689,26,selected ? ink:cream,.black,.left,1,-0.6,0.049)
                text(i==0 ? "Win "+money(state.nextPurse)+"   •   no entry fee":"Throw as long as you like",x+25,735,16,selected ? ink:pale,.bold)
            }
            text(flip+"    Choose game",392,821,16,cream,.bold)
            text(exit+"    Step away",800,821,16,cream,.bold,.center)
            text(hit+"    Play",1208,818,20,honey,.black,.right)
        } else {
            dartPointer(d,view)
            let turn=practice ? d.visits+1:max(1,d.visits+(d.away ? 0:1))
            let who=practice ? "PRACTICE":d.away ? "ISLA’S THROW":"YOUR THROW"
            let top=d.over ? (win ? "YOU WIN":"ISLA WINS"):d.bust ? "BUST":who
            text(top,800,39,37,d.over ? winner:d.bust ? coral:tint,.black,.center,1,-0.61,0.065)
            let desc=practice ? "FREE THROWS":"301   /   DOUBLE OUT"
            text(desc+"   /   VISIT "+String(turn),800,98,13,cream,.black,.center,1,1.59)
            if d.over {
                let amount=win ? "+"+money(d.prize):String(d.player)+" LEFT"
                let count=win ? d.throwsMade:d.scoreCount-d.throwsMade
                panel(412,693,776,99,12,ink)
                text(Board.read(d.landing).name+"   /   "+String(count)+" DARTS",446,727,23,cream,.black)
                text(amount,1154,719,35,winner,.black,.right,1,-0.74,0.063)
                text(exit+"    Step away",430,832,17,cream,.bold)
                text(hit+"    Play again",1170,830,18,honey,.black,.right)
            } else {
                panel(47,697,355,107,10,ink,0.967)
                text(d.bust ? "VISIT CANCELLED":"THIS VISIT",69,715,12,d.bust ? coral:pale,.black,.left,1,1.17)
                for i in 0..<3 {
                    let x=Float(i)*66+73
                    if i<d.marks.count {
                        text(Board.read(d.marks[i]).name,x+20,750,19,d.bust ? coral:cream,.black,.center,1,0,0,61)
                    } else {dartMark(V2(x+17,758),32,i==d.marks.count ? tint:0x59817c,0.4)}
                }
                box(266,717,1,68,pale,0.31)
                text(String(d.visit),333,732,34,tint,.black,.center,1,-1.33,0.045)
                let route=practice || d.bust ? []:d.suggestion
                let card:String,detail:String
                if d.bust {card="BACK TO "+String(d.opening);detail="THE WHOLE VISIT IS VOID"}
                else if !route.isEmpty {
                    card=route.map{$0.name}.joined(separator:"  →  ");detail="CHECKOUT"
                } else if practice {card="TREBLE  3×";detail="OUTER RING 2×    /    BULL 50"}
                else if d.dartsLeft==0 {card="END OF VISIT";detail=d.away ? "YOU’RE NEXT":"ISLA’S NEXT"}
                else {card=String(d.chalk)+" LEFT";detail="FINISH ON A DOUBLE"}
                panel(1198,697,355,107,10,ink,0.967)
                text(detail,1221,715,12,pale,.black,.left,1,1.17)
                text(card,1221,748,23,d.bust ? coral:tint,.black,.left,1,-0.3,0.025,307)
                let brief:String,extra:String
                if d.phase == .flight {brief="";extra=""}
                else if d.phase == .landed {
                    brief=d.bust ? "BUST":d.visit==180 ? "ONE HUNDRED AND EIGHTY":Board.read(d.landing).name
                    extra=""
                } else if d.away {brief="ISLA AT THE LINE";extra=""}
                else if d.phase == .draw {brief=hit+"   RELEASE";extra="Line up the moving dot with the crosshair"}
                else {brief=hit+"   DRAW";extra=ui.hint("WASD","LEFT STICK")+"   Aim       "+ui.hint("SHIFT","RB")+"   Steady"}
                if !brief.isEmpty {
                    let center:Float=extra.isEmpty ? 739:715
                    text(brief,802,center+3,29,ink,.black,.center,0.94,-0.43,0.026,680)
                    text(brief,800,center,29,d.bust ? coral:tint,.black,.center,1,-0.43,0.026,680)
                    text(extra,800,769,17,cream,.bold,.center)
                }
                text(exit+(practice ? "    Step away":"    Step away and keep score"),53,844,15,cream,.bold)
                text(again+(practice ? "    Choose game":"    Restart"),1547,844,15,cream,.bold,.right)
            }
        }
        if state.atOche && g.noticeClock>0 && !d.restarting {
            panel(570,151,460,43,7,tar,0.92);text(g.notice,800,165,15,cream,.bold,.center,1,0,0,432)
        }
        if d.restarting {
            box(0,0,1600,900,tar,0.57)
            panel(457,316,686,268,16,ink)
            text("WIPE THE BOARD?",800,365,39,cream,.black,.center,1,-0.96,0.04)
            text("You’ll lose this leg and return to the game list.",800,441,18,pale,.bold,.center)
            text(ui.hint("ESC","B")+"    Keep playing",498,520,17,cream,.bold)
            text(hit+"    Restart",1102,520,18,honey,.black,.right)
        }
    }
}
