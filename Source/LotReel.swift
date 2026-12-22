import Foundation
import simd

/// Cuts are defined by game events. Even a short edit still plays the whole
/// job, including the save slots, and uses the same physical button presses.
final class LotReel {
    enum Selection {case scenes, whole, coach, roadside}
    let reel:ReelWriter?
    let selection:Selection
    private var scene=""
    private var count=0,holds=0,frames=0
    private var previous=0,loaded=0,rolling=0
    private var photographed=Set<String>()
    private var title:String

    init(_ q:QA)throws {
        if q.opt.has("--last-bus") {selection = .coach;title="The last coach"}
        else if q.opt.has("--roadside") {selection = .roadside;title="The quiet"}
        else if q.opt.has("--full-job") {selection = .whole;title="Lot 47"}
        else {selection = .scenes;title="Not yet"}
        reel=q.opt.has("--contact-sheet") ? nil:try ReelWriter(q,title)
        q.log(title+" • "+(reel==nil ? "shot proof":"retail camera and stereo mix"))
    }

    private func decide(_ run:Run,_ index:Int)->String? {
        if selection == .whole {return "one-take"}
        guard let b=run.sale else {return nil}
        let t=b.age
        if selection == .roadside {
            switch b.stage {
            case .open,.breath,.truth,.quiet:return String(describing:b.stage)
            case .choice:return t<2 ? "choices":nil
            default:return nil
            }
        }
        if b.watchingCoach {
            guard let time=b.boarding else {return selection == .coach ? "four-thousand-seven":nil}
            if time<1.39 {return "exchange"}
            if time<5.63 {return "front-axle"}
            if time<9.39 {return "boarding"}
            if time<12.66 {return "seat"}
            if time<HedleyBoarding.glassShot {return "gone"}
            if time<16.92 {return "two-fingers"}
            if time<22.68 {return "a-whiting"}
            return selection == .coach ? "answer":nil
        }
        if selection == .coach {return nil}
        switch b.stage {
        case .yard:return t<4.29 ? "front-door":nil
        case .holding:return (0.68..<5.08).contains(t) ? "keep-hold":nil
        case .bidding:
            guard b.dial.number==47 else {return nil}
            if b.dial.now<2.4 {return "the-ring"}
            if b.dial.quote<104 || b.dial.lot.press != nil {return "stop-the-clock"}
        case .locate:return t<2.77 ? "the-back-room":nil
        case .lift:
            if t<2.9 {return "three-wheels"}
            if b.fork.carried != nil {
                if loaded==0 {loaded=index}
                if index-loaded<260 {return "gently"}
            }
        case .strapping:
            if t<3.72 {return "the-rack"}
            if t<7.69 {return "dace"}
            if t<12 {return "the-drip"}
            return "bad-news"
        case .darkness:return t<4.98 ? "the-bung":nil
        case .van:
            if t>2.41 && t<6.5 {return "her-van"}
            if b.distance>205 && b.call>0 && abs(run.speed)>6 {
                if rolling==0 {rolling=index}
                if index-rolling<306 {return "inland"}
            }
        case .breath:
            if (0.56..<4.23).contains(t) {return "the-lid"}
        case .quiet:
            if (15.73..<21.37).contains(t) {return "the-ink"}
        case .run:
            if t<5.58 {return "the-way-back"}
        case .coach:
            if t<2.44 {return "harbour-parade"}
        case .lastSale:
            if b.dial.pounds && b.dial.now<5.6 {return "a-pound"}
        case .name:
            if t<3.63 {return "skipper"}
        case .curtain:
            if t<6.23 {return "birthday"}
        default:break
        }
        return nil
    }

    func record(_ q:QA,_ n:Int)throws {
        guard let key=decide(q.g.state,n) else {reel?.cue=nil;return}
        let cut=key != scene || n>previous+1
        if cut {
            scene=key;holds=0;count+=1
            q.log(String(format:"%6.2f  ",Double(frames)/60)+key+"  •  (n)")
        }
        if let reel {
            try autoreleasepool {try reel.push(q,cut)}
        } else if holds==0 || holds==28 || holds==102 || holds==208 {
            let page=String(format:"lot-%02d-%03d-",count,holds)+key
            if photographed.insert(page).inserted {try autoreleasepool {try q.snap(page)}}
        }
        holds+=1;frames+=1;previous=n
    }

    func close(_ q:QA)throws {
        try reel?.close()
        guard frames>180,count>0 else {throw GameError.message("This branch has no requested footage")}
        q.log(String(format:"%@ • %.3f s • %d frames of play • %d pictures • %d shots",title,Double(frames)/60,frames,reel?.count ?? photographed.count,count))
    }
}
