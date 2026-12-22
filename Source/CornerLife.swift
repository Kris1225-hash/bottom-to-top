import simd

enum CornerReaction:String {
    case kindness, sprint, car, horn, bump

    var priority:Int {
        switch self {
        case .sprint:return 0
        case .car:return 1
        case .kindness:return 2
        case .horn:return 3
        case .bump:return 4
        }
    }
}

struct CornerLife {
    struct Speech {
        let words:[String]
        let actors:[UInt]
        let reaction:CornerReaction?
        var beat=0
        var start:Float
        var ends:Float

        var speaker:UInt {actors[beat]}
        var text:String {words[beat]}
        func fade(_ now:Float)->Float {
            ease(0,0.18,now-start)*(1-ease(ends-0.27,ends,now))
        }
    }

    var speech:Speech?
    var pending:(kind:CornerReaction,actor:UInt)?
    var nextAllowed:Float=0
    var nextProbe:Float=0
    var identity:UInt=0
    var pair:[UInt]=[]
    var lingerSince:Float=0
    var yielding:(actor:UInt,ends:Float)?
    private var recent=[UInt:Float]()
    private var lastUse=[String:Int]()
    private var sharedSetupDue:Float=0
    private var used=[String:UInt64]()
    private var generator=RNG(323721)

    mutating func hush() {
        speech=nil;pending=nil;pair.removeAll();yielding=nil
    }

    func rested(_ id:UInt,_ now:Float)->Bool {id==0 || now>=(recent[id] ?? 0)}
    func ready(_ now:Float)->Bool {speech==nil && now>=nextAllowed}
    mutating func request(_ kind:CornerReaction,_ actor:UInt,_ now:Float) {
        guard ready(now),rested(actor,now),(pending?.kind.priority ?? -1)<kind.priority else {return}
        pending=(kind,actor)
    }

    private static func duration(_ words:String)->Float {
        clamp(1.12+Float(words.count)*0.038,1.65,3.45)
    }

    mutating func begin(_ bucket:String,_ actors:[UInt],_ now:Float,reaction:CornerReaction?=nil) {
        guard let choices=CornerLines.scenes[bucket],!choices.isEmpty,choices.count<64,
              choices[0].count==actors.count,actors.allSatisfy({rested($0,now)}) else {return}
        let all=(UInt64(1)<<choices.count)-1
        var seen=used[bucket] ?? 0
        if seen==all {seen=0}
        // The shared setup recurs across every county. Let the other
        // lines carry the locality before the next "Is it far?"
        if reaction==nil,now<sharedSetupDue,choices.count>1 {seen|=1}
        let available=choices.indices.filter {seen & (1<<$0)==0 && $0 != lastUse[bucket]}
        guard !available.isEmpty else {
            used[bucket]=0
            return
        }
        let pick=generator.pick(available),words=choices[pick]
        used[bucket]=seen | (1<<pick)
        lastUse[bucket]=pick
        speech=Speech(words:words,actors:actors,reaction:reaction,start:now,ends:now+Self.duration(words[0]))
        nextAllowed=now+(reaction==nil ? 33:18)+generator.range(0,4)
        recent=recent.filter{$0.value>now}
        for actor in actors {recent[actor]=now+85}
        if reaction==nil && pick==0 {sharedSetupDue=now+150}
        pair.removeAll();yielding=nil
    }

    mutating func advance(_ now:Float) {
        guard var line=speech,now>=line.ends else {return}
        line.beat+=1
        guard line.beat<line.words.count else {speech=nil;return}
        line.start=now+0.16
        line.ends=line.start+Self.duration(line.text)
        speech=line
    }
}

extension Game {
    var cornerContext:Bool {
        guard mode == .street,showIntro<=0,state.job==nil,state.trial==nil,state.law.level==0,
              state.law.cops.isEmpty,state.tow==nil,state.ride==nil,state.blackbird?.order==nil,
              state.story?.nextLine==nil,dispatchLine==nil,littleLight==nil,
              !state.aboard,!state.cycling,!state.atBank,!state.atDeck,!state.atOche,!state.atScope,
              !state.projecting,!flightView,!photoMode,transfer==nil,mounting==nil,
              !displacementBlocksEntry,lens==nil,!change.viewing else {return false}
        return true
    }

    func cornerBucket(_ p:V2)->String? {
        if FirthBank.near(p,205) {return "firth"}
        if Scilly.owns(p) {return "scilly"}
        switch world.district(p)?.id {
        case "antrim":return "ulster"
        case "orkney":return "orkney"
        default:break
        }
        switch world.county(p) {
        case "Cornwall":return "cornwall"
        case "The Midlands":return "midlands"
        case "Yorkshire","North Yorkshire":return "yorkshire"
        case "Perthshire","Highlands","Caithness":return "highlands"
        default:return nil
        }
    }

    private func cornerTag(_ i:Int)->UInt {
        if people[i].cornerID==0 {
            corners.identity &+= 1
            people[i].cornerID=corners.identity
        }
        return people[i].cornerID
    }

    private func cornerInReach(_ w:Walker,_ radius:Float)->Bool {
        distance_squared(w.p,state.pos)<sq(radius) &&
        abs(catalog.contactY(w.p)-catalog.contactY(state.pos))<0.9 &&
        catalog.clear(state.pos,w.p)
    }

    func cornerPose(_ id:UInt)->Walker? {
        guard id != 0 else {return nil}
        return people.first{$0.cornerID==id}
    }

    func cornerReaction(_ kind:CornerReaction,_ i:Int) {
        guard corners.ready(state.clock),cornerContext,people.indices.contains(i),
              corners.rested(people[i].cornerID,state.clock) else {return}
        let id=cornerTag(i)
        corners.request(kind,id,state.clock)
    }

    func cornerFootStep(_ from:V2,_ wish:V2,_ made:V2) {
        let speed=length_squared(state.velocity),running=speed>sq(4.8)
        guard (running || wish != made),speed>sq(0.65),length_squared(wish-from)>0.00001,
              corners.ready(state.clock),cornerContext else {return}
        var reaction:(Int,CornerReaction,Float)?
        for i in people.indices {
            let w=people[i],gap=distance_squared(made,w.p)
            let closing=dot(w.p-from,wish-from)
            guard corners.rested(w.cornerID,state.clock),closing>0,gap<sq(running ? 1.45:0.75) else {continue}
            let blocked=wish != made && distance_squared(w.p,wish)<sq(0.66)
            let kind:CornerReaction=blocked ? .bump:.sprint
            guard (blocked || running),cornerInReach(w,2) else {continue}
            if reaction == nil || kind.priority>(reaction?.1.priority ?? -1) ||
                (kind==reaction?.1 && gap<(reaction?.2 ?? .infinity)) {reaction=(i,kind,gap)}
        }
        if let (i,kind,_)=reaction {cornerReaction(kind,i)}
    }

    func cornerHorn() {
        guard state.driving,corners.ready(state.clock),cornerContext else {return}
        let forward=state.direction
        let listener=people.indices.filter { i in
            let w=people[i],d=w.p-state.pos,ahead=dot(forward,d)
            return ahead>0 && ahead<8.5 && abs(dot(right(forward),d))<1.3+ahead*0.64 &&
                corners.rested(w.cornerID,state.clock) && cornerInReach(w,9.5)
        }.min{distance_squared(people[$0].p,state.pos)<distance_squared(people[$1].p,state.pos)}
        if let i=listener {cornerReaction(.horn,i)}
    }

    private func cornerDriving(_ before:V2,_ beforeSpeed:Float) {
        guard let car=state.car,!people.isEmpty else {return}
        let now=state.clock
        if now>=corners.nextProbe && abs(beforeSpeed)>2 && abs(state.speed)<abs(beforeSpeed)-0.06 && brakeLights,
           let i=people.indices.first(where:{ k in
               let w=people[k]
               guard w.kerb != nil,let z=catalog.zebras[w.ref.id],
                     cornerInReach(w,15) else {return false}
               let toward=z.p-state.pos,q=z.offset(state.pos)
               return dot(state.direction,toward)>2 && abs(q.y)<13 && abs(q.x)<z.half+0.4
           }) {
            let id=cornerTag(i)
            corners.yielding=(id,now+4.8)
        }
        if let watched=corners.yielding {
            if now>watched.ends {corners.yielding=nil}
            else if abs(state.speed)<1.25,let i=people.firstIndex(where:{$0.cornerID==watched.actor}),
                    people[i].kerb?.crossing==true,cornerInReach(people[i],12) {
                cornerReaction(.kindness,i)
            }
        }
        guard now>=corners.nextProbe,abs(beforeSpeed)>3.3,corners.pending==nil else {return}
        let hull=OBB(state.pos,V2(car.model.width,car.model.length),state.yaw)
        let motion=unit(state.pos-before)
        for i in people.indices {
            let w=people[i],delta=w.p-state.pos
            guard length_squared(delta)<sq(car.model.length+1.5),dot(delta,motion)>0.25,
                  corners.rested(w.cornerID,now),hull.distanceTo(w.p)<0.98,cornerInReach(w,9.5) else {continue}
            cornerReaction(.car,i);break
        }
    }

    private func cornerCompany() {
        let now=state.clock
        guard length_squared(state.velocity)<sq(1.1),state.lift<0.18 else {
            corners.pair.removeAll()
            return
        }
        guard now>=corners.nextProbe else {return}
        func suitable(_ w:Walker)->Bool {
            w.kerb==nil && w.panic<=0 && corners.rested(w.cornerID,now) && cornerInReach(w,6.2)
        }
        if corners.pair.count==2,let a=cornerPose(corners.pair[0]),let b=cornerPose(corners.pair[1]),
           suitable(a),suitable(b),distance_squared(a.p,b.p)<sq(4.3) {
            if now-corners.lingerSince>=2.3,let bucket=cornerBucket(a.p) {
                let ids=corners.pair
                corners.begin(bucket,ids,now)
            }
            return
        }
        corners.pair.removeAll()
        let near=people.indices.filter{suitable(people[$0])}
        for a in near {
            let first=people[a]
            if let b=near.first(where:{ b in
                guard a != b else {return false}
                let second=people[b],space=distance_squared(first.p,second.p)
                return space>sq(0.85) && space<sq(3.8) &&
                    (first.strideSpeed<0.25 || second.strideSpeed<0.25 || dot(dir(first.yaw),dir(second.yaw))>0.35) &&
                    catalog.clear(first.p,second.p)
            }) {
                let ids=[cornerTag(a),cornerTag(b)]
                corners.pair=ids
                corners.lingerSince=now
                return
            }
        }
    }

    func advanceCorners(_ before:V2,_ beforeSpeed:Float) {
        guard cornerContext else {
            corners.hush();return
        }
        let now=state.clock
        if let line=corners.speech {
            let roadReaction=line.reaction.map{[CornerReaction.car,.horn,.kindness].contains($0)} ?? false
            let changedMode=state.driving != roadReaction
            let reach:Float=state.driving ? 14:9
            if changedMode || !line.actors.allSatisfy({id in
                cornerPose(id).map{distance_squared($0.p,state.pos)<sq(reach)} ?? false
            }) {
                corners.hush()
            } else {corners.advance(now)}
        }
        if corners.ready(now) {
            if state.driving {cornerDriving(before,beforeSpeed)}
            else if corners.pending==nil {cornerCompany()}
            if let p=corners.pending,let w=cornerPose(p.actor),cornerInReach(w,state.driving ? 14:7) {
                corners.begin(p.kind.rawValue,[p.actor],now,reaction:p.kind)
            }
        }
        if now>=corners.nextProbe {corners.nextProbe=now+0.16}
        corners.pending=nil
    }

    func cornerGlance(_ w:Walker)->(angle:Float,weight:Float)? {
        guard w.cornerID != 0,let line=corners.speech,line.actors.contains(w.cornerID),cornerContext else {return nil}
        let target:V2
        if line.reaction==nil,let partner=line.actors.first(where:{$0 != w.cornerID}),let actor=cornerPose(partner) {
            target=actor.p
        } else {target=state.pos}
        let turn=angle(yawOf(target-w.p)-w.yaw)
        return (clamp(turn,-0.69,0.69),line.fade(state.clock)*(line.speaker==w.cornerID ? 0.93:0.61))
    }
}
