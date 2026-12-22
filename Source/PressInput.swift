import Foundation
import simd

extension Session {
    func newsPoint(_ p:V2) {
        guard var paper=game.reader,let file=game.state.papers,!paper.folding else {return}
        let x=p.x,y=p.y
        if (794...841).contains(y) && x>=126 && x<1478 {
            if paper.doingGrid {game.reader?.focus=false}
            press(String(1+Int((x-126)/169)))
            return
        }
        if y>=848 {press("escape");return}
        if x<114 || x>1485 {press(x<114 ? "prev":"next");return}
        switch paper.page {
        case 3:
            if y>=256 && y<=730 {
                let i=(x<800 ? 0:1)+(y>490 ? 2:0)
                guard paper.issue.classifieds.indices.contains(i) else {return}
                game.reader?.choice=i
                press("clip")
            }
        case 4:if y>=694 {press("return")} else {press("clip")}
        case 5:
            var grid=file.crossword(paper.selectedPuzzle)
            if x>=161 && x<574 && y>=260 && y<673 {
                let i=Int((y-260)/59)*7+Int((x-161)/59)
                if paper.focus && i==grid.selectedCell {grid.switchDirection()}
                else {grid.select(cell:i)}
                paper.focus=true
            } else if paper.focus && x>=160 && x<1434 && y>=687 && y<=730 {
                let letter=ShortCut.alphabet[Int((x-160)/49)]
                press(String(letter).lowercased());return
            } else if x>=600 && y>=285 && y<675 {
                let entries=grid.puzzle.clues(in:x<1026 ? .across:.down)
                let index=Int((y-285)/(387/Float(max(7,entries.count))))
                if entries.indices.contains(index) {grid.select(clue:entries[index].id);paper.focus=true}
            }
            game.state.papers?.pencil(grid)
            game.reader=paper
        case 6:
            if file.clippings.isEmpty {return}
            if !paper.readingCutting,y>=282 && y<722 {
                let i=Int((y-282)/55)+paper.rowStart(file)
                guard file.clippings.indices.contains(i) else {return}
                game.reader?.choice=i
            }
            press("return")
        case 7:
            guard x>=151 && x<1468 && y>=273 && y<729 else {return}
            let i=Int((x-151)/439)*4+Int((y-273)/114)
            guard file.copies.indices.contains(i) else {return}
            game.reader?.choice=i
            press("return")
        default:press("clip")
        }
    }
}
