import Foundation
import simd

// Three hands: Loveday's capitals, Jo's joined-up-when-it-suits-them, and the plain letters off
// a rubber stamp. All of them are pen paths drawn for this, so there's no font anywhere.
//
// A letter's a hundred high and sits on y 100. Each list is one stroke, x then y. A point given
// twice running is a corner, and everything else gets rounded off.

extension DoublePrint {
    struct Letter {
        let advance:Float
        let strokes:[[Int]]
        init(_ advance:Float,_ strokes:[Int]...) {
            self.advance=advance
            self.strokes=strokes
        }
    }

    // Thirty-three years of putting names on the backs of children. Quick, upright and round,
    // and she's never once done an E the way you're taught to.
    static let loveday:[Character:Letter]=[
        "W":Letter(112,[0,3, 10,50, 22,98, 22,98, 38,60, 51,28, 51,28, 64,62, 79,97, 79,97, 92,50, 105,-3]),
        "I":Letter(38,[0,3, 14,1, 27,0],[14,3, 13,50, 14,98],[-1,100, 13,99, 28,97]),
        "C":Letter(78,[67,17, 52,3, 29,5, 9,30, 4,62, 20,93, 47,99, 71,83]),
        "K":Letter(82,[9,0, 7,50, 5,101],[66,1, 38,36, 11,57],[24,48, 46,74, 78,103]),
        "£":Letter(80,[63,20, 50,3, 30,6, 21,28, 25,54, 22,80, 6,97, 6,97, 20,91, 40,97, 58,100, 72,88],
                   [5,55, 26,53, 47,51]),
        "6":Letter(68,[52,3, 28,22, 10,56, 10,86, 31,101, 53,87, 50,62, 30,53, 11,70]),
        "4":Letter(72,[30,0, 17,34, 3,65, 3,65, 34,65, 66,61],[47,36, 45,70, 43,105]),
        "0":Letter(68,[36,1, 12,18, 4,56, 17,94, 42,96, 61,62, 55,18, 36,1, 25,6]),
        "F":Letter(62,[7,2, 6,50, 4,102],[3,4, 32,2, 62,-1],[6,49, 25,47, 46,45]),
        "E":Letter(70,[60,12, 42,1, 18,8, 13,29, 29,45, 43,47, 43,47, 18,54, 3,77, 17,99, 43,99, 66,86]),
        "B":Letter(72,[9,1, 7,50, 5,101],
                   [6,4, 38,1, 56,19, 41,41, 13,48, 13,48, 47,50, 64,75, 43,98, 4,101]),
        "R":Letter(76,[9,1, 7,50, 5,102],[6,4, 38,1, 58,19, 45,42, 14,50, 14,50, 42,73, 71,104]),
        "U":Letter(80,[4,0, 5,50, 16,90, 36,100, 56,88, 64,48, 66,-1]),
        "A":Letter(76,[35,0, 20,50, 1,103],[35,0, 51,48, 70,102],[13,67, 35,64, 60,62]),
        "Y":Letter(70,[1,1, 15,30, 34,49],[66,-1, 47,38, 29,74, 17,105]),
        "H":Letter(80,[8,1, 7,50, 5,101],[67,0, 66,50, 66,103],[7,52, 35,50, 66,47]),
        "L":Letter(66,[10,0, 7,50, 5,97, 5,97, 31,99, 61,95]),
        "D":Letter(80,[10,1, 8,50, 5,101],[4,4, 40,3, 68,32, 66,70, 39,97, 2,102]),
        "T":Letter(74,[0,6, 35,3, 72,-1],[37,3, 35,50, 33,103])
    ]

    // Jo, on their knee in a lay-by. Enough letters for wick/dry and wick/wet.
    static let jo:[Character:Letter]=[
        "I":Letter(30,[14,2, 10,50, 8,99]),
        "S":Letter(62,[54,14, 38,1, 18,10, 16,30, 38,48, 52,68, 42,93, 20,100, 2,86]),
        "t":Letter(40,[18,22, 15,62, 18,94, 30,99, 38,92],[0,49, 18,47, 36,45]),
        "’":Letter(18,[8,0, 10,10, 3,22]),
        "s":Letter(44,[38,56, 24,48, 10,56, 14,70, 30,78, 32,93, 16,101, 1,92]),
        "n":Letter(56,[6,50, 6,76, 4,100, 4,100, 12,66, 28,50, 42,60, 42,84, 46,100]),
        "o":Letter(52,[30,50, 10,58, 4,80, 16,100, 36,94, 44,72, 30,50, 24,52]),
        "e":Letter(50,[6,76, 26,74, 40,64, 30,50, 12,56, 4,78, 16,100, 42,90]),
        "v":Letter(50,[2,51, 12,78, 20,100, 20,100, 32,74, 44,48]),
        "r":Letter(42,[6,50, 6,76, 4,100, 4,100, 12,66, 26,51, 38,54]),
        "a":Letter(56,[42,56, 24,48, 6,66, 6,92, 22,100, 38,82, 42,54, 42,54, 40,84, 48,100]),
        "i":Letter(24,[8,50, 7,76, 9,100],[11,26, 12,32]),
        "g":Letter(54,[42,56, 24,48, 6,66, 8,90, 24,96, 38,78, 42,53, 42,53, 40,100, 30,136, 10,138, 0,126]),
        "h":Letter(56,[8,0, 6,50, 4,100, 4,100, 14,66, 30,52, 42,62, 42,86, 46,101]),
        ".":Letter(20,[6,96, 8,101])
    ]

    // The stamp. Straight lines only, so these don't get rounded.
    static let block:[Character:Letter]=[
        "N":Letter(80,[6,100, 6,0],[6,0, 64,100],[64,100, 64,0]),
        "A":Letter(78,[2,100, 37,0],[37,0, 72,100],[15,66, 59,66]),
        "M":Letter(98,[6,100, 6,0],[6,0, 44,62],[44,62, 82,0],[82,0, 82,100]),
        "E":Letter(70,[6,0, 6,100],[6,0, 58,0],[6,48, 50,48],[6,100, 58,100]),
        "C":Letter(76,[66,16, 48,0, 24,0, 5,22, 5,78, 24,100, 48,100, 66,84]),
        "L":Letter(64,[6,0, 6,100],[6,100, 54,100]),
        "S":Letter(74,[60,14, 46,1, 24,1, 8,14, 8,34, 24,47, 46,53, 61,68, 61,86, 46,99, 22,99, 6,86]),
        "T":Letter(76,[0,0, 68,0],[34,0, 34,100]),
        "O":Letter(80,[24,0, 48,0, 66,22, 66,78, 48,100, 24,100, 5,78, 5,22, 24,0]),
        "P":Letter(70,[6,0, 6,100],[6,0, 44,0, 58,13, 58,39, 44,52, 6,52]),
        "Y":Letter(74,[2,0, 34,50],[66,0, 34,50],[34,50, 34,100]),
        "K":Letter(76,[6,0, 6,100],[60,0, 6,58],[27,40, 64,100]),
        "D":Letter(80,[6,0, 6,100],[6,0, 38,0, 62,24, 62,76, 38,100, 6,100]),
        "R":Letter(74,[6,0, 6,100],[6,0, 44,0, 58,13, 58,37, 44,50, 6,50],[32,50, 62,100]),
        "H":Letter(80,[6,0, 6,100],[64,0, 64,100],[6,50, 64,50])
    ]

    // MARK: - What goes where

    struct Line {
        let text:String
        let at:V2         // the left end of the line it sits on
        let cap:Float     // how tall
        let climb:Float   // degrees. Minus goes uphill, and hers always does
        let half:Float    // half the width of the pencil
        init(_ text:String,_ x:Float,_ y:Float,_ cap:Float,_ climb:Float,_ half:Float) {
            self.text=text
            at=V2(x,y)
            self.cap=cap
            self.climb=climb
            self.half=half
        }
    }
    // On the form it reads NAME, WICK, TO PAY, £640. Jo's reads NAME, FEBRUARY, TO PAY, HELD THE LADDER.
    static func lines(_ card:Card)->[Line] {
        switch card {
        case .theirs:
            return [Line("WICK",236,286,132,-1.3,5.7),Line("£640",232,627,122,-0.7,5.5)]
        case .yours:
            return [Line("FEBRUARY",224,287,122,-1.5,5.5)]
        case .ladder:
            return [Line("FEBRUARY",224,287,122,-1.5,5.5),Line("HELD THE LADDER",214,628,74,-0.9,4.5)]
        }
    }

    static func measure(_ text:String,_ hand:[Character:Letter],_ cap:Float)->Float {
        var w:Float=0
        for ch in text {w+=hand[ch]?.advance ?? 44}
        return w*cap/100
    }

    // MARK: - Setting it out

    // Every stroke of a line of writing, in card units. No two letters come out quite the same,
    // and it closes up a bit towards the end, the way it does when you've started too big.
    static func lay(_ text:String,_ hand:[Character:Letter],_ at:V2,_ cap:Float,_ climb:Float,
                    _ slope:Float,_ seed:UInt32)->[[V2]] {
        var dice=Dice(seed)
        let a:Float=climb*Float.pi/180
        let c:Float=cos(a)
        let s:Float=sin(a)
        let k:Float=cap/100
        let last:Float=Float(max(text.count-1,1))
        var pen:Float=0
        var place:Float=0
        var out:[[V2]]=[]
        for ch in text {
            let snug:Float=1.03-0.06*place/last
            place+=1
            guard let letter=hand[ch] else {
                pen+=44*k*snug
                continue
            }
            let big:Float=k*snug*dice.from(0.975,1.03)
            let tip:Float=dice.from(-0.022,0.022)
            let hop:Float=dice.from(-1.8,1.8)*k
            for stroke in letter.strokes {
                var path:[V2]=[]
                for j in stride(from:0,to:stroke.count-1,by:2) {
                    let gx:Float=Float(stroke[j])*big
                    let gy:Float=Float(stroke[j+1]-100)*big
                    let x:Float=pen+gx-gy*(slope+tip)
                    let y:Float=gy+gx*tip+hop
                    let px:Float=at.x+x*c-y*s
                    let py:Float=at.y+x*s+y*c
                    path.append(V2(px,py))
                }
                out.append(path)
            }
            pen+=(letter.advance+dice.from(-2,2.5))*k*snug
        }
        return out
    }

    private static func curve(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ t:Float)->V2 {
        let t2:Float=t*t
        let t3:Float=t2*t
        let keepB:Float=2*t3-3*t2+1
        let keepC:Float=3*t2-2*t3
        let pushB:Float=(t3-2*t2+t)*0.5
        let pushC:Float=(t3-t2)*0.5
        var p:V2=b*keepB
        p+=c*keepC
        p+=(c-a)*pushB
        p+=(d-b)*pushC
        return p
    }
    // One smooth run, cut into equal steps. Both ends stay exactly where they were.
    private static func even(_ run:[V2],_ step:Float)->[V2] {
        let n=run.count
        if n<2 {return run}
        var fine:[V2]=[run[0]]
        for i in 0..<(n-1) {
            let a:V2=run[max(i-1,0)]
            let b:V2=run[i]
            let c:V2=run[i+1]
            let d:V2=run[min(i+2,n-1)]
            for j in 1...8 {fine.append(curve(a,b,c,d,Float(j)/8))}
        }
        var miles:[Float]=[0]
        for i in 1..<fine.count {
            let g:V2=fine[i]-fine[i-1]
            let far:Float=(g.x*g.x+g.y*g.y).squareRoot()
            miles.append(miles[i-1]+far)
        }
        let total:Float=miles[miles.count-1]
        let count=max(1,Int((total/step).rounded()))
        var out:[V2]=[run[0]]
        var i=1
        if count>1 {
            for m in 1..<count {
                let want:Float=total*Float(m)/Float(count)
                while i<fine.count-1 && miles[i]<want {i+=1}
                let gap:Float=max(miles[i]-miles[i-1],0.0001)
                let u:Float=(want-miles[i-1])/gap
                out.append(fine[i-1]+(fine[i]-fine[i-1])*u)
            }
        }
        out.append(run[n-1])
        return out
    }
    // A whole stroke, corners and all.
    static func walk(_ stroke:[V2],_ step:Float)->[V2] {
        var out:[V2]=[]
        var run:[V2]=[]
        for p in stroke {
            if let last=run.last, last==p {
                let done=even(run,step)
                out.append(contentsOf:out.isEmpty ? done:Array(done.dropFirst()))
                run=[p]
            } else {
                run.append(p)
            }
        }
        if run.count>1 {
            let done=even(run,step)
            out.append(contentsOf:out.isEmpty ? done:Array(done.dropFirst()))
        }
        return out
    }

    // MARK: - Pencil

    // What's on the end of it, what the light does down one side of the groove, and the colour
    // of whatever it's written on.
    struct Lead {
        let mark:V4
        let lip:V4
        let gap:V4
    }
    static let graphite=Lead(mark:tint(0x33343a,1),lip:tint(0xfaf2df,1),gap:tint(0xdacdb1,1))
    static let chalk=Lead(mark:tint(0xf1ede1,1),lip:tint(0x151c21,1),gap:tint(0x34414a,1))

    // The line is what you see when the card's moving. The grain goes over it once it's still.
    struct Writing {
        var line=Plate()
        var grain=Plate()
    }

    static func pencil(_ out:inout Writing,_ strokes:[[V2]],_ half:Float,_ dark:Float,_ lead:Lead,_ seed:UInt32) {
        var dice=Dice(seed)
        let count:Float=Float(max(strokes.count,1))
        var done:Float=0
        for stroke in strokes {
            // She licks it, so it starts black and wears off along the word.
            let wet:Float=1.10-0.24*done/count
            done+=1
            rub(&out.line,stroke,half,dark*wet,lead)
            press(&out.grain,stroke,half,dark*wet,lead)
            miss(&out.grain,stroke,half,lead,&dice)
        }
    }
    // The body of the line, darker where the card's proud.
    private static func rub(_ plate:inout Plate,_ stroke:[V2],_ half:Float,_ dark:Float,_ lead:Lead) {
        let path=walk(stroke,half*2.8)
        let n=path.count
        if n<2 {return}
        var wide:[Float]=[]
        var tints:[V4]=[]
        for i in 0..<n {
            wide.append(half*weight(path[i],i,n))
            let rough:Float=tooth(path[i],8)
            let a:Float=dark*(0.54+0.30*rough)
            tints.append(thin(lead.mark,min(a,0.95)))
        }
        plate.ribbon(path,wide,tints)
    }
    // How hard she's leaning. It lands heavy, wanders, and flicks off at the end.
    private static func weight(_ p:V2,_ i:Int,_ n:Int)->Float {
        let sway:Float=0.84+0.30*tooth(p,43)
        if i==0 {return sway*0.80}
        if i==n-1 {return sway*0.46}
        if i==n-2 && n>3 {return sway*0.82}
        return sway
    }
    // A blacker middle that comes and goes, and the lit side of the dent it leaves.
    private static func press(_ plate:inout Plate,_ stroke:[V2],_ half:Float,_ dark:Float,_ lead:Lead) {
        let path=walk(stroke,half*1.9)
        let n=path.count
        if n>1 {
            var mid:[V2]=[]
            var wide:[Float]=[]
            var tints:[V4]=[]
            for i in 0..<n {
                let d:V2=path[min(i+1,n-1)]-path[max(i-1,0)]
                let side:Float=(tooth(path[i],57)-0.5)*half*0.9
                let p:V2=path[i]+across(d)*side
                let t:Float=tooth(p,6.5)
                mid.append(p)
                wide.append(half*0.44*weight(path[i],i,n))
                tints.append(thin(lead.mark,min(dark*(0.10+0.72*t*t),0.9)))
            }
            plate.ribbon(mid,wide,tints)
        }
        let dent=walk(stroke,half*4)
        let m=dent.count
        if m>1 {
            var edge:[V2]=[]
            var tints:[V4]=[]
            for i in 0..<m {
                let d:V2=dent[min(i+1,m-1)]-dent[max(i-1,0)]
                var out:V2=across(d)
                if out.x+out.y<0 {out=out*(-1)}
                edge.append(dent[i]+out*(half*0.98))
                let facing:Float=max(0,(out.x+out.y)*0.7)
                tints.append(thin(lead.lip,0.34*facing))
            }
            plate.ribbon(edge,[Float](repeating:half*0.20,count:m),tints)
        }
    }
    // Bits of card it skated over, and the crumbs it left.
    private static func miss(_ plate:inout Plate,_ stroke:[V2],_ half:Float,_ lead:Lead,_ dice:inout Dice) {
        let path=walk(stroke,half*2)
        let n=path.count
        if n<2 {return}
        for i in 0..<n {
            let d:V2=path[min(i+1,n-1)]-path[max(i-1,0)]
            let out:V2=across(d)
            let off:Float=dice.from(-0.92,0.92)*half
            let r:Float=half*dice.from(0.20,0.46)
            let p:V2=path[i]+out*off
            let spin:Float=dice.from(0,6.28)
            plate.speck(p,r,spin,thin(lead.gap,dice.from(0.45,0.85)))
            if i%4==1 {
                let away:Float=dice.from(1.2,2.6)*half
                let q:V2=path[i]+out*(off>0 ? away:-away)
                plate.speck(q,half*0.22,spin,thin(lead.mark,0.30))
            }
        }
    }

    // MARK: - Rubber stamp

    // Lines with too much ink in places and not enough in others.
    static func stamped(_ plate:inout Plate,_ text:String,_ at:V2,_ cap:Float,_ climb:Float,_ ink:V4,_ seed:UInt32) {
        for stroke in lay(text,block,at,cap,climb,0,seed) {
            for i in 1..<stroke.count {
                let a:V2=stroke[i-1]
                let b:V2=stroke[i]
                let mid:V2=(a+b)*0.5
                let ta:V4=thin(ink,ink.w*(0.55+0.55*tooth(a,17)))
                let tb:V4=thin(ink,ink.w*(0.55+0.55*tooth(b,17)))
                let g:V2=b-a
                if g.x*g.x+g.y*g.y<360 {
                    plate.line(a,b,cap*0.075,ta,tb)
                    continue
                }
                let tm:V4=thin(ink,ink.w*(0.45+0.65*tooth(mid,11)))
                plate.line(a,mid,cap*0.075,ta,tm)
                plate.line(mid,b,cap*0.075,tm,tb)
            }
        }
    }
}
