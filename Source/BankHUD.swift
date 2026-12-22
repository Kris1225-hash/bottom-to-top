import Foundation
import simd

// The key slot is in the glass, so don't map the pointer to the window edges.
// Project both ends of the real track, including the small lift after a knock.
extension PennyBank {
    static func mouseAim(_ x:Float,_ view:Viewpoint)->Float? {
        let extent=HarbourCabinet.aimLimit
        func front(_ d:Float)->Float? {
            view.project(machine.at(V3(d,1.338,-0.01))).map{($0.x+1)*800}
        }
        guard let a=front(-extent),let b=front(extent),abs(b-a)>100 else {return nil}
        return (2*sat((x-a)/(b-a))-1)*extent
    }
}

extension Game {
    // Claim the prompt even where the active job has no local action, so that
    // a random car or door just behind the cabinet never shows an unusable key.
    var pennyPrompt:(String,String)? {
        guard let b=state.penny else {return nil}
        typealias P=PennyBank
        if b.stage == .yard,let near=nearbyCar {
            let n=state.parked[near].id
            if n==P.car && b.prior.paid != 2 {return ("F","Give Win a lift   /   Kestrel")}
            if n==P.van && b.prior.paid != 1 {return ("F","Deliver the money   /   Parcel 83")}
        }
        if b.stage == .driving,let lane=catalog.keastLane,distance_squared(state.pos,lane.bay)<sq(3.42) {
            if state.law.level>0 {return ("","")}
            if keastWouldBlock(lane,b.money==true) {return ("WASD","Pull in clear of the crossing")}
            return abs(state.speed)<1.49 ? ("F","Park here   /   Cross on foot"):("","")
        }
        guard let site=closest,b.goals.contains(site.id) else {return ("","")}
        switch site.id {
        case P.main:return ("E","Switch on the front   /   Loud")
        case P.crank:return ("E","Try the side door   /   Quiet")
        case P.push:return ("E",b.played ? "Back to Safe Harbour":"Play Safe Harbour")
        case P.call:return ("E","Pick up the red telephone")
        case P.vault:return ("E",b.stage == .safe ? "Unlock the strongroom":"Read the book")
        case P.key:return ("E","Take the keys   /   Starts the alarm")
        case P.exit:return ("E","Unlatch the back door")
        case P.gate:return ("E",b.money==true ? "Hand over the book":"Open the gate for Win")
        case P.first,P.second:return ("WASD","Stand beside the driver’s door")
        default:return ("","")
        }
    }
}

private enum ArcadeInk {
    static let sea=0x14393b,deep=0x0d242b,cream=0xffeabc,red=0xad352d,coin=0xffb968
    static let leaf=0xaee4c0,blue=0x21435b,paper=0xf6e4bc,brown=0x744536
}
extension Canvas {
    func bankPanel(_ g:Game,_ ui:Panels,_ b:ChangeRun,_ view:Viewpoint) {
        if b.playing {pusher(g,b,ui,view)}
        else if let page=b.page {passbook(page,ui,g.change.current)}
        else if b.stage == .ending {
            box(0,0,1600,65,0x030908)
            box(0,835,1600,65,0x030908)
            if !ui.showHUD {return}
            if b.curtain>=2.5 {text(ui.hint("E","A")+"     Skip",1554,858,15.5,grayText,.bold,.right)}
        }
        if let line=g.state.story?.nextLine {
            let y:Float=b.playing ? 797:b.page != nil ? 781:717
            let maxWidth:Float=b.playing ? 729:896
            let color=line.voice=="jo" ? lemon:line.voice=="win" ? ArcadeInk.coin:mint
            let w=max(330,min(maxWidth,font.width(line.words,18,.bold)+135)),x=800-w/2
            panel(x+2,y+3,w,88,7,0x030b0e,0.33)
            panel(x,y,w,88,7,0x081719,0.963)
            airPortrait(line.voice,x+10,y+10,68,ui.seconds)
            text(line.name,x+95,y+13,12.5,color,.black,.left,1,1.43)
            _=airText(line.words,x+95,y+35,w-115,44,18,parchment,.bold,1.39)
            if let story=g.state.story {
                box(x+95,y+84,(w-115)*(1-sat(story.remaining/line.seconds)),1.45,color,0.8)
            }
        }
    }

    private func pusher(_ g:Game,_ b:ChangeRun,_ ui:Panels,_ view:Viewpoint) {
        typealias I=ArcadeInk
        let m=g.change.bank,manual=m.drive == .hand,hold=manual && !m.crankEngaged
        let won=m.won,help=m.coinsIn>=80,tag=m.tagHoldTicks>0
        let on=m.lampLit && !won && !tag
        let prize=b.tagSeen ? "Lower shelf":"Upper shelf"
        let x:Float=43,y:Float=52,w:Float=316
        func plate(_ a:Float,_ b:Float,_ width:Float,_ height:Float) {
            panel(a+3,b+6,width,height,13,0x050708,0.41)
            panel(a,b,width,height,12,0xc9924f)
            panel(a+2,b+2,width-4,height-4,10,0xffe5a2)
            panel(a+5,b+5,width-10,height-10,8,I.sea)
            for q in [a+15,a+width-15] {
                for p in [b+15,b+height-15] {
                    disc(V2(q,p),3.3,0xefd294,1,8)
                    line(V2(q-2,p+1),V2(q+2,p-1),1.1,I.deep)
                }
            }
        }
        plate(x,y,w,215)
        text("P E N N Y   B A N K",x+w/2,y+20,12.5,I.coin,.black,.center,1,1.3)
        text("Safe Harbour",x+w/2,y+45,31,I.cream,.black,.center,1,-0.4,0.071,272)
        box(x+26,y+94,w-52,1.4,0xcda773)
        let c=V2(x+63,y+137)
        disc(c,28,0x892f1f)
        disc(c,26.5,0xfab76c)
        disc(c,22.4,0xc56739)
        ring(c,19.6,0.9,I.cream,0.71)
        text("2p",c.x,c.y-11,19,I.cream,.black,.center,1,-0.1,0.06)
        let digits=String(format:"%03d",m.coinsIn)
        for (i,k) in digits.enumerated() {
            let a=x+112+Float(i)*30,p=y+116
            panel(a,p,27,43,3,0x041317)
            text(String(k),a+13.5,p+7,25.5,parchment,.mono,.center)
            box(a,p+22,27,1,0x57473c,0.86)
        }
        text("PLAYS",x+214,y+129,13.7,I.cream,.black,.left,1,1.13)
        let shelf=won ? "KEY IN THE CUP":tag ? "TAG    /    MUM":"KEY    /    "+prize.uppercased()
        text(shelf,x+w/2,y+179,13,mint,.black,.center,1,1.53)

        // An indicator with the same travel as the real brass slide. Its
        // shape and words carry the timing even without the change of colour.
        let top:Float=291
        plate(x,top,w,120)
        let p=x+31,wide=w-62
        let notice=won ? "Take the call":help ? "One last push":tag ? "Tag turned":hold && !on ? "Handle stopped":on ? "Drop now":"Watch the light"
        let tint=on ? mint:I.cream
        text(notice.uppercased(),x+w/2,top+20,17.1,tint,.black,.center,1,0.87)
        panel(p,top+54,wide,15,5,I.deep)
        box(p+wide*0.30,top+54,wide*0.2,15,on ? mint:0x559887)
        for a:Float in [0.30,0.5] {box(p+wide*a-1,top+50,2,23,0xecf6d8)}
        let needle=p+wide*m.phase
        tri(V2(needle-7,top+46),V2(needle+7,top+46),V2(needle,top+55),I.cream)
        box(needle-2,top+54,4,17,I.cream)
        let timing=won ? "The red phone is ringing":tag ? "Keep pushing to the cup":help ? "Press drop to free the key":hold ? "Wind to restart the shelf":"Aim at the key. Drop on green."
        text(timing,x+w/2,top+84,14.6,I.cream,.bold,.center,1,0,0,w-44)
        if manual {
            let at:Float=438
            panel(x,at,w,78,9,0x08191c,0.94)
            let alert=b.bangs>=3
            text(alert ? "NEIGHBOUR CALLED":"NOISE",x+20,at+14,13,alert ? coral:I.cream,.black,.left,1,0.6)
            for n in 0..<3 {
                let cx=x+220+Float(n)*30
                ring(V2(cx,at+21),9,2,n<b.bangs ? coral:grayText)
                if n<b.bangs {disc(V2(cx,at+21),5,coral)}
            }
            text(alert ? "Two patrols when the alarm goes":"Three knocks bring a second car",x+20,at+44,14,parchment,.bold,.left,1,0,0,277)
        }
        let big:Float=manual ? 294:254,tx:Float=1250,ty:Float=844-big
        panel(tx+3,ty+5,307,big,10,0x03070a,0.44)
        panel(tx,ty,307,big,10,I.deep,0.969)
        text(manual ? "HAND CRANK":"ELECTRIC",tx+24,ty+19,13.3,I.coin,.black,.left,1,1.24)
        text("2p",tx+281,ty+18,14,I.coin,.mono,.right,0.87)
        box(tx+24,ty+44,258,1,0x55706b)
        func legend(_ i:Int,_ label:String,_ action:String,_ bright:Bool=false) {
            let top=ty+58+39*Float(i)
            let width=key(label,tx+23,top,bright ? mint:I.cream,27)
            text(action,tx+width+34,top+5,16.2,bright ? mint:parchment,.bold,.left,1,0,0,250-width)
        }
        legend(0,ui.hint("A   D","LEFT STICK"),"Move chute")
        legend(1,ui.hint("SHIFT","RB"),"Fine aim")
        legend(2,ui.hint("SPACE","A"),won ? "Step back":help ? "Free key":"Drop 2p",on || help)
        legend(3,ui.hint("B","X"),"Knock on glass")
        if manual {legend(4,ui.hint("G","LB"),hold ? "Wind handle":"Stop handle",hold)}
        legend(manual ? 5:4,ui.hint("F","Y"),"Step back")
        if let q=view.project(PennyBank.machine.at(V3(m.aimX,1.338,-0.01))),!won {
            let px=(1+q.x)*800,py=(1-q.y)*450
            let arrow=on ? mint:I.cream
            line(V2(px-12,py+13),V2(px,py+24),5,0x1e302b)
            line(V2(px+12,py+13),V2(px,py+24),5,0x1e302b)
            line(V2(px-11,py+12),V2(px,py+22),3.6,arrow)
            line(V2(px+11,py+12),V2(px,py+22),3.6,arrow)
            if on && manual && g.state.job?.reply==1 && b.courtesy<3 {
                panel(px-67,py+36,134,34,6,tar,0.94)
                text("WIN    "+(SmallChangeLines.scenes["push/now"]?[min(1,b.courtesy)].1 ?? "Now."),px,py+44,16,I.coin,.bold,.center)
            }
        }
        if g.noticeClock>0 {
            text(g.notice,800,33,16,parchment,.black,.center,1,0,0,593)
        }
    }

    // The passbook is drawn at the game's print resolution. The owner's
    // ledger lines come directly from the same script as the spoken scene.
    private func passbook(_ page:Int,_ ui:Panels,_ lamps:Bool) {
        typealias I=ArcadeInk
        let name=["book/one","book/two","book/last"][page]
        let printout=SmallChangeLines.scenes[name]?.filter{$0.0=="print"}.map{$0.1} ?? []
        guard printout.count>=2 else {return}
        box(0,0,1600,900,0x050d17,0.61)
        let first=v.count
        panel(277,97,1064,606,23,0x100e10,0.52)
        panel(264,81,1064,606,23,0x4a1f25)
        panel(264,75,1064,602,23,0x823439)
        panel(271,81,1050,587,18,0xc6804e)
        panel(273,83,1046,583,18,0x752d34)
        for i in 0...55 {
            box(289+Float(i)*18,665,10,1.7,I.coin,0.68)
            box(289+Float(i)*18,85,10,1.7,I.coin,0.68)
        }
        for side in 0...1 {
            let a:Float=side==0 ? 289:798
            for j in (0...4).reversed() {
                let n=Float(j)
                panel(a+Float(2*side-1)*n*1.3,97+n*3,505,544,9,j==0 ? I.paper:j%2==0 ? 0xcca669:0xe7d3a5)
            }
            for i in 0..<11 {
                let pos:Float=216+Float(i)*36
                box(a+24,pos,457,1.45,0x477c8b,0.45)
            }
            for i in 0...1 {box(a+70+Float(i)*6,128,1.8,486,I.red,0.49)}
            box(a+24,178,457,2,I.blue,0.73)
            box(a+24,183,457,1,I.blue,0.7)
            text(side==0 ? "JUNIOR SAVINGS":"TRURO    /    LITTLE OPE",a+94,143,14.6,I.blue,.black,.left,1,1.43)
            text(String(format:"%02d",page*2+side+1),a+460,139,18,I.red,.mono,.right)
        }
        var marks=SeededPaper()
        for _ in 0..<210 {
            let x=298+marks.rand()*985,y=103+marks.rand()*528
            box(x,y,0.84+marks.rand()*2.3,1.1,0x92603a,0.3)
        }
        // A pencil drawing of his boat, quite too large for Penryn harbour.
        // Wavering strokes and overlapping ends are intentional.
        func pencil(_ a:V2,_ z:V2,_ c:Int,_ thick:Float=3.8) {
            for j in 0..<3 {
                let wiggle:Float=j==0 ? 1.1:3.8
                var old=a+V2(marks.rand()-0.5,marks.rand()-0.5)*wiggle
                let steps=max(1,Int(distance(a,z)/10))
                for k in 1...steps {
                    let point=a+(z-a)*(Float(k)/Float(steps))+V2(marks.rand()-0.5,marks.rand()-0.5)*wiggle
                    line(old,point,j==0 ? thick:thick*0.42,c,j==0 ? 0.78:0.32);old=point
                }
            }
        }
        func path(_ points:[V2],_ col:Int) {
            for i in 1..<points.count {pencil(points[i-1],points[i],col)}
        }
        func sketch(_ x:Float,_ y:Float) {
            let sky=0x236591,sun=0xd68126
            for j in 0..<3 {
                let h=y+174+Float(j)*9
                for k in 0...8 {
                    let a=x+Float(k)*37.5+Float(j%2)*6
                    path([V2(a,h-5),V2(a+17,h+3),V2(a+37,h-5)],sky)
                }
            }
            path([V2(x+29,y+123),V2(x+276,y+116),V2(x+237,y+168),V2(x+60,y+171),V2(x+29,y+123)],sky)
            path([V2(x+64,y+121),V2(x+60,y+77),V2(x+167,y+69),V2(x+171,y+120)],I.red)
            path([V2(x+51,y+78),V2(x+178,y+69)],I.red)
            let post=V2(x+191,y+3)
            pencil(post,V2(x+189,y+119),I.brown)
            pencil(post,V2(x+257,y+117),I.brown,2.5)
            path([post,V2(x+147,y+21),V2(x+191,y+32),post],I.red)
            for i in 0...2 {
                let p=V2(x+86+Float(i)*29,y+97-Float(i)*2)
                ring(p,9,3,sky,0.88,10);ring(p+V2(1.1,1),9,2,sky,0.58,12)
            }
            for j in 0...5 {
                let k=Float(j)
                pencil(V2(x+47+k*2.8,y+132+5*k),V2(x+262-k*3,y+127+5*k),sky,3.8)
            }
            let mid=V2(x+281,y+45)
            disc(mid,17,sun,0.5,16);ring(mid+V2(1,1),17,3,sun,0.79)
            for j in 0..<10 {let ray=dir(Float(j)*tau/10);pencil(mid+ray*22,mid+ray*34,sun,3)}
            path([V2(x+5,y+34),V2(x+18,y+40),V2(x+31,y+32)],I.brown)
            path([V2(x+32,y+20),V2(x+41,y+26),V2(x+51,y+17)],I.brown)
        }
        let label=SmallChangeLines.scenes["book/one"]!.filter{$0.0=="print"}.map{$0.1}
        text(label[0],392,218,34,I.red,.black,.left,1,1.1,0.057,335)
        text(label[1],398,283,30,I.blue,.bold,.left,1,1.14,0.101,332)
        text(label[2],394,336,22.3,I.blue,.bold,.left,1,0.4,0.071,340)
        sketch(386,378)
        let pen=0x234867
        if page==0 {
            text("Account",895,223,20,I.blue,.bold,.left,0.84,0,0.14)
            text("0001",1248,217,25,I.red,.mono,.right)
            text("In trust",895,328,29,pen,.bold,.left,1,0.6,0.16)
            // A clipping held down with two scraps of old tape.
            let photo=v.count
            box(1089,276,144,158,0x422337,0.26)
            box(1084,269,144,158,0xfff9e8)
            keastPrint(1090,275,132)
            box(1123,260,59,18,0xe1c173,0.72)
            box(1123,419,59,14,0xe1c173,0.72)
            for n in photo..<v.count {
                let c=V2(1156,348),q=v[n].pos.lowHalf-c
                v[n].pos.lowHalf=c+V2(q.x*0.9968-q.y*0.0799,q.x*0.0799+q.y*0.9968)
            }
            text("F. Hocking",899,471,41,pen,.bold,.left,0.95,0.2,0.195,335)
            path([V2(893,532),V2(1140,516),V2(1079,537),V2(1184,526)],pen)
        } else if page==1 {
            for (i,entry) in printout.enumerated() {
                let words=entry.split(separator:" ").map(String.init)
                let y:Float=262+Float(i)*108
                text(words.first ?? "",902,y,23,pen,.bold,.left,1,0,0.08)
                text(words.dropFirst().first ?? "",1189,y,25,pen,.mono,.right)
                if words.count>2 {text(words.dropFirst(2).joined(separator:" "),1076,y+38,21.4,I.red,.bold,.left,0.88,0.34,0.129)}
            }
            box(1059,190,1.6,392,I.red,0.45)
        } else {
            text("Balance carried forward",894,223,20,I.blue,.bold,.left,0.92,0,0.11)
            text(printout[0],890,313,35,pen,.bold,.left,1,0.1,0.096,365)
            box(891,364,354,2,I.red);box(891,369,354,1.4,I.red)
            text(printout[1],895,411,29,pen,.bold,.left,1,0.27,0.172,335)
            let seal=V2(1136,531)
            for r:Float in [55,51,37] {ring(seal,r,1.83,I.red,0.66)}
            text("2p",seal.x,seal.y-17,29,I.red,.black,.center,0.67,0.25,0.08)
            for j in 0..<23 {let d=dir(Float(j)*tau/23);disc(seal+d*44,1.9,I.red,0.6,7)}
        }
        fade(743,99,53,540,0x48201a,0,0.33,false)
        fade(796,99,47,540,0x48201a,0.29,0,false)
        box(795,102,2,537,0xd2a475)
        for y:Float in [173,351,552] {box(792,y,7,29,0x553d33,0.66);box(794,y+2,3,24,0xb69c7d)}
        // A small angle, as if laid on the desk in front of Jo.
        let spin:Float=[-0.027,0.013,-0.013][page]
        let pivot=V2(800,360)
        for i in first..<v.count {
            let q=v[i].pos.lowHalf-pivot
            v[i].pos.lowHalf=pivot+V2(q.x*cos(spin)-q.y*sin(spin),q.x*sin(spin)+q.y*cos(spin))
        }
        let next=page==2 ? "Close book":page==0 && lamps ? "Cut power and turn page":"Turn page"
        panel(404,703,792,51,7,tar,0.97)
        text("0"+String(page+1)+"   /   03",427,720,15,grayText,.mono)
        text(ui.hint("E","A")+"    "+next,801,719,16.7,lemon,.black,.center)
        text(ui.hint("F","Y")+"    Step back",1170,721,14,parchment,.bold,.right)
    }
}
private struct SeededPaper {
    var n:UInt32=3681
    mutating func rand()->Float {
        n=n &* 1664525 &+ 1013904223
        return Float(n>>16)/65535
    }
}
