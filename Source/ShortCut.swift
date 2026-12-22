import Foundation

enum ShortCut {
    enum Direction:String,Codable,CaseIterable {
        case across,down

        fileprivate var opposite:Self {self == .across ? .down:.across}
    }

    enum Move {
        case left,right,up,down

        fileprivate var delta:(row:Int,column:Int,direction:Direction) {
            switch self {
            case .left:return (0,-1,.across)
            case .right:return (0,1,.across)
            case .up:return (-1,0,.down)
            case .down:return (1,0,.down)
            }
        }
    }

    enum Scope {case cell,clue,grid}
    enum Feedback {case blocked,empty,unchecked,correct,incorrect,revealed}

    struct Clue:Identifiable,Equatable {
        struct ID:Hashable,Codable {
            let number:Int
            let direction:Direction
        }

        let id:ID
        let text:String
        let cells:[Int]
        var number:Int {id.number}
        var direction:Direction {id.direction}
        var length:Int {cells.count}
    }

    struct Puzzle:Identifiable {
        let id:Int
        let title:String
        let width:Int
        let height:Int
        let clues:[Clue]
        fileprivate let solution:[UInt8]
        fileprivate let playableMask:UInt64
        private let across:[Int?]
        private let down:[Int?]
        private let numbers:[Int?]

        var cellCount:Int {width*height}
        var playableCount:Int {playableMask.nonzeroBitCount}
        var firstCell:Int {clues.first!.cells[0]}

        func cell(row:Int,column:Int)->Int? {
            guard (0..<height).contains(row),(0..<width).contains(column) else {return nil}
            return row*width+column
        }

        func isOpen(_ cell:Int)->Bool {
            (0..<cellCount).contains(cell) && solution[cell] != ShortCut.block
        }

        func number(at cell:Int)->Int? {
            guard numbers.indices.contains(cell) else {return nil}
            return numbers[cell]
        }

        func clues(in direction:Direction)->[Clue] {clues.filter{$0.direction==direction}}

        func clue(_ id:Clue.ID)->Clue? {clues.first{$0.id==id}}

        func clue(at cell:Int,direction:Direction)->Clue? {
            guard (0..<cellCount).contains(cell) else {return nil}
            let index=direction == .across ? across[cell]:down[cell]
            return index.map{clues[$0]}
        }

        fileprivate init(id:Int,title:String,rows:[String],acrossCopy:[Int:String],downCopy:[Int:String]) {
            let height=rows.count,width=rows.first?.utf8.count ?? 0
            precondition((5...8).contains(width) && (5...8).contains(height) && width*height<=64)
            precondition(rows.allSatisfy{$0.utf8.count==width})

            let board=Array(rows.joined().utf8)
            let occupied=board.map{$0 != ShortCut.block}
            precondition(board.allSatisfy{$0==ShortCut.block || (65...90).contains($0)})
            precondition(occupied.elementsEqual(occupied.reversed()))

            func run(_ first:Int,_ direction:Direction)->[Int] {
                let row=first/width,column=first%width
                let last=direction == .across ? width-column:height-row
                let step=direction == .across ? 1:width
                return (0..<last).lazy.map{first+$0*step}.prefix{occupied[$0]}.map{$0}
            }

            var acrossClues=[Clue](),downClues=[Clue]()
            var numbered=[Int?](repeating:nil,count:board.count),number=0
            for i in board.indices where occupied[i] {
                let acrossStart=i%width==0 || !occupied[i-1]
                let downStart=i<width || !occupied[i-width]
                let row=acrossStart ? run(i,.across):[]
                let column=downStart ? run(i,.down):[]
                precondition(row.count != 2 && column.count != 2)
                guard row.count>=3 || column.count>=3 else {continue}
                number+=1
                numbered[i]=number
                if row.count>=3 {
                    guard let text=acrossCopy[number] else {preconditionFailure("Missing Across clue \(number)")}
                    acrossClues.append(Clue(id:.init(number:number,direction:.across),text:text,cells:row))
                }
                if column.count>=3 {
                    guard let text=downCopy[number] else {preconditionFailure("Missing Down clue \(number)")}
                    downClues.append(Clue(id:.init(number:number,direction:.down),text:text,cells:column))
                }
            }

            let clues=acrossClues+downClues
            precondition(acrossClues.count==acrossCopy.count && downClues.count==downCopy.count)
            precondition(!acrossClues.isEmpty && !downClues.isEmpty &&
                         clues.allSatisfy{!$0.text.isEmpty && $0.text.count<=66})
            var horizontal=[Int?](repeating:nil,count:board.count)
            var vertical=horizontal
            for (index,clue) in clues.enumerated() {
                for i in clue.cells {
                    if clue.direction == .across {horizontal[i]=index} else {vertical[i]=index}
                }
            }
            var mask:UInt64=0
            for i in board.indices where occupied[i] {
                precondition(horizontal[i] != nil || vertical[i] != nil)
                mask |= ShortCut.bit(i)
            }
            for clue in clues {
                let other=clue.direction == .across ? vertical:horizontal
                precondition(clue.cells.filter{other[$0] != nil}.count*2>=clue.length)
            }
            var seen:Set<Int>=[0]
            var pending=[0]
            while let index=pending.popLast() {
                let clue=clues[index],other=clue.direction == .across ? vertical:horizontal
                for cell in clue.cells {
                    if let neighbour=other[cell],seen.insert(neighbour).inserted {pending.append(neighbour)}
                }
            }
            let answers=clues.map{clue in clue.cells.map{board[$0]}}
            precondition(seen.count==clues.count && Set(answers).count==clues.count)

            self.id=id;self.title=title;self.width=width;self.height=height
            self.clues=clues;solution=board;playableMask=mask
            across=horizontal;down=vertical;numbers=numbered
        }
    }

    struct CheckResult:Equatable {
        let correct:Int
        let incorrect:Int
        let empty:Int
        let revealed:Int
        let solved:Bool
    }

    struct State:Codable,Equatable {
        let puzzleID:Int
        private(set) var selectedCell:Int
        private(set) var direction:Direction
        private(set) var ribbonIndex:Int=0
        private var ink:[UInt8]
        private var checked:UInt64=0
        private var revealed:UInt64=0

        init(_ puzzle:Puzzle) {
            puzzleID=puzzle.id
            selectedCell=puzzle.firstCell
            direction = .across
            ink=Array(repeating:ShortCut.blank,count:puzzle.cellCount)
        }

        var puzzle:Puzzle {ShortCut.puzzle(id:puzzleID)!}
        var activeClue:Clue {puzzle.clue(at:selectedCell,direction:direction)!}
        var ribbonLetter:Character {ShortCut.alphabet[ribbonIndex]}
        var hintCount:Int {revealed.nonzeroBitCount}
        var filledCount:Int {ink.filter{$0 != ShortCut.blank}.count}
        var solved:Bool {
            let p=puzzle
            return ink.indices.allSatisfy{!p.isOpen($0) || ink[$0]==p.solution[$0]}
        }

        func letter(at cell:Int)->Character? {
            guard ink.indices.contains(cell),ink[cell] != ShortCut.blank else {return nil}
            return ShortCut.alphabet[Int(ink[cell])-65]
        }

        func feedback(at cell:Int)->Feedback {
            let p=puzzle
            guard p.isOpen(cell) else {return .blocked}
            guard ink[cell] != ShortCut.blank else {return .empty}
            let flag=ShortCut.bit(cell)
            if revealed & flag != 0 {return .revealed}
            if checked & flag == 0 {return .unchecked}
            return ink[cell]==p.solution[cell] ? .correct:.incorrect
        }

        @discardableResult mutating func select(cell:Int,direction preferred:Direction?=nil)->Bool {
            let p=puzzle
            let axis=preferred ?? direction
            guard p.isOpen(cell) else {return false}
            selectedCell=cell
            direction=p.clue(at:cell,direction:axis) != nil ? axis:axis.opposite
            return true
        }

        @discardableResult mutating func select(clue id:Clue.ID)->Bool {
            guard let clue=puzzle.clue(id) else {return false}
            focus(clue)
            return true
        }

        /// Step along the current row or column, skipping blocks and stopping at the edge.
        @discardableResult mutating func move(_ motion:Move)->Bool {
            let p=puzzle
            let d=motion.delta
            var row=selectedCell/p.width+d.row
            var column=selectedCell%p.width+d.column
            while let i=p.cell(row:row,column:column) {
                if select(cell:i,direction:d.direction) {return true}
                row+=d.row;column+=d.column
            }
            return false
        }

        @discardableResult mutating func switchDirection()->Bool {
            let next=direction.opposite
            guard puzzle.clue(at:selectedCell,direction:next) != nil else {return false}
            direction=next
            return true
        }

        /// Across in reading order, then Down in reading order, wrapping in either direction.
        @discardableResult mutating func jumpClue(_ step:Int=1)->Bool {
            let clues=puzzle.clues
            let clue=activeClue.id
            guard let index=clues.firstIndex(where:{$0.id==clue}) else {return false}
            let shift=step % clues.count
            guard shift != 0 else {return false}
            focus(clues[(index+shift+clues.count)%clues.count])
            return true
        }

        @discardableResult mutating func enter(_ letter:Character)->Bool {
            guard let key=letter.asciiValue else {return false}
            let upper=(97...122).contains(key) ? key-32:key
            let i=selectedCell
            guard (65...90).contains(upper),revealed & ShortCut.bit(i)==0 else {return false}
            ink[i]=upper
            checked &= ~ShortCut.bit(i)
            advanceInClue(past:i)
            return true
        }

        @discardableResult mutating func erase()->Bool {
            let i=selectedCell
            guard ink[i] != ShortCut.blank,revealed & ShortCut.bit(i)==0 else {return false}
            ink[i]=ShortCut.blank
            checked &= ~ShortCut.bit(i)
            return true
        }

        @discardableResult mutating func backspace()->Bool {
            if erase() {return true}
            let cells=activeClue.cells
            guard let k=cells.firstIndex(of:selectedCell),
                  let previous=cells[..<k].last(where:{revealed & ShortCut.bit($0)==0}) else {return false}
            selectedCell=previous
            erase()
            return true
        }

        mutating func scrub(_ step:Int) {
            ribbonIndex=(ribbonIndex+step%ShortCut.alphabet.count+ShortCut.alphabet.count)%ShortCut.alphabet.count
        }

        @discardableResult mutating func commitRibbon()->Bool {enter(ribbonLetter)}

        @discardableResult mutating func check(_ scope:Scope = .clue)->CheckResult {
            let p=puzzle
            let cells:[Int]
            switch scope {
            case .cell:cells=[selectedCell]
            case .clue:cells=activeClue.cells
            case .grid:cells=Array(ink.indices.filter(p.isOpen))
            }
            var correct=0,incorrect=0,empty=0,hints=0
            for i in cells {
                let flag=ShortCut.bit(i)
                if ink[i]==ShortCut.blank {empty+=1;continue}
                if revealed & flag != 0 {hints+=1;continue}
                checked |= flag
                if ink[i]==p.solution[i] {correct+=1} else {incorrect+=1}
            }
            return CheckResult(correct:correct,incorrect:incorrect,empty:empty,revealed:hints,solved:solved)
        }

        /// Reveal one wrong or empty square in the active clue. Revealed ink is permanent on this attempt.
        @discardableResult mutating func hint()->Int? {
            let p=puzzle
            let selected=selectedCell
            let i:Int
            if ink[selected] != p.solution[selected] {i=selected}
            else if let wrong=activeClue.cells.first(where:{ink[$0] != p.solution[$0]}) {i=wrong}
            else {return nil}
            ink[i]=p.solution[i]
            checked &= ~ShortCut.bit(i)
            revealed |= ShortCut.bit(i)
            selectedCell=i
            advanceInClue(past:i)
            return i
        }

        private mutating func focus(_ clue:Clue) {
            direction=clue.direction
            selectedCell=clue.cells.first{ink[$0]==ShortCut.blank} ?? clue.cells[0]
        }

        private mutating func advanceInClue(past i:Int) {
            let cells=activeClue.cells
            guard let k=cells.firstIndex(of:i),
                  let next=cells.dropFirst(k+1).first(where:{revealed & ShortCut.bit($0)==0}) else {return}
            selectedCell=next
        }

        var valid:Bool {
            guard let p=ShortCut.puzzle(id:puzzleID),ink.count==p.cellCount,
                  p.clue(at:selectedCell,direction:direction) != nil,
                  ShortCut.alphabet.indices.contains(ribbonIndex),
                  (checked | revealed) & ~p.playableMask==0,checked & revealed==0 else {return false}
            for i in ink.indices {
                let value=ink[i],flag=ShortCut.bit(i)
                if !p.isOpen(i) && value != ShortCut.blank {return false}
                if value != ShortCut.blank && !(65...90).contains(value) {return false}
                if checked & flag != 0 && value==ShortCut.blank {return false}
                if revealed & flag != 0 && value != p.solution[i] {return false}
            }
            return true
        }

        private enum CodingKeys:String,CodingKey {
            case version,puzzleID,selectedCell,direction,ribbonIndex,ink,checked,revealed
        }

        init(from decoder:Decoder)throws {
            let data=try decoder.container(keyedBy:CodingKeys.self)
            let version=try data.decode(Int.self,forKey:.version)
            puzzleID=try data.decode(Int.self,forKey:.puzzleID)
            guard version==1,let p=ShortCut.puzzle(id:puzzleID) else {
                throw DecodingError.dataCorruptedError(forKey:.puzzleID,in:data,
                    debugDescription:"Unavailable Short Cut puzzle or save version")
            }
            selectedCell=try data.decode(Int.self,forKey:.selectedCell)
            direction=try data.decode(Direction.self,forKey:.direction)
            ribbonIndex=try data.decode(Int.self,forKey:.ribbonIndex)
            checked=try data.decode(UInt64.self,forKey:.checked)
            revealed=try data.decode(UInt64.self,forKey:.revealed)
            let raw=try data.decode(String.self,forKey:.ink)
            guard raw.utf8.count==p.cellCount else {
                throw DecodingError.dataCorruptedError(forKey:.ink,in:data,debugDescription:"Wrong grid size")
            }
            ink=Array(raw.utf8)
            guard valid else {
                throw DecodingError.dataCorruptedError(forKey:.ink,in:data,debugDescription:"Invalid Short Cut state")
            }
        }

        func encode(to encoder:Encoder)throws {
            var data=encoder.container(keyedBy:CodingKeys.self)
            try data.encode(1,forKey:.version)
            try data.encode(puzzleID,forKey:.puzzleID)
            try data.encode(selectedCell,forKey:.selectedCell)
            try data.encode(direction,forKey:.direction)
            try data.encode(ribbonIndex,forKey:.ribbonIndex)
            try data.encode(checked,forKey:.checked)
            try data.encode(revealed,forKey:.revealed)
            try data.encode(String(decoding:ink,as:UTF8.self),forKey:.ink)
        }
    }

    static let alphabet=Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    fileprivate static let blank:UInt8=46
    fileprivate static let block:UInt8=35

    fileprivate static func bit(_ cell:Int)->UInt64 {1<<UInt64(cell)}

    static func puzzle(id:Int)->Puzzle? {byID[id]}
    private static let byID=Dictionary(uniqueKeysWithValues:puzzles.map{($0.id,$0)})

    // IDs identify published grids. Add a new ID when the fill or numbering changes.
    static let puzzles:[Puzzle]=[
        Puzzle(id:1,title:"Along the quay",rows:[
            "GANGWAY",
            "ICY###A",
            "GEM#TOW",
            "##PRY##",
            "ASH#ROD",
            "F###EAR",
            "THIRSTY"
        ],acrossCopy:[
            1:"Footbridge from quay to ferry",
            5:"Like an untreated road after a frost",
            6:"Precious stone, or an absolute find",
            7:"Pull a stranded car behind a van",
            8:"Nose into somebody else’s business",
            9:"Powder left after a fire",
            10:"Long, slender fishing pole",
            13:"Part of you that picks up the radio",
            14:"Ready for a pint of water"
        ],downCopy:[
            1:"A booking at the Slipway, for a band",
            2:"Playing card marked with a single pip",
            3:"A dryad is this sort of spirit",
            4:"Swing left or right around a vertical axis",
            7:"Pump these up before a long drive",
            9:"Towards the stern",
            11:"Cereal grain in porridge",
            12:"How the laundry should be before folding"
        ]),
        Puzzle(id:2,title:"Round the town",rows:[
            "##SMILE",
            "###ORAL",
            "#BYPASS",
            "ALE#TEE",
            "FATHER#",
            "ARIA###",
            "RESTS##"
        ],acrossCopy:[
            1:"Upturn of the lips when pleased",
            6:"Spoken rather than written",
            7:"Road that takes traffic round a town",
            9:"A pint of bitter at the Last Stop is one",
            10:"Little stand for a golfer’s first shot",
            11:"Dad, more formally",
            13:"Solo song in an opera",
            14:"Marks of silence in a musical score"
        ],downCopy:[
            2:"Bucket’s partner for cleaning a floor",
            3:"Fuming with annoyance",
            4:"Light source in a CD player",
            5:"What follows ‘somewhere’ when you mean a different place",
            7:"Sound out loudly, like a stuck horn",
            8:"Legendary Himalayan snow creatures",
            9:"At a distance, after ‘from’",
            12:"A bowler or a trilby, for one"
        ]),
        Puzzle(id:3,title:"Last stop",rows:[
            "##TASKS",
            "##E#K#U",
            "STATION",
            "#I###A#",
            "ONBOARD",
            "I#U#I##",
            "LOSER##"
        ],acrossCopy:[
            1:"Jobs on a to-do list",
            4:"What you select with the radio dial",
            7:"Built into a vehicle, as a computer might be",
            10:"Runner-up in a two-person contest"
        ],downCopy:[
            1:"Brew made by steeping leaves",
            2:"One of a pair of runners for the slopes",
            3:"Star behind those clouds",
            5:"Metal coating on a baked-bean can",
            6:"Blade and handle for rowing",
            7:"Lubricant checked with a dipstick",
            8:"A Wren on the Steel End route carries a queue as one",
            9:"The stuff a bellows blows"
        ]),
        Puzzle(id:4,title:"Tea break",rows:[
            "#MARLIN",
            "#A##ACE",
            "CRUMPET",
            "##DUE##",
            "SADDLER",
            "EWE##E#",
            "AERIAL#"
        ],acrossCopy:[
            1:"Spear-snouted sport fish",
            5:"First-rate, in playground slang",
            6:"Toasted tea-time round with holes on top",
            9:"Expected, as a train at its advertised time",
            10:"Craftsperson who makes riding tack",
            13:"Adult female sheep",
            14:"The bit that picks up FM through the air"
        ],downCopy:[
            1:"Spoil the finish with a scratch",
            2:"Folded strip on the front of a jacket",
            3:"What a gritter is out to prevent",
            4:"Keeper’s mesh behind the goal line",
            7:"Part of a cow that’s milked",
            8:"What a wet verge leaves on the tyres",
            10:"Water on the far side of the seawall",
            11:"Wonder in the face of something immense",
            12:"Slippery, snake-shaped fish"
        ]),
        Puzzle(id:5,title:"In the news",rows:[
            "##PUTS#",
            "S#L#APT",
            "WRAPPER",
            "EAT#PAY",
            "PREFERS",
            "TEA#R#T",
            "#RUGS##"
        ],acrossCopy:[
            1:"Places something on the table",
            5:"Well suited to the occasion",
            7:"This paper, or what’s round a chocolate bar",
            9:"Tuck in",
            10:"Hand over the fare",
            11:"Likes one option better than another",
            12:"Evening meal, in plenty of British homes",
            13:"Small carpets for part of a floor"
        ],downCopy:[
            1:"High stretch of land with a level top",
            2:"People who knock lightly, perhaps at doors",
            3:"Long pole with a point for throwing",
            4:"Cleared the floor with a broom",
            6:"Prearranged meeting between lovers",
            8:"Less commonly seen"
        ]),
        Puzzle(id:6,title:"Down west",rows:[
            "ODDS###",
            "IRON###",
            "LAGOON#",
            "#W#O#U#",
            "#LIZARD",
            "###ELSE",
            "###SEEN"
        ],acrossCopy:[
            1:"Whole numbers like 3, 5 and 7, collectively",
            5:"Press creases out of a shirt",
            6:"Shallow water cut off by a sandbar",
            8:"Cornish headland at the start of Jo’s drive",
            11:"Word after ‘who’ when asking for more names",
            12:"Caught sight of already"
        ],downCopy:[
            1:"What makes a dipstick worth checking",
            2:"Slow speech with drawn-out vowels",
            3:"Animal on a lead outside the pub",
            4:"Nods off briefly between programmes",
            7:"Hospital worker who changes a dressing",
            9:"Cask drink often drawn with a hand pump",
            10:"Fox’s underground home"
        ])
    ]
}
