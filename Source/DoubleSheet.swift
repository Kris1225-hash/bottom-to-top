import Foundation
import simd

// Four contact sheets and a check. Neither of them needs the game, only a Canvas.
//
//     canvas.doubleSheet(0,0,0,1600)          the prints, front and back
//     canvas.doubleSheet(1,0,0,1600)          the flip, developing, and her writing it
//     canvas.doubleSheet(2,0,0,1600)          wear, the envelope and the shine
//     canvas.doubleSheet(3,0,0,1600)          the album, four ways
//     DoublePrint.check(PilotLines.scenes)    what's wrong. Empty is good
//     DoublePrint.report()                    how many triangles everything costs
//
// Where a picture goes there's flat grey with a cross on it. Give doubleSheet a photo name and
// it uses that instead.

extension Canvas {
    // Returns how tall it came out.
    @discardableResult
    func doubleSheet(_ page:Int,_ x:Float,_ y:Float,_ width:Float,photo:String?=nil)->Float {
        let u:Float=width/1600
        let tall:Float=(page==3 ? 1150:900)*u
        box(x,y,width,tall,0x3b444b)
        let names=["The two prints","Turning, developing, writing","Wear and post","The album"]
        text(names[min(max(page,0),3)],x+40*u,y+28*u,20*u,parchment,.bold)
        func spot(_ a:Float,_ b:Float,_ w:Float,_ turn:Float=0)->DoublePrint.Pose {
            return DoublePrint.Pose(x+a*u,y+b*u,w*u,turn:turn)
        }
        switch page {
        case 0:
            doubleCell(.theirs,spot(40,80,480),"theirs, one pip",photo)
            doubleCell(.yours,spot(560,80,480),"yours, two pips",photo)
            doubleCell(.ladder,spot(1080,80,480),"after a week in a pocket",photo,wear:.kept)
            doubleCell(.theirs,spot(40,486,480,1),"read/back/theirs",photo)
            doubleCell(.yours,spot(560,486,480,1),"read/back/yours",photo)
            doubleCell(.ladder,spot(1080,486,480,1),"read/back/ladder",photo)
        case 1:
            for (i,stop) in DoublePrint.stops.enumerated() {
                var p=spot(40+Float(i)*220,96,196)
                p.turn=stop.move.x
                p.lean=stop.move.y
                p.bend=stop.move.z
                p.lift=stop.move.w
                doubleCell(.ladder,p,stop.name+"  "+String(format:"%.2f",stop.t),photo)
            }
            for i in 0..<5 {
                let d:Float=Float(i)*0.25
                doubleCell(.theirs,spot(40+Float(i)*308,316,288),"develop "+String(format:"%.2f",d),photo,develop:d)
            }
            for i in 0..<4 {
                let d:Float=Float(i)/3
                let p=spot(40+Float(i)*386,588,360,1)
                doubleCell(.ladder,p,"written "+String(format:"%.2f",d),photo,written:d)
                if d<1, let end=DoublePrint.tip(.ladder,p,d) {disc(end,4*u,orange,1,12)}
            }
        case 2:
            for (i,wear) in DoublePrint.Wear.allCases.enumerated() {
                let card:DoublePrint.Card=wear == .desk ? .theirs:.ladder
                let a:Float=40+Float(i)*308
                doubleCell(card,spot(a,80,288),wear.rawValue,photo,wear:wear)
                doubleCell(card,spot(a,326,288,1),wear.rawValue,photo,wear:wear)
            }
            let mail=spot(76,596,336)
            doubleEnvelope(mail)
            text("read/envelope",mail.at.x,mail.at.y+142*u,13*u,grayText,.plain,.center)
            doubleCell(.ladder,spot(476,596,336,0.20),"light on the picture",photo)
            doubleCell(.ladder,spot(850,596,336,0.86),"light on the pencil",photo)
            doubleCell(.ladder,spot(1224,596,336,0.44),"nearly edge on",photo)
        default:
            doubleMock(x+40*u,y+84*u,750*u,nil,.kept,0,.bare,photo)
            doubleMock(x+810*u,y+84*u,750*u,.ladder,.kept,0,.bare,photo)
            doubleMock(x+40*u,y+620*u,750*u,.yours,.posted,1,.dry,photo)
            doubleMock(x+810*u,y+620*u,750*u,.ladder,.kept,2,.wet,photo)
            let notes=["before Jo's got it","straight after","posted, and it was dry in Wick","both, and it was wet"]
            for i in 0..<4 {
                let a:Float=i%2==0 ? 415:1185
                let b:Float=i<2 ? 586:1122
                text(notes[i],x+a*u,y+b*u,13*u,grayText,.plain,.center)
            }
        }
        return tall
    }

    private func doubleCell(_ card:DoublePrint.Card,_ pose:DoublePrint.Pose,_ label:String,_ photo:String?,
                            wear:DoublePrint.Wear = .fresh,develop:Float=1,written:Float=1) {
        doubleCard(card,pose,wear:wear,written:written)
        doubleStand(pose,photo)
        doubleGlaze(card,pose,wear:wear,develop:develop)
        let size:Float=max(9,min(13,pose.width*0.045))
        text(label,pose.at.x,pose.at.y+pose.height*0.5+size*1.5,size,grayText,.plain,.center)
    }
    // Your picture if there is one. Flat grey if there isn't.
    private func doubleStand(_ pose:DoublePrint.Pose,_ photo:String?) {
        if let name=photo {
            doublePhoto(name,pose)
            return
        }
        guard let c=pose.corners else {return}
        doubleFill(DoublePrint.Lens(pose),V4(0.47,0.49,0.50,1))
        line(c[0],c[2],pose.width*0.0018,0x5a6166)
        line(c[1],c[3],pose.width*0.0018,0x5a6166)
    }
    // left: 0 is only the corners, 1 is the envelope, 2 is theirs.
    private func doubleMock(_ x:Float,_ y:Float,_ width:Float,_ yours:DoublePrint.Card?,_ wear:DoublePrint.Wear,
                            _ left:Int,_ caption:DoublePrint.Caption,_ photo:String?) {
        doubleAlbum(x,y,width,caption:caption)
        var a=DoublePrint.slot(.left,x,y,width)
        let b=DoublePrint.slot(.right,x,y,width)
        if left==2 {
            doubleCard(.theirs,a,wear:.desk)
            doubleStand(a,photo)
            doubleGlaze(.theirs,a,wear:.desk)
            doubleMounts(a)
        } else if left==1 {
            a.lean = -3.4
            a.width=a.width*0.94
            doubleEnvelope(a)
        } else {
            doubleGap(a)
        }
        guard let card=yours else {
            doubleGap(b)
            return
        }
        doubleCard(card,b,wear:wear)
        doubleStand(b,photo)
        doubleGlaze(card,b,wear:wear)
        doubleMounts(b)
    }
}

extension DoublePrint {
    // MARK: - The check

    // Pass it PilotLines.scenes and it'll make sure the words are still the same words.
    static func check(_ script:[String:[(String,String)]]=[:])->[String] {
        var wrong:[String]=[]
        checkWords(script,&wrong)
        checkHolding(&wrong)
        checkFaces(&wrong)
        checkAlbum(&wrong)
        return wrong
    }

    private static func checkWords(_ script:[String:[(String,String)]],_ wrong:inout [String]) {
        for card in Card.allCases {
            for ch in card.words.joined() where ch != " " {
                if loveday[ch] == nil {wrong.append("Loveday can't write \(ch)")}
            }
            let set=lines(card).map {$0.text}
            if set != card.words {wrong.append(card.rawValue+": what's laid out isn't what's in the list")}
        }
        for c in Caption.allCases {
            for ch in c.words where ch != " " {
                if jo[ch] == nil {wrong.append("Jo can't write \(ch)")}
            }
        }
        if script.isEmpty {return}
        for card in Card.allCases {
            match(script,"read/back/"+card.rawValue,card.words,&wrong)
        }
        match(script,"read/envelope",["FEBRUARY","WICK"],&wrong)
        match(script,"wick/dry",[Caption.dry.words],&wrong)
        match(script,"wick/wet",[Caption.wet.words],&wrong)
    }
    private static func match(_ script:[String:[(String,String)]],_ key:String,_ words:[String],_ wrong:inout [String]) {
        guard let said=script[key] else {
            wrong.append("no "+key+" in the script")
            return
        }
        let heard:[String]=said.map {$0.1}
        if heard != words {wrong.append(key+" has changed")}
    }

    private static func checkHolding(_ wrong:inout [String]) {
        let h=hole(100,50,620)
        if abs(h.w*3-h.h*4)>0.02 {wrong.append("the hole isn't 4:3")}
        let flat=Pose(100,50,620)
        let want:[V2]=[V2(h.x,h.y),V2(h.x+h.w,h.y),V2(h.x+h.w,h.y+h.h),V2(h.x,h.y+h.h)]
        if let got=flat.corners {
            for i in 0..<4 {
                let d:V2=got[i]-want[i]
                if abs(d.x)+abs(d.y)>0.05 {wrong.append("corner \(i) of the hole is out by \(d.x), \(d.y)")}
            }
        } else {
            wrong.append("a flat print's showing its back")
        }
        if flat.flipped(0).side != .front {wrong.append("the flip doesn't start on the picture")}
        if flat.flipped(1).side != .back {wrong.append("the flip doesn't end on the pencil")}
        // The picture side's still the nearer one here, but only just, and you can't see it.
        if Pose(0,0,620,turn:0.4999).corners != nil {wrong.append("there's still a picture dead edge on")}

        // Turning over, both ways round, in steps that land on dead edge on. All of these have the
        // middle of the card at nought, so there's no rounding to hide behind.
        for way in 0..<2 {
            let start=Pose(-310,-217.5,620,turn:Float(way))
            for step in 0...1000 {
                let t:Float=Float(step)/1000
                if let what=trouble(start.flipped(t)) {
                    wrong.append("the card \(what) at \(t), going round \(way)")
                    break
                }
            }
        }
        // Then held still at any angle, bent as far as it goes, and through edge on a hair at a time.
        var turns:[Float]=[]
        for step in 0...400 {turns.append(Float(step)/200)}
        for middle in [0.5,1.5] as [Float] {
            for step in -200...200 {turns.append(middle+Float(step)*0.00002)}
        }
        for bend in [-1,0,1] as [Float] {
            for turn in turns {
                if let what=trouble(Pose(-310,-217.5,620,turn:turn,bend:bend)) {
                    wrong.append("the card \(what) at turn \(turn), bend \(bend)")
                    break
                }
            }
        }
    }

    // What's wrong with a card held like this, if anything is. A side that's drawn has to read
    // left to right the whole way across. A side that isn't has to be one you couldn't have seen,
    // and then there has to be an edge to look at instead. The slack's a ten thousandth of a
    // point, which is only there for the sums.
    private static func trouble(_ p:Pose)->String? {
        let lens=Lens(p)
        let slack:Float=0.0001
        var last:Float=0
        for i in 0...40 {
            let q:V2=lens.map(Float(i)*31,435)-p.at
            let along:Float=q.x*lens.leanC+q.y*lens.leanS
            if !along.isFinite {return "isn't anywhere"}
            if i>0 && lens.seen && along<last-slack {return "folds over"}
            if i>0 && !lens.seen && along>last+slack {return "has lost a side you can see"}
            last=along
        }
        if lens.seen {return nil}
        guard let u=lens.near else {return "disappears"}
        let e:V2=lens.place(u,435,Lens.thick)-lens.place(u,435,-Lens.thick)
        let edge:Float=abs(e.x*lens.leanC+e.y*lens.leanS)
        return edge<p.width*0.005 ? "disappears":nil
    }

    private static func checkFaces(_ wrong:inout [String]) {
        for card in Card.allCases {
            for side in [Side.front,Side.back] {
                for wear in Wear.allCases {
                    let name=card.rawValue+(side == .front ? " front ":" back ")+wear.rawValue
                    let f=drawer.face(Kind(card:card,side:side,wear:wear))
                    let lo=V2(-3,-3)
                    let hi=V2(wide+3,tall+3)
                    let plates:[Plate]=[f.card,f.grain,f.words.line,f.words.grain,f.over,f.dust]
                    for p in plates {
                        let n=stray(p,lo,hi)
                        if n>0 {wrong.append(name+": \(n) points off the card")}
                    }
                    if f.card.ink.isEmpty || f.grain.ink.isEmpty {wrong.append(name+" is blank")}
                    if side == .back {
                        if f.words.line.ink.isEmpty {wrong.append(name+" has nothing written on it")}
                        // Clear of the pips and the edge.
                        if stray(f.words.line,V2(60,60),V2(1085,800))>0 {wrong.append(name+": the writing's run off the form")}
                    }
                    let cost=weigh(card,side,wear)
                    if cost.moving>2200 {wrong.append(name+" costs \(cost.moving) triangles moving")}
                    if cost.still>5600 {wrong.append(name+" costs \(cost.still) triangles standing still")}
                }
            }
        }
    }

    private static func checkAlbum(_ wrong:inout [String]) {
        let lo=V2(-10,-10)
        let hi=V2(spread+10,depth+10)
        if stray(book.base,lo,hi)+stray(book.fine,lo,hi)>0 {wrong.append("the album's got something hanging off it")}
        for (i,c) in Caption.allCases.enumerated() {
            let w=captions[i]
            if c != .bare && w.line.ink.isEmpty {wrong.append(c.rawValue+" hasn't got a caption")}
            if stray(w.line,V2(1040,790),V2(1940,960))>0 {wrong.append(c.rawValue+": the caption's run off the page")}
        }
        let small=V2(-60,-60)
        let big=V2(wide+60,tall+60)
        if stray(mail.paper,small,big)+stray(mail.words.line,small,big)>0 {
            wrong.append("the envelope's got something hanging off it")
        }
    }

    // Points outside the box, or with an ink that isn't one.
    private static func stray(_ plate:Plate,_ lo:V2,_ hi:V2)->Int {
        var n=0
        for d in plate.ink {
            let p:V2=d.p
            let a:Float=d.tint.w
            let ok=p.x.isFinite && p.y.isFinite && a>=0 && a<=1.001
            if !ok || p.x<lo.x || p.x>hi.x || p.y<lo.y || p.y>hi.y {n+=1}
        }
        return n
    }

    // MARK: - What it costs

    // Triangles for the whole thing, with the shadow, the picture and the shine counted at their
    // worst. Moving is grain 0, still is grain 1.
    static func weigh(_ card:Card,_ side:Side,_ wear:Wear)->(moving:Int,still:Int) {
        let f=drawer.face(Kind(card:card,side:side,wear:wear))
        var moving=f.card.triangles+f.over.triangles+f.words.line.triangles+186
        if side == .front {moving+=152}
        let extra=f.grain.triangles+f.dust.triangles+f.words.grain.triangles
        return (moving,moving+extra)
    }
    static func report()->[String] {
        var all:[String]=[]
        for card in Card.allCases {
            for side in [Side.front,Side.back] {
                let w=weigh(card,side,.kept)
                let name=card.rawValue+(side == .front ? " front":" back")
                all.append(name+": \(w.moving) moving, \(w.still) still")
            }
        }
        all.append("album: \(book.base.triangles) plain, \(book.base.triangles+book.fine.triangles) with the fine work")
        let post=mail.paper.triangles+mail.words.line.triangles
        all.append("envelope: \(post) plain, \(post+mail.grain.triangles+mail.words.grain.triangles) with the fine work")
        return all
    }
}
