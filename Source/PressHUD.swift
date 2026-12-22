import Foundation
import simd

// Original in-engine photographs. Source frames and crops are filed in
// art/PressFrames.tsv. The press loader holds at most one plate at a time.
enum WirePhoto {
    static let index:[String:String]=[
        "district/lizard":"The lighthouse and mast seen from a launch off Lizard Point.",
        "district/truro":"Truro’s lamps warming up on a night road.",
        "district/west":"Granite blocks above the A30 on Dartmoor.",
        "district/mk":"The grid’s offices and pocket parks, seen from over H6.",
        "district/yorkshire":"The Sheffield stacks against a soft evening sky.",
        "district/cumbria":"The Solway approach around the Gretna road junction.",
        "district/glasgow":"A puffer at the Canting Basin quay beneath the tenements.",
        "district/highlands":"Drumochter’s long climb below the summit receiver.",
        "district/wick":"Dunnet Head light above the Caithness coast at dusk.",
        "district/belfast":"The yellow cranes above Belfast’s brick streets.",
        "district/orkney":"Kirkwall’s red sandstone towers in evening light.",
        "district/scilly":"Hugh Town curving round its inlet.",
        "job/0":"The wet kerb outside the pub where the call first went out.",
        "job/1":"Late light and wet road outside the Truro shopfronts.",
        "job/2":"The stones beside the Salisbury Plain timing road.",
        "job/7/confession":"The transmitter mast and lighthouse at Dunnet Head.",
        "job/7/press":"A north Antrim light above the sea.",
        "job/7/collect":"The seafront at Wick beyond the last house.",
        "job/8":"Carrickfergus Castle on the coast road towards Larne.",
        "job/9":"The lighthouse above South Ronaldsay’s ferry road.",
        "job/10":"The winding wheel set into the stone at Wheal South.",
        "job/11":"Looking over the grid from above Car Park 4.",
        "job/12":"The island freight plane climbing into clear air.",
        "job/13":"A yellow listening buoy off the island shore.",
        "job/14":"The courtyard audience waits in deckchairs before the screening.",
        "job/15":"Blue cloth seats on the Steel End bus.",
        "job/16":"The red Midge visible above the recovery bed.",
        "job/17":"The carpet and the old slot machines just inside the Penny Bank.",
        "job/18":"The red cab’s rear window after it returned to the hall.",
        "job/19/pitch":"A row of used cars beside H5, seen from above the forecourt.",
        "job/19/marina":"A blue Cairn Six under the rooftop lamps.",
        "job/19/sell":"Empty bays under the fluorescent lights at Meridian.",
        "job/19/keep":"The kingfisher-blue estate on a workshop floor.",
        "job/19/wrong":"A red Midge picked out by the light on wet tarmac.",
        "street/hotwired":"A yellow coupé stopped with its driver’s door open.",
        "street/bus":"A Wren single-decker on the workshop floor.",
        "street/helicopter":"The police helicopter under a high moon.",
        "street/v8":"A blue Cairn high above the V8 apron and low-loader.",
        "street/barrier":"The striped H6 barrier beside the lane into Car Park 4.",
        "street/valet":"A Cairn estate photographed from the rear quarter in a service bay.",
        "street/blackout":"The last second of light on H6. The driver did not leave a name.",
        "street/cuffs":"A marked patrol car in the wet streets of Truro.",
        "street/concert":"The dancers’ side of the floor during the hall concert.",
        "street/darts":"A dart in the board at the Old Ferry.",
        "street/bicycle":"A Plover hire bike parked in Milton Keynes.",
        "street/run":"The last straight road before Dunnet Head.",
    ]
    static func choose(_ story:Scoop,_ fallback:String)->String {
        if index[story.key] != nil {return story.key}
        let local="district/"+story.area
        return index[local] != nil ? local:"district/"+fallback
    }
}

extension Canvas {
    private static let stock=0xece6d4,pressBlack=0x192021,scarlet=0xbd251c
    private var paperWhite:Int {Self.stock}
    private var paperInk:Int {Self.pressBlack}

    // Wrap on real glyph widths, preserving every paragraph, then fit the
    // *whole* column. A narrow headline never forces body copy off the fold.
    func typeset(_ s:String,_ width:Float,_ size:Float,_ face:Face)->[String] {
        var rows=[String]()
        for p in s.split(separator:"\n") {
            var words="",span:Float=0
            for w in p.split(separator:" ") {
                let part=String(w)
                let add=font.width(part,size,face)
                let next=words.isEmpty ? add:span+font.glyph(" ",face).advance*size+add
                if !words.isEmpty && next>width {rows.append(words);words=part;span=add}
                else {words+=(words.isEmpty ? "":" ")+part;span=next}
            }
            if !words.isEmpty {rows.append(words)}
        }
        return rows
    }
    @discardableResult func article(_ copy:String,_ x:Float,_ y:Float,_ w:Float,_ h:Float,
                                     _ size:Float,_ face:Face = .news,_ colour:Int=0x1e2323,
                                     _ leading:Float=1.54)->Float {
        var scale=size,rows=typeset(copy,w,scale,face)
        while scale>9 && scale*(1.21+Float(max(0,rows.count-1))*leading)>h {
            scale-=0.5
            rows=typeset(copy,w,scale,face)
        }
        for (i,line) in rows.enumerated() {
            let pen=y+scale*leading*Float(i)
            text(line,x,pen,scale,colour,face,.left,1,0,0,w)
        }
        return scale
    }

    private func cone(_ x:Float,_ y:Float,_ scale:Float) {
        func l(_ a:Float,_ b:Float)->V2 {V2(x+a*scale,y+b*scale)}
        for i in 0..<6 {
            let a=Float(i)
            line(l(-20+a*7,0),l(-26+a*10,-23-5*sin(a*4.17)),5.9*scale,0xffc349)
        }
        tri(l(-28,-10),l(26,-5),l(1,31),0xfff8dc)
        tri(l(5,4),l(25,-5),l(1,31),0xcbb89d)
        for i in 0..<3 {
            let a=Float(i)*4.8
            line(l(-17+a*0.81,-4+a),l(4-a*0.22,-1+a),scale*2.2,0x272729)
        }
    }

    private func frontStrip(_ sheet:PaperReader) {
        let ink=sheet.issue.edition.ink,red=Self.scarlet
        let issue=sheet.issue
        box(136,50,1328,3,paperInk)
        box(136,59,631,105,red)
        cone(192,111,1.28)
        text("THE WRAPPER",236,77,68,0xfff8e5,.headline,.left,1,-1.48,0,498)
        box(778,59,4,105,paperInk)
        text(issue.edition.name+"   EDITION",807,69,25,ink,.black,.left,1,-0.3,0,409)
        text(issue.edition.line,808,111,16,paperInk,.news,.left,1,0.12,0,413)
        text("FREE. READ IT BEFORE THE VINEGAR DOES.",808,142,12.2,red,.black,.left,1,0.62,0,416)
        box(1247,67,2,89,0x746e63,0.6)
        text(String(format:"No. %05d",issue.number),1441,73,16,paperInk,.mono,.right)
        text(String(format:"%02d / 08",sheet.page+1),1441,106,25,red,.black,.right)
        text(sheet.page==5 ? "CROSSWORD":"TAKE ONE",1441,145,11,paperInk,.bold,.right,1,1.7)
        box(136,171,1328,4,paperInk)
    }

    private func storyPage(_ g:Game,_ sheet:PaperReader,_ scoop:Scoop,_ marked:Bool) {
        let ink=sheet.issue.edition.ink
        let category=sheet.page==6 ? "FROM THE SCRAPBOOK":scoop.kicker.uppercased()
        text(category,155,193,15.7,ink,.black,.left,1,1.42,0,999)
        if marked {
            box(1229,181,220,40,Self.scarlet)
            text("PINNED",1339,193,15.5,paperWhite,.black,.center,1,2.6)
        } else {text("THE WRAPPER     •     "+PaperReader.sections[sheet.page].uppercased(),1441,195,12.7,paperInk,.bold,.right,0.81,1)}
        text(scoop.head,151,229,66,paperInk,.headline,.left,1,-0.9,0,1280)
        text(scoop.deck,155,312,20,ink,.bold,.left,1,0,0,1285)
        box(136,350,1328,1.65,paperInk)
        // Single exposed picture rectangle. The same texture also survives
        // a partial page turn, clipped to the fold in screen space below.
        let p=WirePhoto.choose(scoop,sheet.issue.area)
        let name="press-"+p.replacingOccurrences(of:"/",with:"-")
        box(154,365,616,306,paperInk)
        if !unavailable.contains(name) {
            photo(name,156,367,612,302)
        } else {
            box(156,367,612,302,ink)
            cone(461,522,3.2)
        }
        box(154,680,6,32,Self.scarlet)
        article(WirePhoto.index[p] ?? "The Wrapper picture desk",171,681,595,35,13.4,.bold,paperInk,1.28)
        box(786,362,1.35,350,paperInk,0.48)
        article(scoop.body,805,368,639,341,19.5)
        if sheet.page==4,let site=g.pressDestination(scoop.key) {
            box(803,709,643,30,ink)
            text("PLOT A ROUTE    /    "+site.title.uppercased(),1124,717,13,paperWhite,.black,.center,1,0.4,0,604)
        }
    }

    private func smallAds(_ sheet:PaperReader,_ file:PaperFile) {
        text("SMALL ADS",154,192,40,paperInk,.headline)
        text("LOST    /    FOUND    /    LENT TO A FRIEND",1443,209,17,Self.scarlet,.black,.right,1,0.92)
        box(145,249,1310,2,paperInk)
        for (i,key) in sheet.issue.classifieds.enumerated() {
            guard let ad=Wrapper.articles[key] else {continue}
            let x:Float=i%2==0 ? 150:810,y=Float(261+238*(i/2))
            let hot=i==sheet.choice
            if hot {box(x-6,y-4,653,224,0xd9c898,0.44);box(x-6,y-4,6,224,Self.scarlet)}
            let blue=sheet.issue.edition.ink
            text(ad.kicker.uppercased(),x+14,y+9,12.5,hot ? Self.scarlet:blue,.black,.left,1,1.28,0,524)
            if file.clippings.contains(key) {text("PINNED",x+627,y+9,12,Self.scarlet,.bold,.right)}
            text(ad.head,x+11,y+35,29,paperInk,.headline,.left,1,0,0,611)
            text(ad.deck,x+14,y+77,15,blue,.bold,.left,1,0,0,614)
            article(ad.body,x+14,y+108,614,105,16.4)
            if i<2 {box(x,y+227,640,1.5,paperInk,0.4)}
        }
        box(798,258,1.8,466,paperInk,0.5)
    }

    private func cuttings(_ sheet:PaperReader,_ file:PaperFile) {
        let n=file.clippings.count
        text("CUTTINGS",154,196,51,paperInk,.headline)
        text(String(n)+" KEPT",1440,220,21,Self.scarlet,.black,.right,1,1.2)
        box(149,267,1300,2,paperInk)
        if n==0 {
            cone(812,416,2.65)
            text("Nothing on the board yet",800,551,31,paperInk,.headline,.center)
            text("Pin a story or a small ad and it stays here when the next edition lands.",800,620,19,paperInk,.news,.center)
            return
        }
        let start=sheet.rowStart(file)
        for i in start..<min(n,start+8) {
            let key=file.clippings[i]
            guard let item=Wrapper.articles[key] else {continue}
            let y=Float(282+(i-start)*55)
            let picked=i==sheet.choice
            if picked {box(149,y,1302,53,paperInk)}
            let tone=picked ? paperWhite:paperInk
            text(String(format:"%02d",i+1),167,y+18,16,picked ? 0xffce79:Self.scarlet,.mono)
            text(item.head,235,y+13,24,tone,.headline,.left,1,0,0,878)
            text(item.kicker.uppercased(),1425,y+19,14,tone,.black,.right,1,0.42,0,285)
            if !picked {box(149,y+54,1302,1,paperInk,0.25)}
        }
    }

    private func editions(_ sheet:PaperReader,_ file:PaperFile) {
        text("DELIVERY ROUND",154,192,47,paperInk,.headline)
        text("PICKED UP   "+String(file.copies.count)+" / "+String(Wrapper.editions.count),1443,215,19,Self.scarlet,.black,.right,1,0.4)
        box(149,257,1302,2,paperInk)
        let order=file.copies.map(\.area)+Wrapper.editions.map(\.id).filter{area in !file.copies.contains(where:{$0.area==area})}
        for (i,area) in order.enumerated() {
            let edition=Wrapper.byArea[area]!
            let x=Float(151+(i/4)*439),y=Float(273+(i%4)*114)
            let picked=i==sheet.choice
            let copy=file.copies.first(where:{$0.area==area})
            if picked {box(x,y,420,104,edition.ink)}
            else {box(x,y,420,104,edition.ink,copy != nil ? 0.14:0.035)}
            let c=picked ? paperWhite:edition.ink
            text(edition.name,x+14,y+12,20,c,.black,.left,copy==nil ? 0.49:1,0,0,279)
            text(copy.map{String(format:"%05d",$0.number)} ?? "—",x+403,y+14,16,c,.mono,.right,0.8)
            let head=copy.flatMap{Wrapper.articles[$0.lead]?.head}
            let title=head ?? "Collect this edition from a local news stand"
            article(title,x+15,y+48,378,49,head==nil ? 14:18,head==nil ? .news:.headline,picked ? paperWhite:paperInk,1.22)
        }
    }

    private func shortCut(_ sheet:PaperReader,_ file:PaperFile) {
        let grid=file.crossword(sheet.selectedPuzzle),puzzle=grid.puzzle
        let red=Self.scarlet,blue=sheet.issue.edition.ink
        let clue=grid.activeClue
        text("THE SHORT CUT",151,192,36,paperInk,.headline)
        text(String(format:"%02d / 06",puzzle.id),506,204,16,blue,.mono)
        text(puzzle.title.uppercased(),633,203,23,blue,.black,.left,1,0.6,0,516)
        let score=grid.solved ? "SOLVED":"\(grid.filledCount) / \(puzzle.playableCount)   •   \(grid.hintCount) HINT"+(grid.hintCount==1 ? "":"S")
        text(score,1442,205,18,grid.solved ? 0x145b41:red,.black,.right,1,0.33)
        box(149,243,1297,2,paperInk)
        let pad:Float=59,x:Float=161,y:Float=260
        box(x-3,y-3,pad*7+6,pad*7+6,paperInk)
        for i in 0..<puzzle.cellCount where puzzle.isOpen(i) {
            let ox=x+Float(i%7)*pad,oy=y+Float(i/7)*pad
            let status=grid.feedback(at:i),caught=sheet.focus && grid.selectedCell==i
            let near=sheet.focus && clue.cells.contains(i)
            let tint:Int=status == .incorrect ? 0xe5a48d:status == .correct || grid.solved ? 0xb8ceb1:
                status == .revealed ? 0xbed1dc:near ? 0xe5d39e:0xf5f0e0
            box(ox+1,oy+1,pad-2,pad-2,caught ? 0xffc64b:tint)
            if caught {
                box(ox+2,oy+pad-6,pad-4,4,red)
                if grid.letter(at:i)==nil {box(ox+pad/2,oy+16,2.5,28,paperInk,0.72+0.22*sin(sheet.age*7.8))}
            }
            if let n=puzzle.number(at:i) {text(String(n),ox+3.5,oy+4,10.1,paperInk,.bold)}
            if let c=grid.letter(at:i) {
                let colour=status == .incorrect ? red:status == .revealed ? 0x22678a:0x283e59
                text(String(c),ox+31,oy+16,28,colour,.bold,.center,1,0,0.045)
            }
        }
        for (n,d) in ShortCut.Direction.allCases.enumerated() {
            let x=Float(605+428*n)
            let list=puzzle.clues(in:d)
            text(d == .across ? "ACROSS":"DOWN",x,260,15,red,.black,.left,1,1.21)
            let step=387/Float(max(7,list.count))
            for (j,item) in list.enumerated() {
                let y=291+Float(j)*step,on=item.id==clue.id
                if on {box(x-6,y-5,418,step-2,0xf2c763,0.76)}
                text(String(item.number),x+16,y+3,14,on ? red:blue,.bold,.right)
                let body=item.text+" ("+String(item.length)+")"
                article(body,x+28,y+2,377,step-8,15.2,.news,paperInk,1.32)
            }
        }
        if sheet.focus {
            for (i,c) in ShortCut.alphabet.enumerated() {
                let ox=Float(160+i*49)
                let chosen=i==grid.ribbonIndex
                if chosen {box(ox,687,43,40,red)}
                text(String(c),ox+22,697,19,chosen ? paperWhite:paperInk,.black,.center)
            }
        } else {
            text("Pencil in the blanks. Close any time. We’ll keep your place.",607,691,16,paperInk,.news)
        }
    }

    func broadsheet(_ g:Game,_ ui:Panels,_ sheet:PaperReader) {
        guard let file=g.state.papers else {return}
        let shown=sheet.progress
        guard shown>0.003 else {return}
        let red=Self.scarlet
        box(0,0,1600,900,0x0b1119,0.71*shown)
        let top=v.count
        for i in 1...5 {
            let a=Float(i)
            box(116-a,44+a,1370+a*3,734+4*a,0x04060a,0.16)
        }
        box(118,40,1369,740,0xafa896)
        box(110,42,1372,738,0xcfc7b3)
        box(115,34,1367,741,paperWhite)
        fade(115,34,1367,741,0x856e50,0,0.043,false)
        var rng=RNG(sheet.issue.number)
        for _ in 0..<156 {
            let x=rng.range(120,1476),y=rng.range(45,762)
            box(x,y,rng.range(0.7,2),0.85,0x98692f,0.19)
        }
        frontStrip(sheet)
        let page=sheet.page,buttons=ui.padActive
        let updown=buttons ? "D-PAD":"↑ ↓"
        let enter=ui.hint("ENTER","A")
        let clip=ui.hint("SPACE","X")
        let exit=ui.hint("ESC","B")
        var controls=""
        if let story=sheet.story(file),(page<=2 || page==4 || (page==6 && sheet.readingCutting)) {
            let marked=file.clippings.contains(story.key)
            storyPage(g,sheet,story,marked)
            controls=clip+(marked ? "  Unpin":"  Pin this story")
            if page==4 && g.pressDestination(story.key) != nil {controls+="      "+enter+"  Plot route"}
        } else if page==3 {
            smallAds(sheet,file)
            controls=updown+"  Choose      "+clip+"  Pin or unpin"
        } else if page==5 {
            shortCut(sheet,file)
            controls=updown+"  Pick crossword      "+enter+"  Start writing"
        } else if page==6 {
            cuttings(sheet,file)
            if !file.clippings.isEmpty {controls=updown+"  Browse      "+enter+"  Read      "+clip+"  Unpin"}
        } else if page==7 {
            editions(sheet,file)
            controls=updown+"  Browse      "+enter+"  Open edition"
        }
        // Paper fibres and the centre crease, including the printed ink.
        fade(775,34,20,741,0x5a452a,0.00,0.106,false)
        fade(796,34,21,741,0xfffdf7,0.204,0.00,false)
        box(136,745,1328,2.3,paperInk)
        let kept=String(file.clippings.count)+" PINNED"
        text("THE WRAPPER   •   EST. 1987    /    PENRYN PRINT WORKS",152,754,10.9,paperInk,.bold,.left,0.9,1.1)
        text(kept,1445,754,10.9,paperInk,.bold,.right,0.9,1.1)
        if sheet.turn>0 {
            let f=sheet.turn/0.32
            let u=sheet.direction<0 ? 1-f:f
            let fold=148+u*1295
            let width:Float=sin(f*pi)*109
            fade(fold-width,34,width,741,0x22190c,0,0.22,false)
            fade(fold,34,width,741,0xfff7df,0.84,0,false)
            if f>0.04 {
                for i in top..<v.count {
                    let a=v[i].pos
                    let field=sin(pi*f)*max(0,1-abs(a.x-fold)/319)
                    v[i].pos.y+=(a.y-431)*field*0.042
                }
            }
        }
        if shown<1 {
            let fold=1-shown
            for i in top..<v.count {
                let p=v[i].pos
                v[i].pos.x=800+(p.x-800)*(1-0.22*fold)+(p.y-410)*0.128*fold
                v[i].pos.y=p.y+fold*(870+(p.x-800)*0.098)
            }
        }
        if shown<0.85 {return}
        let base=v.count
        if sheet.doingGrid {
            let key=buttons ? "D-pad   Move     "+ui.padName("LB")+" / "+ui.padName("RB")+"   Letter     "+enter+"   Write     "+clip+"   Erase     "+ui.padName("Y")+"   Hint     R3   Direction     L3   Check":"A–Z   Write     Arrows   Move     Space   Direction     Tab   Next     Delete   Erase     ?   Hint     Enter   Check"
            text(key,800,807,16.5,paperWhite,.bold,.center,1,0.06,0,1455)
            text(exit+"   Back to paper",800,852,17,lemon,.bold,.center)
        } else {
            for (i,name) in PaperReader.sections.enumerated() {
                let x=Float(126+169*i),now=i==page
                if now {box(x,794,164,45,red)}
                text(name.uppercased(),x+82,808,15,now ? 0xfffae8:0xf5ecd7,.black,.center,now ? 1:0.85,0.16,0,149)
            }
            let arrow=buttons ? ui.padName("LB")+" / "+ui.padName("RB"):"← →"
            text(arrow+"  Turn      "+controls+"      "+exit+(sheet.readingCutting ? "  Cuttings":"  Fold away"),800,858,16.5,paperWhite,.bold,.center,1,0.25,0,1364)
        }
        if sheet.toast>0 {
            let width=min(810,font.width(sheet.note,17,.black)+95)
            panel(800-width*0.5,735,width,51,4,paperInk)
            text(sheet.note,800,752,17,0xffd576,.black,.center,1,0.18,0,768)
        }
        if shown<1 {for i in base..<v.count {v[i].color.w*=ease(0.85,1,shown)}}
    }
}

extension PaperReader {
    func rowStart(_ file:PaperFile)->Int {min(max(0,file.clippings.count-8),max(0,choice-3))}
}
