import Foundation
import simd

extension Doocot {
    static func view(_ g:Game,_ flight:Doo)->Viewpoint {
        let a=flight.first.position,b=flight.second.position
        let play=g.loft
        let turned=flight.stage == .over && flight.outcome == .lost
        if !play.started || flight.stage == .over {
            let guest=flight.outcome == .lost || flight.outcome == .won
            let target=(!play.started || !guest ? a:(a+b)*0.5)+up*(play.started ? 0.052:0.141)
            let drift=0.07*sin(play.lead*0.47)
            let oblique=V3(0.547+drift,0.066,(0.457-drift)*(turned ? -1:1))
            var v=Viewpoint(eye:target+oblique*(guest ? 1.82:1.075),target:target,fov:guest ? 0.567:0.608)
            if !play.started {v.filmShift=V2(0.312,-0.035)}
            return v
        }
        // Do not chase the bird round the circle with a rolling horizon.
        // The boom keeps a steady direction, following the gap between
        // the pair. A side view keeps the north shelf in sight on a miss.
        let time=flight.clock
        let join=ease(1.2,5.15,time)
        let mid=lerp(a,b,0.5*join)+up*0.155
        let span=distance(a,b)*join
        let near=ease(0.5,4.5,time)
        // Open out broadside before the north tower can eclipse Tam.
        let offset=V3(0.821,0.162+0.25*near,mix(0.55,0.02,ease(1.2,4.8,time)))
        let viewDistance=mix(0.869,2.08,near)+span*1.306
        let eye=mid+unit(offset)*viewDistance
        return Viewpoint(eye:eye,target:mid,fov:0.72)
    }
}

extension Canvas {
    private func loftMark(_ p:V2,_ colour:Int,_ scale:Float,_ beat:Float) {
        // Two folded paper wings and a pointed breast.
        let dy=sin(beat)*0.16
        for side:Float in [-1,1] {
            func wing(_ a:Float,_ b:Float)->V2 {p+V2(a*side,b)*scale}
            tri(wing(0,-0.10),wing(0.55,-0.42+dy),wing(1,-0.35+dy),colour)
            tri(wing(0,-0.11),wing(1,-0.35+dy),wing(0.38,0.06),colour)
            tri(wing(0,-0.12),wing(0.37,0.06),wing(0,0.56),colour)
        }
    }
    func loftCard(_ g:Game,_ ui:Panels,_ round:Doo,_ view:Viewpoint) {
        let paper=0xfff2d0,sea=0x102a31,dim=0xa4c3be,brick=0xfc8563,glow=0xffc15a
        let play=g.loft,book=g.state.loftBook ?? DooBook()
        let use=ui.hint("E","A"),exit=ui.hint("F","B")
        let top=round.stage == .over
        let subtitle=play.rival.uppercased()
        let tally=String(book.wins)+(book.wins==1 ? " WIN":" WINS")
        func label(_ words:String,_ x:Float,_ y:Float,_ c:Int,_ size:Float=15) {
            text(words,x,y,size,c,.black,.left,1,1.63)
        }
        if !play.started {fade(0,0,960,900,0x051a21,0.944,0,false)}
        fade(0,0,1600,221,0x05161b,0.84,0)
        fade(0,646,1600,254,0x06161e,0,0.92)
        loftMark(V2(81,72),glow,32,round.clock*5.6)
        text("CANTING   /   DOO CLUB",138,43,23,paper,.black,.left,1,-0.16,0.032)
        label("GLASGOW    •    SOUTH LOFT",139,80,glow,12)
        text(tally+"   /   "+String(book.starts)+" FLOWN",1542,49,16,paper,.black,.right,1,1.29)
        let mark=book.best.map{String(format:"BEST PAIR    %.2f S",$0)} ?? "TAM   /   "+subtitle
        text(mark,1542,81,13,glow,.black,.right,1,1.38)
        if !play.started {
            panel(59,212,272,33,4,glow)
            text("SENGA’S RED CHEQUER",195,220,13,sea,.black,.center,1,1.36,0,244)
            text("Flying a Doo",57,263,71,paper,.black,.left,1,-2.4,0.05)
            text("Bring both birds to the same loft.",62,368,23,paper,.bold)
            let stick=ui.padActive ? "Left stick or D-pad":"W A S D or arrows"
            let rows=[("01",stick,"Close in on "+play.rival+". Follow the cues."),
                      ("02",use+"    Rattle the tin","When the wings match, call them in."),
                      ("03","Hands off","Stay still as they land or you’ll put them up.")]
            for i in rows.indices {
                let y:Float=445+Float(i)*78
                text(rows[i].0,64,y+4,17,glow,.mono)
                text(rows[i].1,115,y,21,paper,.black)
                text(rows[i].2,115,y+32,17,dim,.bold)
            }
            text("RUSTY    /    "+subtitle,1543,783,16,paper,.black,.right,1,1.55)
            text(exit+"    Step away",64,805,18,paper,.bold)
            panel(357,785,362,60,8,glow)
            text(use+"    Let them fly",538,801,21,sea,.black,.center,1,0,0,336)
            return
        }
        if top {
            let won=round.outcome == .won,alone=round.outcome == .alone
            let headline=won ? "A pair for Senga":alone ? "One a side":"Tam takes both"
            let message=won ? "Walk Tam’s brass ring round to the north loft for £45 more.":
                alone ? "Both made their own board. Let the wingbeats match before you call.":
                "Fetch Rusty at the north loft. Tam’s charging her rent."
            panel(310,680,980,147,12,sea,0.964)
            text(headline,348,699,34,paper,.black,.left,1,-0.83,0.032)
            text(message,348,752,20,dim,.bold)
            text(won ? "+"+money(play.award):String(format:"%.1f S",round.clock),1253,703,28,glow,.black,.right)
            text(use+(alone ? "    Try again":"    Back to the quay")+"        "+exit+"    Leave",348,792,16,glow,.black)
            return
        }
        for (bird,mine) in [(round.first,true),(round.second,false)] {
            guard let q=view.project(bird.position+up*0.183),q.z>1 else {continue}
            let p=V2(800+800*q.x,450-450*q.y)
            if p.x<96 || p.x>1504 || p.y<151 || p.y>731 {continue}
            let colour=mine ? glow:mint
            let rise=max(39,min(89,140/q.z))
            let y=p.y-rise
            line(p-V2(0,rise-18),p-V2(0,18),1.6,colour,0.9)
            let w:Float=mine ? 88:142
            panel(p.x-w/2,y-15,w,27,5,sea,0.91)
            text(mine ? "RUSTY":subtitle,p.x,y-10,14,colour,.black,.center,1,0.99,0,w-12)
        }
        let steer=ui.padActive ? "STICK":""
        let pair=round.stage == .inStep
        let prompt:(String,String)
        switch round.cue {
        case .watch:prompt=("","Watch the other bird")
        case .climb:prompt=(ui.padActive ? steer+" ↑":"W   ↑","Climb")
        case .sink:prompt=(ui.padActive ? steer+" ↓":"S   ↓","Drop lower")
        case .tighten:prompt=(ui.padActive ? steer+" ←":"A   ←","Tighten the turn")
        case .widen:prompt=(ui.padActive ? steer+" →":"D   →","Open the turn")
        case .hold:prompt=("","Hold this line")
        case .still:prompt=("","Hands off for landing")
        case .call:prompt=(use,"Call them in")
        }
        let urgent=play.scold && play.flash>0
        let cue=urgent ? "Too close. Stand still.":prompt.1
        let key=urgent ? "":prompt.0
        let tint=urgent ? brick:pair ? glow:mint
        let active=round.stage == .circling || pair
        let spread=active ? "PAIR    "+String(Int(100*sat(round.bond)))+"%":"SOUTH QUAY"
        let clock=active ? String(format:"%.1f s",max(0,Doo.timeLimit-round.clock)):""
        text(spread,64,793,16,tint,.black,.left,1,1.33)
        text(clock,64,825,20,paper,.mono)
        text(exit+"    Step away",1540,820,18,paper,.bold,.right)
        panel(517,749,566,103,12,sea,0.952)
        if !key.isEmpty {
            panel(541,766,112,51,6,tint)
            text(key,597,780,18,sea,.black,.center)
        }
        text(cue,key.isEmpty ? 800:856,771,30,paper,.black,.center,1,-0.49)
        panel(545,828,510,6,3,0x456464)
        let level=pair ? round.together:sat(round.bond)
        if level>0.01 {panel(545,828,510*level,6,3,tint)}
        if pair {
            loftMark(V2(483,791),glow,23,round.first.phase)
            loftMark(V2(1117,791),mint,23,round.second.phase)
        }
    }
}
