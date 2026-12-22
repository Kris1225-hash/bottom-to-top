import Foundation

enum ShortCutTests {
    // Published solutions from the clue sheet. Enter through the normal input API.
    private static let filled:[Int:[String]]=[
        1:["GANGWAY","ICY###A","GEM#TOW","##PRY##","ASH#ROD","F###EAR","THIRSTY"],
        2:["##SMILE","###ORAL","#BYPASS","ALE#TEE","FATHER#","ARIA###","RESTS##"],
        3:["##TASKS","##E#K#U","STATION","#I###A#","ONBOARD","I#U#I##","LOSER##"],
        4:["#MARLIN","#A##ACE","CRUMPET","##DUE##","SADDLER","EWE##E#","AERIAL#"],
        5:["##PUTS#","S#L#APT","WRAPPER","EAT#PAY","PREFERS","TEA#R#T","#RUGS##"],
        6:["ODDS###","IRON###","LAGOON#","#W#O#U#","#LIZARD","###ELSE","###SEEN"]
    ]

    static func run(_ check:(Bool,String)->Void)throws {
        let puzzles=ShortCut.puzzles
        check(puzzles.count>=6 && Set(puzzles.map(\.id))==Set(filled.keys),
              "Short Cut publishes six stable and independent puzzle IDs")
        var footprints=Set<[Bool]>()
        for p in puzzles {
            let ink=Array(filled[p.id]!.joined())
            let open=ink.map{$0 != "#"}
            footprints.insert(open)
            check(p.width==7 && p.height==7 && p.cellCount==ink.count &&
                  p.playableCount==open.filter{$0}.count && open.elementsEqual(open.reversed()) &&
                  (0..<p.cellCount).allSatisfy{p.isOpen($0)==open[$0]},
                  "\(p.title) has its intended symmetric blocked grid")

            let membership=(0..<p.cellCount).map {cell in
                ShortCut.Direction.allCases.compactMap{p.clue(at:cell,direction:$0)?.id}
            }
            let starts=Set(p.clues.map{$0.cells[0]}).sorted()
            let correctNumbers=starts.enumerated().allSatisfy{p.number(at:$0.element)==$0.offset+1}
            var connected:Set<ShortCut.Clue.ID>=[p.clues[0].id]
            var queue=[p.clues[0]]
            while let clue=queue.popLast() {
                for i in clue.cells {
                    for id in membership[i] where connected.insert(id).inserted {queue.append(p.clue(id)!)}
                }
            }
            check(p.clues.count==connected.count && correctNumbers &&
                  p.clues.allSatisfy{clue in
                      clue.length>=3 && clue.text.count<=66 && !clue.text.isEmpty &&
                      clue.cells.filter{membership[$0].count==2}.count*2>=clue.length &&
                      p.number(at:clue.cells[0])==clue.number
                  } &&
                  membership.enumerated().allSatisfy{open[$0.offset] == !$0.element.isEmpty},
                  "\(p.title) numbers and connects every entry, with at least half its letters checked")

            var attempt=ShortCut.State(p)
            var order=[ShortCut.Clue.ID]()
            for _ in p.clues {
                order.append(attempt.activeClue.id)
                _=attempt.jumpClue()
            }
            check(order==p.clues.map(\.id) && attempt.activeClue.id==order[0] &&
                  attempt.jumpClue(-1) && attempt.activeClue.id==order.last,
                  "\(p.title) jumps in reading order and wraps backwards")
            var typed=true
            for clue in p.clues {
                // Begin each clue at its first square even when a crossing already has ink.
                typed = attempt.select(cell:clue.cells[0],direction:clue.direction) && typed
                for cell in clue.cells {
                    typed = attempt.selectedCell==cell && attempt.enter(ink[cell]) && typed
                }
            }
            let solved=attempt.check(.grid)
            check(typed && solved.solved && solved.correct==p.playableCount &&
                  solved.incorrect==0 && solved.empty==0 && solved.revealed==0 &&
                  attempt.filledCount==p.playableCount && attempt.hintCount==0,
                  "\(p.title) accepts the published fill through the normal clue cursor")

            let cell=p.firstCell
            _=attempt.select(cell:cell)
            let other:Character=ink[cell]=="Z" ? "A":"Z"
            _=attempt.enter(other)
            let wrong=attempt.check(.grid)
            check(!attempt.solved && wrong.incorrect==1 &&
                  wrong.correct==p.playableCount-1 && wrong.empty==0,
                  "\(p.title) rejects a complete fill with one wrong square")
            _=attempt.select(cell:cell)
            _=attempt.enter(ink[cell])
            let restored=try roundTrip(attempt)
            check(restored==attempt && restored.solved && restored.valid,
                  "\(p.title) restores the repaired fill")
        }
        check(footprints.count==puzzles.count,"all six editions use different blocked layouts")

        try controls(check)
        try archives(check)
    }

    private static func controls(_ check:(Bool,String)->Void)throws {
        let p=ShortCut.puzzles[0]
        var s=ShortCut.State(p)
        check(s.selectedCell==0 && s.direction == .across &&
              !s.move(.left) && !s.move(.up) && !s.select(cell:Int.max) &&
              s.selectedCell==0 && s.feedback(at:10) == .blocked &&
              p.cell(row:1,column:3)==10 && p.cell(row:-1,column:3)==nil,
              "the cursor stays in bounds and blocks cannot gain input")
        check(s.select(cell:13,direction:.across) && s.direction == .down &&
              !s.switchDirection() && s.move(.left) && s.selectedCell==9 &&
              s.direction == .across && s.switchDirection() && s.direction == .down,
              "arrows skip a run of blocks and crossing toggles preserve the selected square")
        let gangway=ShortCut.Clue.ID(number:1,direction:.across)
        check(s.select(clue:gangway) && s.selectedCell==0 &&
              !s.select(clue:.init(number:999,direction:.down)) &&
              !s.enter("1") && !s.enter("é") && !s.enter("🗞️") && !s.enter("ß") &&
              s.selectedCell==0 && s.letter(at:0)==nil,
              "typing is restricted to Latin letters and invalid keys leave state untouched")
        check(s.enter("a") && s.letter(at:0)=="A" && s.feedback(at:0) == .unchecked &&
              s.selectedCell==1,
              "typed lowercase goes into shared ink and advances to the next square")
        _=s.select(cell:0,direction:.down)
        let inspected=s.check(.cell)
        check(inspected.incorrect==1 && inspected.correct==0 && s.feedback(at:0) == .incorrect &&
              s.activeClue.id == .init(number:1,direction:.down),
              "explicit checking marks the same letter in both directions")
        _=s.select(clue:gangway)
        _=s.select(cell:0,direction:.across)
        let hint=s.hint()
        check(hint==0 && s.hintCount==1 && s.feedback(at:0) == .revealed &&
              s.letter(at:0)=="G" && s.selectedCell==1 && s.activeClue.id==gangway,
              "hint corrects one square and advances in the same clue")
        _=s.select(cell:0)
        check(!s.enter("Z") && !s.erase() && s.letter(at:0)=="G",
              "hint ink cannot be erased or overwritten")
        s.scrub(-1)
        check(s.ribbonIndex==25 && s.ribbonLetter=="Z","the pad ribbon wraps from A back to Z")
        s.scrub(1)
        _=s.select(cell:1)
        check(s.commitRibbon() && s.letter(at:1)=="A" &&
              s.selectedCell==2 && s.backspace() &&
              s.selectedCell==1 && s.letter(at:1)==nil && !s.backspace(),
              "the pad can enter a letter and backspace without moving through a locked hint")
        s.scrub(Int.min)
        s.scrub(Int.max)
        check(s.ribbonIndex==25 && s.valid && !s.solved,
              "large scrub deltas wrap without overflowing or changing the fill")
        for clueCell in s.activeClue.cells {
            let word=Array(filled[p.id]![0])
            _=s.select(cell:clueCell)
            if s.feedback(at:clueCell) != .revealed {_=s.enter(word[clueCell])}
        }
        let cursor=s.selectedCell
        let clueCheck=s.check()
        let reconstructed=try roundTrip(s)
        check(clueCheck.correct==6 && clueCheck.revealed==1 && clueCheck.empty==0 &&
              s.hint()==nil && s.selectedCell==cursor && reconstructed==s &&
              reconstructed.feedback(at:1) == .correct && reconstructed.feedback(at:0) == .revealed,
              "a complete clue stays still, and checks, cursor, ribbon and hints resume together")
    }

    private static func roundTrip(_ s:ShortCut.State)throws->ShortCut.State {
        try JSONDecoder().decode(ShortCut.State.self,from:JSONEncoder().encode(s))
    }

    private static func archives(_ check:(Bool,String)->Void)throws {
        let p=ShortCut.puzzles[0]
        var s=ShortCut.State(p)
        _=s.enter("G")
        _=s.select(cell:0)
        _=s.check(.cell)
        _=s.select(cell:2)
        _=s.hint()
        s.scrub(11)
        let encoded=try JSONEncoder().encode(s)
        let current=try roundTrip(s)
        check(encoded.count<260 && current==s && current.feedback(at:0) == .correct &&
              current.feedback(at:2) == .revealed && current.direction==s.direction &&
              current.ribbonLetter=="L" && current.valid,
              "a partial attempt saves compactly with exact input and feedback")
        let object=try JSONSerialization.jsonObject(with:encoded) as! [String:Any]
        func replacedInk(_ cell:Int,_ letter:Character)->String {
            var word=Array(object["ink"] as! String)
            word[cell]=letter
            return String(word)
        }
        let faults:[(String,String,Any)]=[
            ("new version","version",2),
            ("unknown puzzle","puzzleID",999),
            ("focus on block","selectedCell",10),
            ("negative focus","selectedCell",-1),
            ("oversized focus","selectedCell",Int.max),
            ("unknown direction","direction","diagonal"),
            ("ribbon outside the alphabet","ribbonIndex",26),
            ("short grid","ink","."),
            ("ink on a block","ink",replacedInk(10,"A")),
            ("lowercase ink","ink",replacedInk(0,"g")),
            ("non-ASCII ink","ink",replacedInk(0,"£")),
            ("checked empty square","checked",8),
            ("stale check on a revealed cell","checked",4),
            ("bits outside the grid","revealed",NSNumber(value:UInt64.max)),
            ("revealed letter differs from answer","ink",replacedInk(2,"X")),
            ("negative reveal mask","revealed",-1)
        ]
        for (label,key,value) in faults {
            var edited=object
            edited[key]=value
            let hostile=try JSONSerialization.data(withJSONObject:edited)
            check((try? JSONDecoder().decode(ShortCut.State.self,from:hostile))==nil,
                  "the archive rejects \(label)")
        }
        var wrongAxis=object
        wrongAxis["selectedCell"]=13
        wrongAxis["direction"]="across"
        let invalid=try JSONSerialization.data(withJSONObject:wrongAxis)
        check((try? JSONDecoder().decode(ShortCut.State.self,from:invalid))==nil,
              "the archive rejects a valid square with no clue in the saved direction")
    }
}
