import Foundation
import simd

struct DartBed:Equatable {
    let base,multiplier:Int
    init(_ n:Int,_ m:Int=1){base=n;multiplier=m}
    var points:Int {base*multiplier}
    var closes:Bool {multiplier==2}
    var name:String {
        if base==0 {return "MISS"}
        if base==25 {return multiplier==2 ? "BULL":"25"}
        return (multiplier==3 ? "T":multiplier==2 ? "D":"")+String(base)
    }
    var point:V2 {
        if base==25 {return multiplier==2 ? .zero:V2(0,0.011)}
        guard let k=Board.wedges.firstIndex(of:base) else {return V2(0,0.184)}
        return Board.at(Float(k)*Board.sector,multiplier==3 ? 0.103:multiplier==2 ? 0.166:0.133)
    }
}

extension Board {
    static func read(_ p:V2)->DartBed {
        let r=length(p)
        if r>rim || !r.isFinite {return DartBed(0)}
        if r<=bull {return DartBed(25,2)}
        if r<=outer {return DartBed(25)}
        let a=atan2(p.x,p.y)
        let j=Int(floor(a/sector+0.5))
        let value=wedges[(j+20)%20]
        if r>=double {return DartBed(value,2)}
        return DartBed(value,r>=treble && r<=trebleOut ? 3:1)
    }

    // Keep the shortest available finish for each total. Prefer a large
    // single to a narrow treble if either leaves the same number of darts.
    static let finishes:[[DartBed]]={
        let order=(1...20).reversed()
        var routes=[[DartBed]](repeating:[],count:171)
        for n in Array(order)+[25] {routes[2*n]=[DartBed(n,2)]}
        let beds=order.map{DartBed($0)}+order.map{DartBed($0,3)}+order.map{DartBed($0,2)}+[DartBed(25),DartBed(25,2)]
        for need in 2...3 {
            for bed in beds {
                for left in 2...min(170-bed.points,need==2 ? 50:110) {
                    let n=left+bed.points
                    if routes[n].isEmpty && routes[left].count==need-1 {routes[n]=[bed]+routes[left]}
                }
            }
        }
        return routes
    }()
    static func checkout(_ score:Int,_ darts:Int)->[DartBed] {
        if score<=1 || score>170 {return []}
        let route=finishes[score]
        return route.count<=darts ? route:[]
    }
    static func nextBed(_ score:Int,_ available:Int)->DartBed {
        if let shot=checkout(score,available).first {return shot}
        if score>101 {return DartBed(20,3)}
        if score>60 {return DartBed(19,3)}
        if score>40 {return DartBed(score==41 ? 9:20)}
        return DartBed(score>32 ? score-32:score>16 ? score-16:1)
    }
}

struct DartLeg:Codable,Equatable {
    enum Phase:String,Codable {case invite,aim,draw,flight,landed,won,lost}
    var phase:Phase = .invite
    var playing=true
    var practice=false
    var restarting=false
    var player=301,opponent=301,opening=301
    var away=false
    var scoreCount=0,visits=0
    var previous=0,rival=0
    var bust=false
    var throwsMade=0
    var seed:Int
    var elapsed:Float=0
    var aim=V2(0,0.084)
    var landing=V2.zero
    var marks=[V2]()
    var prize=0
    static let airTime:Float=0.222
    init(_ draw:Int){seed=draw}
    var chalk:Int {away ? opponent:player}
    var over:Bool {phase == .won || phase == .lost}
    var dartsLeft:Int {3-marks.count}
    var visit:Int {bust ? 0:practice ? marks.reduce(0){$0+Board.read($1).points}:opening-chalk}
    var windupTime:Float {marks.isEmpty ? 1.18:0.78}
    var ready:Bool {!away && (phase == .aim || phase == .draw)}
    var suggestion:[DartBed] {practice ? []:Board.checkout(chalk,dartsLeft)}
    var release:Float {phase == .draw ? -cos(elapsed*pi/0.976):0}
    var cross:V2 {
        let pos=aim+V2(0.006*release,0.055*release)
        return pos/max(1,length(pos)/0.216)
    }
    mutating func go(_ phase:Phase) {self.phase=phase;elapsed=0}
    mutating func start(_ alone:Bool) {
        self=DartLeg(seed);practice=alone
        go(.aim)
    }
    mutating func fire() {
        guard ready else {return}
        if phase == .aim {go(.draw);return}
        send(cross)
    }
    mutating func send(_ p:V2) {
        landing=p
        go(.flight)
    }
    mutating func isla() {
        // Aiming for a legitimate double and failing is part of Isla's
        // game too. The same board lookup resolves both players' throws.
        var dice=RNG(seed &+ scoreCount &* 9931 &+ visits &* 7)
        let bed=Board.nextBed(opponent,dartsLeft)
        let base=bed.point
        let r=bed.multiplier==2 ? max(0.007,0.019-Float(visits)*0.0008):0.028
        let scatter=Board.at(dice.f()*tau,sqrt(dice.f())*r)
        send(base+scatter)
    }
    mutating func hit() {
        let bed=Board.read(landing)
        marks.append(landing)
        scoreCount+=1
        if !away {throwsMade+=1}
        if practice {go(.landed);return}
        let left=chalk-bed.points
        bust=left<0 || left==1 || (left==0 && !bed.closes)
        if away {opponent=bust ? opening:left}
        else {player=bust ? opening:left}
        go(chalk==0 ? (away ? .lost:.won):.landed)
    }
    mutating func next() {
        let end=bust || marks.count==3
        if end {
            if away {rival=visit}
            else {previous=visit;visits+=1}
            if !practice {away.toggle()}
            opening=chalk
            marks.removeAll(keepingCapacity:true)
            bust=false
        }
        go(.aim)
    }
    mutating func tick(_ dt:Float,_ controls:Control)->Sound? {
        guard playing && !restarting else {return nil}
        elapsed=min(elapsed+dt,180)
        switch phase {
        case .aim,.draw:
            if away {
                if elapsed>windupTime {isla();return .dart}
            } else {
                if phase == .draw {elapsed=elapsed.truncatingRemainder(dividingBy:1.952)}
                let d=V2(controls.steer,controls.gas)
                let speed:Float=controls.run ? 0.052:0.219
                aim+=d/max(1,length(d))*(speed*dt)
                aim/=max(1,length(aim)/0.205)
            }
        case .flight:
            if elapsed>=Self.airTime {
                hit()
                return over ? (phase == .won ? .success:.wrong):bust ? .wrong:.boardHit
            }
        case .landed:
            let display:Float=bust ? 1.46:marks.count==3 ? 1.05:0.59
            if elapsed>=display {next()}
        default:break
        }
        return nil
    }
    var valid:Bool {
        guard (0...301).contains(player),player != 1,(0...301).contains(opponent),opponent != 1,
              (2...301).contains(opening),marks.count<=3,(0...180).contains(elapsed),
              length(aim)<0.206,length(landing)<0.218,marks.allSatisfy({length($0)<0.218}),
              (0...1_000_000).contains(scoreCount),(0...scoreCount).contains(throwsMade),
              (0...scoreCount).contains(visits),[0,75,301].contains(prize),
              (0...180).contains(previous),(0...180).contains(rival),
              (phase == .won)==(player==0),(phase == .lost)==(opponent==0) else {return false}
        if practice && (away || bust || over || player != 301 || opponent != 301) {return false}
        if bust && phase != .landed {return false}
        if phase == .invite && (!marks.isEmpty || player != 301 || opponent != 301 || away || scoreCount != 0) {return false}
        if phase == .draw && away {return false}
        if restarting && (!playing || phase == .invite || over || practice) {return false}
        if (over || phase == .landed) && marks.isEmpty {return false}
        if marks.count==3 && !over && phase != .landed {return false}
        if phase != .won && prize != 0 {return false}
        if over && (phase == .lost) != away {return false}
        if phase == .flight && elapsed>=Self.airTime {return false}
        if (phase == .landed || over) && marks.last != landing {return false}
        if marks.count>(away ? scoreCount-throwsMade:throwsMade) {return false}
        if !practice {
            var remaining=opening
            for (i,p) in marks.enumerated() {
                let bed=Board.read(p)
                remaining-=bed.points
                let illegal=remaining<0 || remaining==1 || (remaining==0 && !bed.closes)
                if illegal != (bust && i==marks.count-1) || (remaining==0 && i<marks.count-1) {return false}
            }
            if chalk != (bust ? opening:remaining) {return false}
        }
        return true
    }
}

extension Run {
    var atOche:Bool {darts?.playing==true}
    var nextPurse:Int {(pubWins ?? 0)==0 ? 301:75}
    var validDarts:Bool {
        let wins=pubWins ?? 0,played=playedLegs ?? 0
        guard (0...1_000_000).contains(played),(0...played).contains(wins),
              (wins>0)==(bestLeg != nil),bestLeg.map({(6...1_000_000).contains($0)}) ?? true else {return false}
        guard let d=darts else {return true}
        guard d.valid else {return false}
        if d.phase == .won && (d.prize != (wins==1 ? 301:75) || wins==0 || d.throwsMade<(bestLeg ?? 6)) {return false}
        if d.phase == .lost && played<=wins {return false}
        if !d.playing {return !d.over && !d.practice && d.phase != .invite}
        return revision>=11 && !motoring && OldFerry.inReach(pos) && job==nil && trial==nil &&
            !atScope && !atDeck && law.level==0 && lift==0
    }
}

extension Game {
    private func newLeg()->DartLeg {
        DartLeg(Int(state.clock.truncatingRemainder(dividingBy:86400)*60))
    }
    func useOche() {
        guard mode == .street,!state.motoring,OldFerry.inReach(state.pos),state.job==nil,
              state.trial==nil,!state.atDeck,!state.atScope,state.lift==0 else {return}
        guard state.law.level==0 else {say("Lose the patrol first");return}
        state.velocity = .zero;state.yaw=OldFerry.yaw+pi/2
        if state.goal==OldFerry.id {state.goal=nil;nav.choice=""}
        if state.darts==nil {state.darts=newLeg()}
        state.darts?.playing=true
        noticeClock=0;sound?(.blip)
    }
    func leaveOche() {
        guard var leg=state.darts,leg.playing else {return}
        if leg.over || leg.phase == .invite || leg.practice {state.darts=nil}
        else {
            leg.playing=false;leg.restarting=false;state.darts=leg
            say("Isla will keep your score on the board",3.4)
        }
        refresh();store(true)
    }
    func dartChoice() {
        guard state.atOche,let leg=state.darts,leg.phase == .invite else {return}
        state.darts?.practice.toggle();sound?(.blip)
    }
    func resetLeg() {
        guard state.atOche,let leg=state.darts,leg.phase != .invite else {return}
        if leg.practice || leg.over {state.darts=newLeg()}
        else {state.darts?.restarting.toggle()}
        sound?(.blip)
    }
    func dartButton() {
        guard var leg=state.darts,leg.playing else {return}
        if leg.restarting || leg.over {state.darts=newLeg();sound?(.blip);return}
        switch leg.phase {
        case .invite:
            leg.start(leg.practice)
            emit(leg.practice ? "free throws":"Isla • 301 double out");sound?(.accept)
        case .aim,.draw:
            guard leg.ready else {return}
            leg.fire()
            if leg.phase == .flight {sound?(.dart)}
        default:return
        }
        state.darts=leg
    }
    func advanceDarts(_ dt:Float,_ input:Control) {
        guard mode == .street,var leg=state.darts,leg.playing else {return}
        let phase=leg.phase
        if let cue=leg.tick(dt,input) {sound?(cue)}
        let landed=phase == .flight && leg.phase != .flight
        if landed {
            let who=leg.away ? "Isla":"You"
            let result=leg.bust ? "bust":leg.practice ? "\(leg.visit) this visit":"\(leg.chalk) left"
            emit("\(who) • \(Board.read(leg.landing).name) • \(result)")
            if leg.over {
                state.playedLegs=(state.playedLegs ?? 0)+1
                if leg.phase == .won {
                    leg.prize=state.nextPurse
                    state.cash+=leg.prize
                    state.pubWins=(state.pubWins ?? 0)+1
                    state.bestLeg=min(leg.throwsMade,state.bestLeg ?? Int.max)
                    if state.pubWins==1 {state.makeNews("darts")}
                    emit("checked out in \(leg.throwsMade) • £\(leg.prize)")
                } else {emit("Isla checks out")}
            }
        }
        state.darts=leg
        if landed && !leg.practice && (leg.over || leg.bust || leg.dartsLeft==0) {store(true)}
    }
}
