import Foundation
import simd

/// An edition is a market, not a postal district. Its issue changes after
/// newsworthy events and when a new bundle arrives, never when a tile loads.
enum Wrapper {
    struct Edition {
        let id,name,line:String
        let ink:Int
        init(_ id:String,_ name:String,_ line:String,_ ink:Int) {
            self.id=id;self.name=name;self.line=line;self.ink=ink
        }
    }
    static let editions:[Edition]=[
        Edition("lizard","LIZARD","No paper further south has complained",0x195c48),
        Edition("truro","TRURO","Three spires, one photocopier",0x89352b),
        Edition("west","WEST","Moor, plain and in between",0x1c594c),
        Edition("mk","MILTON KEYNES","At the next roundabout, turn the page",0x23416e),
        Edition("yorkshire","YORKSHIRE","Free. Reader wants to know why",0x843546),
        Edition("cumbria","CUMBRIA","Absorbs up to a pint",0x415941),
        Edition("glasgow","GLASGOW","Nobody asked, but here you are",0x0f5863),
        Edition("highlands","HIGHLANDS","Lights first time",0x69466e),
        Edition("wick","WICK","Hold with both hands",0x283e54),
        Edition("belfast","BELFAST","No relation to the Larne Late",0x196142),
        Edition("orkney","ORKNEY","Weather permitting",0x315069),
        Edition("scilly","SCILLY","Last week's news, if there was a boat",0x07625d)
    ]
    static let byArea=Dictionary(uniqueKeysWithValues:editions.map{($0.id,$0)})
    static let articles=Dictionary(uniqueKeysWithValues:(PressCopy.stories+LotPress.stories).map{($0.key,$0)})
    static let locals=Dictionary(grouping:PressCopy.stories.filter{$0.key.hasPrefix("local/")},by:{ $0.area })
    static func local(_ area:String,_ issue:Int,_ proof:Bool=true)->Scoop {
        let desk=locals[area] ?? locals["all"]!
        let row=desk[max(0,issue-1)%desk.count]
        return !proof && row.key=="local/cumbria-baby" ? desk[0]:row
    }
}

/// A saved copy stores keys, never an unbounded transcript or third party text.
struct PaperIssue:Codable,Equatable {
    let area,lead,inside,local:String
    let number:Int
    var classifieds=[String]()
    var hint:String?
    var puzzle=1
    var valid:Bool {
        Wrapper.byArea[area] != nil && (1...99999).contains(number) &&
        lead != inside && local != inside && local != lead &&
        classifieds.count<=4 && Set(classifieds).count==classifieds.count &&
        classifieds.allSatisfy{$0.hasPrefix("small/") && Wrapper.articles[$0] != nil} &&
        hint.map{$0.hasPrefix("tip/") && Wrapper.articles[$0] != nil} != false &&
        ShortCut.puzzle(id:puzzle) != nil &&
        [lead,inside,local].allSatisfy{Wrapper.articles[$0] != nil}
    }
    var edition:Wrapper.Edition {Wrapper.byArea[area] ?? Wrapper.editions[0]}
    var stories:[Scoop] {[lead,inside,local].compactMap{Wrapper.articles[$0]}}
}

/// The latest copy of each edition and a separate set of saved cuttings.
/// The first witness of a story is enough to print it once. Older articles
/// remain in the file even after another deal changes the live front page.
struct PaperFile:Codable {
    var news=[String]()
    var copies=[PaperIssue]()
    var clippings=[String]()
    var stamps:UInt8=0
    var puzzles=[ShortCut.State]()
    var printing=0
    var sequences=[String:Int]()
    var quiet:Bool?
    var valid:Bool {
        guard news.count<=80,Set(news).count==news.count,
              clippings.count<=96,Set(clippings).count==clippings.count,
              copies.count<=Wrapper.editions.count,Set(copies.map(\.area)).count==copies.count,
              [0,1,3,7,15,31].contains(stamps),printing>=0,printing<=9_999_999,
              sequences.count<=7,sequences.allSatisfy({key,n in
                  Wrapper.serials.contains(key) && (0...printing).contains(n)
              }),
              puzzles.count<=ShortCut.puzzles.count,Set(puzzles.map(\.puzzleID)).count==puzzles.count,
              puzzles.allSatisfy(\.valid) else {return false}
        return news.allSatisfy{($0.hasPrefix("job/") || $0.hasPrefix("street/")) && Wrapper.articles[$0] != nil} &&
            clippings.allSatisfy{Wrapper.articles[$0] != nil} && copies.allSatisfy(\.valid)
    }
    mutating func publish(_ key:String) {
        guard Wrapper.articles[key] != nil,!news.contains(key) else {return}
        if key=="job/19/sell" {news.removeAll{$0=="street/valet"}}
        if key.hasPrefix("job/20/") {news.removeAll{$0.hasPrefix("job/20/")}}
        if key.hasPrefix("job/19/") {news.removeAll{$0.hasPrefix("job/19/")}}
        if key.hasPrefix("job/7/") {news.removeAll{$0.hasPrefix("job/7/")}}
        news.insert(key,at:0)
        if news.count>80 {news.removeLast()}
    }
    mutating func take(_ issue:PaperIssue) {
        copies.removeAll{$0.area==issue.area}
        copies.insert(issue,at:0)
    }
    @discardableResult mutating func clip(_ key:String)->Bool {
        if let i=clippings.firstIndex(of:key) {clippings.remove(at:i);return false}
        guard Wrapper.articles[key] != nil else {return false}
        if clippings.count==96 {clippings.removeLast()}
        clippings.insert(key,at:0)
        return true
    }
    func issue(_ area:String,clock:Float)->PaperIssue {
        let number=1+(Int(clamp(clock,0,100_000_000)/480)+news.count)%99999
        let proved=news.contains("job/5")
        let market=Wrapper.local(area,number,proved)
        let county=Wrapper.local("all",number)
        var localHeadline:String?,second:String?
        for key in news {
            guard let story=Wrapper.articles[key] else {continue}
            if localHeadline==nil && (story.area==area || story.area=="all") {localHeadline=key}
            else if second==nil {second=key}
            if localHeadline != nil && second != nil {break}
        }
        let lead=localHeadline ?? market.key
        // A quiet edition can still carry a wire story from out of town.
        var local=market.key
        if local==lead {local=Wrapper.local(area,number+1,proved).key}
        if local==lead {local=Wrapper.local(area,number+2,proved).key}
        return PaperIssue(area:area,lead:lead,inside:second ?? county.key,local:local,number:number)
    }
}

extension Run {
    mutating func makeNews(_ event:String) {
        if papers==nil {papers=PaperFile()}
        if event=="valet" && demoBook?.deal != .pitch {return}
        papers?.publish("street/"+event)
    }
    mutating func makeFrontPage(_ job:Int) {
        var key="job/"+String(job)
        if job==SaleRoom.job {
            guard let sold=lotBook else {return}
            papers?.news.removeAll{$0.hasPrefix("job/20/")}
            guard sold.early==0,sold.deal != .saw || sold.read.contains("saw") else {return}
            key=sold.issue
        }
        if job==7 {
            guard let ending=story?.ending else {return}
            switch ending {
            case .confession:key+="/confession"
            case .press:key+="/press"
            case .collect:key+="/collect"
            }
        }
        if job==ComfortZone.job {
            guard let deal=demoBook?.deal else {return}
            if deal == .marina && demoBook?.routes.contains(.pitch)==true {
                papers?.news.removeAll{$0.hasPrefix("job/19/")}
                return
            }
            key+="/"+deal.rawValue
        }
        if papers==nil {papers=PaperFile()}
        papers?.publish(key)
        if job==Platers.job {papers?.quiet=hallBook?.loud.map{!$0};makeNews("concert")}
    }
    var paperBackfill:PaperFile {
        if let papers {return papers}
        var proof=self
        for id in done {proof.makeFrontPage(id)}
        return proof.papers ?? PaperFile()
    }
}

struct PaperReader {
    let source:Int?
    var issue:PaperIssue
    var page=0,choice=0,previous=0
    var focus=false
    var issueIndex=0
    var readingCutting=false
    var selectedPuzzle=1
    var solvedAt:Float?
    var age:Float=0,turn:Float=0,direction=1,turns=0
    var note="",toast:Float=0
    var closing:Float?
    var opening:Bool {source != nil && age<0.71}
    var folding:Bool {closing != nil || opening}
    var flap:Float {
        if closing != nil {return 0}
        return ease(0.008,0.205,age)*(1-ease(0.483,0.66,age))
    }
    static let sections=["Front page","On the road","Local","Smalls","Letters","The short cut","Cuttings","Editions"]
    var text:Scoop? {
        guard issue.stories.indices.contains(page) else {return nil}
        return issue.stories[page]
    }
    mutating func say(_ words:String) {note=words;toast=2.26}
}

extension Wrapper {
    static let smalls=(PressCopy.stories+LotPress.stories).filter{$0.key.hasPrefix("small/")}
    static let hints=PressCopy.stories.filter{$0.key.hasPrefix("tip/")}
    static let serials:Set<String>=["milk-one","milk-two","milk-three","parrot-one","parrot-two","susan-one","susan-two"]
}

extension PaperFile {
    func available(_ item:Scoop,_ current:Run)->Bool {
        let name=String(item.key.dropFirst(6))
        switch name {
        case "tub":return current.lotBook.map{$0.deal != .clock && !$0.vanBack && !$0.read.contains("tub")} ?? false
        case "engraved":return current.lotBook?.engraved==false
        case "pockets":return (current.lotBook?.early ?? 0)>0
        case "gloves":return news.contains("job/0")
        case "half-ticket":return quiet==false
        case "half-found":return quiet==true
        case "bookkeeper":return current.done.contains(1)
        case "sofa":return current.done.contains(8)
        case "mugs":return current.done.contains(15)
        case "teeth":return current.done.contains(18)
        case "friday-chair":return current.story?.ending == .confession
        case "lorry":return current.done.contains(7) && current.done.contains(16)
        case "picnic":return current.demoBook?.deal == .pitch
        case "bucket":return current.demoBook?.deal == .sell
        case "tickets","list","towel":return false
        default:break
        }
        if Wrapper.serials.contains(name) {
            if sequences[name] != nil {return false}
            if name.hasSuffix("-one") {return true}
            let series=String(name.prefix(while:{$0 != "-"}))
            let last=series+(name.hasSuffix("-three") ? "-two":"-one")
            guard let ago=sequences[last] else {return false}
            return printing-ago>=2
        }
        return true
    }

    mutating func collect(_ area:String,_ current:Run)->PaperIssue {
        var result=issue(area,clock:current.clock)
        if let previous=copies.first(where:{$0.area==area}),previous.number==result.number &&
            previous.lead==result.lead && previous.inside==result.inside && previous.local==result.local {
            take(previous)
            return previous
        }
        let issueNo=result.number
        let shelf=Wrapper.editions.firstIndex(where:{$0.id==area}) ?? 0
        result.puzzle=1+(issueNo+shelf-1)%ShortCut.puzzles.count
        let pool=Wrapper.smalls.filter{($0.area==area || $0.area=="all") && available($0,current)}
        func pick(_ regional:Bool) {
            let pile=pool.filter{($0.area==area)==regional}
            guard !pile.isEmpty else {return}
            let start=(shelf+issueNo-1)%pile.count
            for i in 0..<pile.count {
                let key=pile[(start+i)%pile.count].key
                if result.classifieds.count<4 {
                    result.classifieds.append(key)
                    let series=String(key.dropFirst(6))
                    if Wrapper.serials.contains(series) {sequences[series]=min(9_999_999,printing+1)}
                }
            }
        }
        pick(true);pick(false)
        let letters=Wrapper.hints.filter { tip in
            switch tip.key {
            case "tip/pips":return current.lifts?.home.contains(0) != true
            case "tip/box":return current.story?.consent==nil
            case "tip/oche","tip/bird","tip/light","tip/ring","tip/tin":return true
            case "tip/dial":return current.canTuneSlipway && current.story?.slipway?.has(.ten)==true
            default:return false
            }
        }
        let privatePost=letters.filter{$0.area==area}
        let post=privatePost.isEmpty ? letters:privatePost
        if !post.isEmpty {result.hint=post[(issueNo+shelf-1)%post.count].key}
        printing=min(9_999_999,printing+1)
        take(result)
        return result
    }

    func crossword(_ id:Int)->ShortCut.State {
        puzzles.first(where:{$0.puzzleID==id}) ?? ShortCut.State(ShortCut.puzzle(id:id) ?? ShortCut.puzzles[0])
    }
    mutating func pencil(_ puzzle:ShortCut.State) {
        if let index=puzzles.firstIndex(where:{$0.puzzleID==puzzle.puzzleID}) {puzzles[index]=puzzle}
        else {puzzles.append(puzzle)}
    }
}

extension Run {
    /// Ordered stamps are awarded by moving on the mainland. Fast travel,
    /// day-ticket starts in the north and total mileage cannot award the run.
    mutating func paperMile(_ p:V2) {
        guard pos.x > -3500 && pos.y>p.y else {return}
        if cycling {
            if p.y<30400 && pos.y>=30400 {makeNews("bicycle")}
            return
        }
        guard driving else {return}
        let n=papers?.stamps ?? 0
        let line:Float
        switch n {
        case 0:line=80
        case 1:line=8_000
        case 3:line=18_000
        case 7:line=28_000
        case 15:line=35_000
        default:return
        }
        guard p.y<line && pos.y>=line else {return}
        if papers==nil {papers=PaperFile()}
        papers?.stamps=(n<<1)|1
    }
}

struct PaperNoise {
    var events=0,id=0,letter=0
    var square:Float=0,chippyUntil:Float=0
    mutating func fire(_ what:Int,_ cell:Int=3,_ alpha:Int=0) {
        events=what;id=id==Int.max ? 1:id+1
        letter=alpha
        square=Float(cell%7)/3-1
    }
}

extension PaperReader {
    var count:Int {Self.sections.count}
    var doingGrid:Bool {page==5 && focus}
    var progress:Float {
        if let elapsed=closing {return 1-ease(0,0.21,elapsed)}
        return source==nil ? ease(0,0.24,age):ease(0.43,0.71,age)
    }
    func story(_ files:PaperFile)->Scoop? {
        switch page {
        case 3:
            guard issue.classifieds.indices.contains(choice) else {return nil}
            return Wrapper.articles[issue.classifieds[choice]]
        case 4:return issue.hint.flatMap{Wrapper.articles[$0]}
        case 6:
            guard files.clippings.indices.contains(choice) else {return nil}
            return Wrapper.articles[files.clippings[choice]]
        default:return text
        }
    }
    mutating func go(_ index:Int,_ step:Int) {
        let next=(index+count)%count
        guard next>=0 && page != next else {return}
        previous=page;page=next;choice=0;focus=false;readingCutting=false;toast=0;turn=0.32
        turns+=step;direction=step<0 ? -1:1
    }
    mutating func move(_ step:Int,_ n:Int) {
        choice=n>0 ? (choice+step+n)%n:0
        toast=0
    }
}

extension Game {
    var freeToRead:Bool {
        let s=state
        return mode == .street && !s.motoring && s.law.level==0 && s.job==nil &&
            s.ride==nil && s.darts==nil && s.trial==nil && !s.atDeck && !s.projecting &&
            s.tow==nil && !atLoft && !s.atBank && !s.atScope && lens==nil && littleLight==nil &&
            transfer==nil && mounting==nil && s.lift<=0.05 && !s.atGig
    }
    var paperPlace:PaperPlace? {
        guard freeToRead,reader==nil else {return nil}
        let s=state
        for site in catalog.paperPlaces where abs(site.p.y-s.pos.y)<3.35 {
            let u=s.pos-site.p
            let front=dir(site.yaw)
            if dot(u,front)<site.kind.size.z*0.5+0.046 || abs(dot(u,right(front)))>1.21 {continue}
            let d=distance_squared(site.stand,s.pos)
            guard d<sq(site.kind == .box ? 1.28:1.52),
                  abs(catalog.standingY(s.pos,s.storey)-site.h)<0.72 else {continue}
            if let other=closest,d>sq(0.55) && distance_squared(other.p,s.pos)<d {continue}
            return site
        }
        return nil
    }
    func takePaper(_ site:PaperPlace) {
        guard reader==nil,freeToRead else {return}
        var files=state.paperBackfill
        let issue=files.collect(site.area,state)
        state.papers=files
        reader=PaperReader(source:site.id,issue:issue,selectedPuzzle:issue.puzzle)
        state.velocity = .zero;displayed=nil
        paperNoise.fire(site.kind == .box ? 1:2)
        emit("Paper • "+issue.edition.name+" • "+String(issue.number))
    }
    func chippyPaper() {
        var file=state.paperBackfill
        _=file.collect("mk",state)
        state.papers=file
        paperNoise.fire(4);paperNoise.chippyUntil=state.clock+1.33
    }
    func pocketPaper() {
        guard reader==nil else {return}
        guard freeToRead else {say("Find a quiet spot on foot first");return}
        guard let issue=state.papers?.copies.first else {say("Pick up The Wrapper at a red news stand");return}
        reader=PaperReader(source:nil,issue:issue,selectedPuzzle:issue.puzzle)
        state.velocity = .zero;displayed=nil
        paperNoise.fire(512)
    }
    func readPaper(_ dt:Float) {
        guard var paper=reader else {return}
        paper.age=min(50000,paper.age+dt);paper.turn=max(0,paper.turn-dt)
        paper.toast=max(0,paper.toast-dt)
        if let elapsed=paper.closing {
            if elapsed+dt>=0.47 {
                reader=nil;state.velocity = .zero;refresh();store(true);return
            }
            paper.closing=elapsed+dt
        }
        reader=paper
    }
    func foldPaper() {
        guard reader?.closing==nil else {return}
        reader?.closing=0;paperNoise.fire(256)
    }
    func paperKey(_ key:String) {
        guard var paper=reader,var files=state.papers,paper.closing==nil else {return}
        if key=="escape" {
            if paper.focus {reader?.focus=false;return}
            if paper.readingCutting {reader?.readingCutting=false;return}
            foldPaper();return
        }
        if key=="f5" {store();reader?.say(notice);return}
        if key=="f9" {load();return}
        if paper.doingGrid {
            var grid=files.crossword(paper.selectedPuzzle)
            let cell=grid.selectedCell
            let already=grid.solved
            switch key {
            case "right":grid.move(.right)
            case "left":grid.move(.left)
            case "down":grid.move(.down)
            case "up":grid.move(.up)
            case " " ,"space","switch":grid.switchDirection()
            case "tab","clue":grid.jumpClue()
            case "backspace","delete":
                if !already && grid.backspace() {paperNoise.fire(128,grid.selectedCell)}
            case "[":grid.scrub(-1)
            case "]":grid.scrub(1)
            case "/","?","hint":
                if !already,let found=grid.hint() {
                    paperNoise.fire(64,found,grid.ribbonIndex);paper.say("One letter from the setter")
                }
            case "check","return":
                let result=grid.check(.grid)
                paper.say(result.incorrect==0 ? "All pencilled letters correct":"Red squares need a second look")
            default:
                let letter=key=="write" ? grid.ribbonLetter:key.uppercased().first
                if !already,(key=="write" || key.count==1),let letter,let n=letter.asciiValue,(65...90).contains(n),grid.enter(letter) {
                    paperNoise.fire(64,cell,Int(n)-65)
                } else {return}
            }
            files.pencil(grid)
            if grid.solved && !already {
                paper.solvedAt=paper.age
                paper.say(grid.hintCount==0 ? "All yours. No help from the setter.":"All in. Well played.")
                sound?(.success)
            }
        } else {
            let n=paper.count
            let dir=key=="up" || key=="[" ? -1:1
            switch key {
            case "left","prev":paper.go(paper.page-1,-1)
            case "right","next":paper.go(paper.page+1,1)
            case "j":foldPaper();return
            case "up","down","[","]":
                switch paper.page {
                case 3:paper.move(dir,paper.issue.classifieds.count)
                case 5:
                    let k=ShortCut.puzzles.count
                    paper.selectedPuzzle=1+(paper.selectedPuzzle-1+dir+k)%k
                case 6:paper.move(dir,files.clippings.count)
                case 7:paper.move(dir,files.copies.count)
                default:paper.go(paper.page+dir,dir)
                }
            case "clip","space","c":
                if let scoop=paper.story(files) {
                    let added=files.clip(scoop.key)
                    paperNoise.fire(added ? 24:32)
                    paper.say(added ? "Pinned to Cuttings":"Unpinned")
                    if paper.page==6 {
                        paper.choice=clamp(paper.choice,0,max(0,files.clippings.count-1))
                        paper.readingCutting=false
                    }
                }
            case "e","return":
                switch paper.page {
                case 5:paper.focus=true
                case 6:if !files.clippings.isEmpty {paper.readingCutting.toggle()}
                case 7:
                    if files.copies.indices.contains(paper.choice) {
                        paper.issue=files.copies[paper.choice]
                        paper.selectedPuzzle=paper.issue.puzzle
                        paper.go(0,1)
                    }
                case 4:
                    if let tip=paper.issue.hint,let site=pressDestination(tip) {
                        target(site.id)
                        foldPaper();return
                    } else {paper.go(5,1)}
                default:paper.go((paper.page+1)%n,1)
                }
            default:
                if let k=Int(key),(1...n).contains(k) {paper.go(k-1,k-1>paper.page ? 1:-1)}
                else {return}
            }
        }
        state.papers=files
        reader=paper
    }

    func pressDestination(_ clue:String)->Site? {
        switch clue {
        case "tip/pips":return catalog.site("shop0")
        case "tip/oche":return catalog.site(OldFerry.id)
        case "tip/light":return catalog.site("end")
        case "tip/box":return catalog.markers.filter{$0.callBox && world.sameLand(state.pos,$0.p)}.min{
            distance_squared($0.p,state.pos)<distance_squared($1.p,state.pos)
        }
        case "tip/bird":return catalog.markers.filter{$0.type == .garage && world.sameLand(state.pos,$0.p)}.min{
            distance_squared($0.p,state.pos)<distance_squared($1.p,state.pos)
        }
        default:return nil
        }
    }
}
