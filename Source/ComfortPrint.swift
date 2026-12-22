import Foundation
import simd

// Comfort Addo, Reg Odell and Imogen Last, printed to sit beside Win, the Aye Rights and the
// sixteen on the cast sheet. Outlines are in thousandths of a tile, y down, listed back to
// front. Each plate is cut into triangles once and kept, so drawing it only scales and inks it.
//
// To use them, put this in airPortrait above the bandBadge line:
//     if Canvas.sixIDs.contains(key) {sixPrint(key,x,y,side);return}
// Any other name draws nothing. Vertices: comfort 1197, reg 1173, imogen 1095. All opaque.
// Faces, clothes and colours follow the figures in the game. Comfort tips to the right, Reg
// looks down to the right, and Imogen looks straight at you and doesn't move.

private struct SixStamp {
    let a:V2
    let b:V2
    let c:V2
    let color:Int
}

private struct SixPress {
    // Turned fifteen degrees, the same as Win's coins.
    private static let six:[V2]=[
        V2(0.97,0.26),V2(0.26,0.97),V2(-0.71,0.71),
        V2(-0.97,-0.26),V2(-0.26,-0.97),V2(0.71,-0.71)
    ]
    var sheet:[SixStamp]=[]
    private var pivot=V2(0,0)
    private var axis=V2(1,0)
    private var slide:Float=0
    private var breadth:Float=1

    init(){sheet.reserveCapacity(400)}

    // Heads are drawn upright, then leaned about the chin. Plus is clockwise. The last number
    // is how much broader to make the whole head.
    mutating func lean(_ x:Float,_ y:Float,_ degrees:Float,_ shift:Float,_ broad:Float) {
        let a:Float=degrees*Float.pi/180
        pivot=V2(x,y)
        axis=V2(cos(a),sin(a))
        slide=shift
        breadth=broad
    }
    private func at(_ x:Float,_ y:Float)->V2 {
        let dx:Float=(x-pivot.x)*breadth
        let dy:Float=y-pivot.y
        let px:Float=dx*axis.x-dy*axis.y
        let py:Float=dx*axis.y+dy*axis.x
        let p:V2=V2(pivot.x+slide+px,pivot.y+py)
        return p*Float(0.001)
    }
    private mutating func ink(_ a:V2,_ b:V2,_ c:V2,_ color:Int) {
        sheet.append(SixStamp(a:a,b:b,c:c,color:color))
    }

    // Any simple outline will do, hollows included. Ears come off one at a
    // time, so n points always cost n-2 triangles.
    mutating func cut(_ color:Int,_ outline:[Int]) {
        var ring:[V2]=[]
        ring.reserveCapacity(outline.count/2)
        for i in stride(from:0,to:outline.count-1,by:2) {
            ring.append(at(Float(outline[i]),Float(outline[i+1])))
        }
        var area:Float=0
        for i in 0..<ring.count {
            area+=wedge(ring[i],ring[(i+1)%ring.count])
        }
        if area<0 {ring.reverse()}
        while ring.count>2 {
            let n=ring.count
            var ear=0
            for i in 0..<n where isEar(ring,i) {
                ear=i
                break
            }
            ink(ring[(ear+n-1)%n],ring[ear],ring[(ear+1)%n],color)
            ring.remove(at:ear)
        }
    }
    private func wedge(_ a:V2,_ b:V2)->Float {
        return a.x*b.y-a.y*b.x
    }
    private func isEar(_ ring:[V2],_ i:Int)->Bool {
        let n=ring.count
        let a:V2=ring[(i+n-1)%n]
        let b:V2=ring[i]
        let c:V2=ring[(i+1)%n]
        let ab:V2=b-a
        let bc:V2=c-b
        let ca:V2=a-c
        if wedge(ab,bc)<=0 {return false}
        for q in ring {
            if q==a || q==b || q==c {continue}
            let u:Float=wedge(ab,q-a)
            let v:Float=wedge(bc,q-b)
            let w:Float=wedge(ca,q-c)
            if u>=0 && v>=0 && w>=0 {return false}
        }
        return true
    }

    // Centre x, centre y, half width, half height. An n-sided one costs n-2.
    mutating func oval(_ color:Int,_ o:[Int],_ n:Int) {
        let x:Float=Float(o[0]),y:Float=Float(o[1])
        let rx:Float=Float(o[2]),ry:Float=Float(o[3])
        var ring:[V2]=[]
        ring.reserveCapacity(n)
        for i in 0..<n {
            let a:Float=(Float(i)+0.5)*2*Float.pi/Float(n)
            let c:Float=cos(a)
            let s:Float=sin(a)
            ring.append(at(x+rx*c,y+ry*s))
        }
        for i in 1..<(n-1) {ink(ring[0],ring[i],ring[i+1],color)}
    }

    // Small things come as a list of centres: four, two or one triangle each.
    mutating func pips(_ color:Int,_ radius:Float,_ centres:[Int]) {
        let r:Float=radius*0.001
        for i in stride(from:0,to:centres.count-1,by:2) {
            let o:V2=at(Float(centres[i]),Float(centres[i+1]))
            let first:V2=o+SixPress.six[0]*r
            for j in 1..<5 {
                let b:V2=o+SixPress.six[j]*r
                let c:V2=o+SixPress.six[j+1]*r
                ink(first,b,c,color)
            }
        }
    }
    mutating func gems(_ color:Int,_ rx:Int,_ ry:Int,_ centres:[Int]) {
        for i in stride(from:0,to:centres.count-1,by:2) {
            let x=centres[i],y=centres[i+1]
            cut(color,[x,y-ry, x+rx,y, x,y+ry, x-rx,y])
        }
    }
    mutating func specks(_ color:Int,_ r:Int,_ centres:[Int]) {
        for i in stride(from:0,to:centres.count-1,by:2) {
            let x=centres[i],y=centres[i+1]
            cut(color,[x-r,y+r/2, x+r/3,y-r, x+r,y+r])
        }
    }

    // A sunburst: the middle, then where each ray meets the edge, two corners at a time.
    mutating func rays(_ color:Int,_ x:Int,_ y:Int,_ rim:[Int]) {
        for i in stride(from:0,to:rim.count-3,by:4) {
            cut(color,[x,y, rim[i],rim[i+1], rim[i+2],rim[i+3]])
        }
    }
    // Quilting, a little pyramid at a time. Two triangles each.
    mutating func quilt(_ light:Int,_ dark:Int,_ centres:[Int]) {
        for i in stride(from:0,to:centres.count-1,by:2) {
            let x=centres[i],y=centres[i+1]
            cut(light,[x-36,y, x,y-28, x+36,y])
            cut(dark,[x-36,y, x+36,y, x,y+28])
        }
    }
    // An open ring: centre x, centre y, half width, half height, then how many sides and
    // half the thickness of the metal. Two triangles a side.
    mutating func hoop(_ color:Int,_ o:[Int],_ n:Int,_ wide:Float) {
        let x:Float=Float(o[0]),y:Float=Float(o[1])
        let rx:Float=Float(o[2]),ry:Float=Float(o[3])
        var inner:[V2]=[]
        var outer:[V2]=[]
        for i in 0..<n {
            let a:Float=(Float(i)+0.5)*2*Float.pi/Float(n)
            let c:Float=cos(a)
            let s:Float=sin(a)
            inner.append(at(x+(rx-wide)*c,y+(ry-wide)*s))
            outer.append(at(x+(rx+wide)*c,y+(ry+wide)*s))
        }
        for i in 0..<n {
            let j=(i+1)%n
            ink(inner[i],outer[i],outer[j],color)
            ink(inner[i],outer[j],inner[j],color)
        }
    }

    // A brush line: x, y and half the width at every point. Nought comes to a hair.
    mutating func brush(_ color:Int,_ path:[Int]) {
        var line:[V2]=[]
        var half:[Float]=[]
        for i in stride(from:0,to:path.count-2,by:3) {
            line.append(V2(Float(path[i]),Float(path[i+1])))
            half.append(Float(path[i+2]))
        }
        let n=line.count
        guard n>1 else {return}
        var left:[V2]=[]
        var right:[V2]=[]
        for i in 0..<n {
            let d:V2=line[min(i+1,n-1)]-line[max(i-1,0)]
            let long:Float=max((d.x*d.x+d.y*d.y).squareRoot(),0.001)
            let k:Float=half[i]/long
            left.append(at(line[i].x-d.y*k,line[i].y+d.x*k))
            right.append(at(line[i].x+d.y*k,line[i].y-d.x*k))
        }
        for i in 1..<n {
            if half[i-1]>0 {ink(left[i-1],right[i-1],right[i],color)}
            if half[i]>0 {ink(left[i-1],right[i],left[i],color)}
        }
    }
}

// MARK: Comfort Addo

private func engraveComfort()->[SixStamp] {
    let rose=0xdd5273,blush=0xf0818f,string=0x8e2449,cream=0xfff1d2
    let coat=0xdf9b26,sun=0xffc53a,dusk=0xa96f1b
    let king=0x0e90c4,wing=0x22b2e6,pool=0x0a5e88
    let skin=0x7e4530,lit=0xa7623f,mid=0x5a2f23,shade=0x43211a,deep=0x1d0f10
    let silver=0xf3eee6,cool=0xb5afbb,red=0xb3283c
    let shell=0xb5692a,brown=0x9c5622,gold=0xe8b23c
    var p=SixPress()

    // Everything on the forecourt is on offer, and so is the sunrise.
    p.cut(rose,[0,0, 1000,0, 1000,1000, 0,1000])
    p.rays(blush,500,430,[60,0, 230,0, 0,141, 0,296, 0,430, 0,564, 0,719, 0,930,
                          770,0, 940,0, 1000,141, 1000,296, 1000,430, 1000,564, 1000,719, 1000,930])
    p.brush(string,[2,38,4, 180,94,4, 400,118,4])
    p.brush(string,[998,30,4, 850,88,4, 680,118,4])
    p.cut(cream,[20,44, 104,70, 46,150])
    p.cut(king,[124,77, 206,97, 152,180])
    p.cut(sun,[228,99, 308,108, 262,190])
    p.cut(cream,[776,101, 860,84, 826,190])
    p.cut(king,[884,75, 966,43, 938,152])

    // The mustard coat, quilted, and wide enough to fill a doorway.
    p.cut(coat,[0,1000, 0,872, 70,822, 170,784, 300,754, 420,732, 610,730, 730,750, 850,782, 946,822,
                1000,866, 1000,1000])
    p.cut(sun,[0,872, 70,822, 170,784, 300,754, 330,790, 210,838, 90,900, 0,958])
    p.cut(dusk,[730,750, 850,782, 946,822, 1000,866, 1000,1000, 700,1000, 690,860])
    p.quilt(0xffdb78,0xbd7a1a,[92,892, 188,852, 140,940, 238,906, 52,966])
    p.quilt(0xcd8d28,0x7d4f12,[784,850, 868,882, 822,934, 920,946])

    // The scarf is the same blue as the car. She'll tell you that's a coincidence.
    p.cut(0x0a4766,[352,650, 430,610, 590,606, 668,642, 660,760, 370,764])
    p.cut(skin,[408,650, 596,646, 600,740, 584,800, 424,802, 406,742])
    p.cut(0x3a1b17,[408,700, 600,690, 600,740, 584,800, 506,804, 498,760, 440,746])
    p.cut(dusk,[452,900, 560,926, 690,884, 690,914, 566,962, 452,936])
    p.brush(0x1b2233,[508,908,6, 566,958,6])
    p.brush(0x1b2233,[664,882,6, 600,958,6])
    p.cut(0xdc2438,[546,944, 618,940, 626,1000, 544,1000])
    p.cut(cream,[566,958, 596,956, 598,984, 567,986])
    p.specks(deep,8,[582,971])
    p.cut(0x149ed2,[312,872, 452,906, 446,1000, 286,1000])
    p.cut(0x0b6d98,[400,896, 452,906, 446,1000, 392,1000])
    p.cut(king,[346,664, 304,712, 300,776, 372,824, 500,846, 630,830, 706,778, 716,716, 676,656,
                652,716, 596,764, 508,782, 424,768, 376,722])
    p.cut(wing,[346,664, 304,712, 300,776, 372,824, 398,782, 376,722])
    p.cut(pool,[676,656, 716,716, 706,778, 630,830, 606,792, 652,716])
    p.cut(0x0c7cab,[296,770, 284,832, 322,884, 440,916, 566,920, 676,890, 730,830, 722,764,
                    640,818, 506,840, 378,816])
    p.cut(0x1aa5d8,[296,770, 284,832, 322,884, 400,905, 410,824, 378,816])
    p.cut(0x084a6e,[722,764, 730,830, 676,890, 590,914, 620,822, 640,818])
    p.brush(0x6fd8f5,[330,802,0, 440,838,5, 560,840,0])

    // Head over to one side, as if you'd just said something clever.
    p.lean(502,726,4,-18,1.07)
    p.cut(silver,[304,476, 286,404, 284,322, 300,236, 340,166, 400,110, 470,76, 540,73, 606,100, 664,156,
                  706,232, 724,322, 722,404, 704,476])
    p.cut(cool,[606,100, 664,156, 706,232, 724,322, 722,404, 704,476, 690,400, 644,250, 590,190])
    p.cut(mid,[320,436, 290,424, 274,450, 280,506, 300,544, 326,540])
    p.cut(deep,[308,452, 290,450, 292,496, 310,522])
    p.cut(shade,[690,436, 718,424, 734,450, 730,506, 712,544, 684,540])
    p.cut(skin,[326,344, 354,276, 402,228, 452,206, 502,200, 556,204, 608,228, 652,270, 680,340, 694,424,
                690,516, 676,594, 652,662, 614,708, 566,730, 438,730, 390,708, 350,660, 326,590, 312,510, 312,424])
    p.cut(0x99583a,[326,344, 354,276, 402,228, 436,214, 380,326, 356,420, 350,560, 328,596, 312,510, 312,424])
    p.cut(mid,[608,228, 652,270, 680,340, 694,424, 690,516, 676,594, 652,662, 614,708, 566,730, 476,730,
               562,696, 612,636, 618,572, 654,516, 650,448, 628,390])
    p.brush(mid,[420,306,0, 505,294,4, 600,304,0])
    p.cut(0xb26a49,[340,500, 386,478, 430,502, 414,538, 368,546])
    p.cut(0xdc9a6e,[348,497, 386,478, 412,491, 376,506])
    p.cut(0x8a4932,[590,506, 632,484, 668,496, 654,536, 614,544])

    // Plum lids, and one eyebrow already knocking fifty quid off.
    p.cut(0x86305e,[374,454, 392,416, 430,403, 470,415, 486,454, 430,430])
    p.cut(0x6b2550,[538,452, 556,411, 596,399, 636,412, 652,450, 596,427])
    p.cut(0xfaeed6,[386,458, 404,440, 430,433, 456,440, 474,458, 452,468, 428,471, 404,468])
    p.cut(0xe4d5c0,[550,456, 568,437, 594,430, 620,437, 638,454, 618,465, 596,468, 572,466])
    p.pips(deep,19,[430,452, 594,449])
    p.cut(0x9a5426,[417,455, 443,455, 437,467, 423,467])
    p.cut(0x9a5426,[581,452, 607,452, 601,464, 587,464])
    p.cut(0xffffff,[434,440, 445,444, 437,451])
    p.cut(0xffffff,[598,437, 609,441, 601,448])
    p.cut(deep,[378,463, 402,438, 429,428, 458,436, 486,464, 456,445, 429,437, 404,447])
    p.cut(deep,[538,461, 566,434, 595,425, 622,433, 648,459, 620,442, 595,434, 568,444])
    p.brush(shade,[390,472,0, 428,485,4, 470,472,0])
    p.brush(deep,[554,469,0, 596,482,4, 636,468,0])
    p.cut(0xdcd6d2,[372,404, 394,376, 434,362, 484,372, 482,388, 436,380, 400,390])
    p.cut(0xc2babd,[540,364, 586,336, 632,344, 670,384, 630,362, 588,355, 548,380])
    p.cut(shade,[366,456, 336,446, 337,452])
    p.cut(shade,[368,468, 338,469, 340,475])
    p.cut(deep,[660,450, 686,438, 687,444])
    p.cut(deep,[660,462, 688,460, 688,466])

    p.cut(shade,[514,436, 524,490, 552,532, 560,552, 546,566, 516,570, 500,560, 512,520])
    p.cut(lit,[498,440, 512,452, 520,520, 522,556, 500,566, 468,560, 452,546, 462,524, 486,500])
    p.cut(deep,[466,562, 482,552, 496,566])
    p.cut(deep,[520,567, 534,555, 548,563])
    p.brush(shade,[446,548,0, 386,578,5, 372,640,0])
    p.brush(deep,[572,546,0, 636,572,5, 654,630,0])

    // The gap's on show because she's never once shut her mouth on a sale.
    p.cut(0x2b0b12,[400,594, 456,602, 502,608, 548,602, 614,580, 596,628, 554,660, 502,670, 452,662, 414,632])
    p.cut(0xfff8ea,[408,596, 456,604, 502,610, 548,604, 606,584, 590,618, 550,642, 502,650, 454,644, 420,620])
    p.cut(0x2b0b12,[491,607, 514,607, 511,652, 494,652])
    p.cut(0xc9ad94,[452,606, 457,606, 455,642])
    p.cut(0xc9ad94,[547,605, 552,604, 550,640])
    p.cut(red,[388,588, 440,584, 478,576, 502,583, 528,575, 574,578, 624,567, 602,592, 548,606, 502,612, 454,606])
    p.cut(0xd6404f,[394,596, 414,632, 452,660, 502,668, 554,658, 596,626, 618,578, 610,640, 560,682,
                    502,693, 444,684, 400,646])
    p.cut(0xff8f8a,[476,677, 530,676, 522,685, 484,686])
    p.cut(0x96563a,[470,704, 514,700, 536,708, 506,720])

    // They've been up there since 1993. She's never been seen to look through them.
    p.brush(0x7a4219,[356,120,10, 308,230,9, 290,380,0])
    p.brush(0x5f3214,[684,126,10, 716,236,9, 726,390,0])
    p.cut(shell,[340,64, 488,80, 496,178, 360,170])
    p.cut(brown,[532,82, 684,76, 700,170, 538,184])
    p.cut(0xe9a24c,[340,64, 488,80, 486,94, 350,80])
    p.cut(0xd58c3b,[532,82, 684,76, 680,90, 536,97])
    p.cut(0x92d4dc,[366,94, 466,104, 472,154, 380,148])
    p.cut(0x7bbfce,[558,108, 656,103, 668,146, 562,156])
    p.cut(0xeffcf6,[384,97, 414,100, 402,149, 388,148])
    p.cut(0xdcf5f3,[580,107, 610,106, 604,151, 586,153])
    p.cut(brown,[484,106, 538,108, 540,134, 490,132])
    p.specks(0x5f3214,7,[361,120, 430,164, 514,121, 679,126])

    p.hoop(gold,[286,606,36,60],8,7)
    p.hoop(0xdb9d2c,[728,602,38,60],8,7)
    p.brush(0xffeca8,[253,584,0, 251,616,4, 266,652,0])
    return p.sheet
}

// MARK: Reg Odell

private func engraveReg()->[SixStamp] {
    let amber=0xf0a43c,paint=0xd07c24,red=0xd93a34,cream=0xfff3dc
    let navy=0x263c66,night=0x18274a,sky=0x3d5a8e,band=0x12a9d8,gold=0xf2b632
    let skin=0xecb58d,lit=0xffdcae,mid=0xcf8c69,shade=0xa9654f,deep=0x4d2729
    let white=0xf8f3e8,cool=0xbbbcc6,linen=0xfffaf0,black=0x1a2030
    var p=SixPress()

    // Car Park 4. There's no 1, 2 or 3. The barrier's up, so somebody has paid a pound.
    p.cut(amber,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0xfabf5c,[420,0, 1000,0, 1000,520])
    p.cut(paint,[162,190, 218,190, 218,620, 162,620])
    p.cut(paint,[162,190, 218,190, 70,470, 10,470])
    p.cut(paint,[10,470, 254,470, 254,524, 10,524])
    p.cut(0x2f7a5a,[0,716, 1000,690, 1000,1000, 0,1000])
    p.cut(0xfbe6bd,[0,700, 1000,674, 1000,692, 0,718])
    p.cut(cream,[822,0, 878,0, 989,1000, 933,1000])
    p.cut(red,[829,60, 881,30, 891,120, 839,150])
    p.cut(red,[849,240, 901,210, 911,300, 859,330])
    p.cut(red,[869,420, 921,390, 931,480, 879,510])
    p.cut(red,[889,600, 941,570, 951,660, 899,690])
    p.cut(red,[909,780, 961,750, 971,840, 919,870])
    p.cut(red,[929,960, 981,930, 989,1000, 933,1000])

    // The gateman's coat. Nobody has told it the gate's gone.
    p.cut(navy,[40,1000, 78,932, 170,876, 290,838, 400,806, 640,800, 752,828, 860,866, 938,920, 974,1000])
    p.cut(sky,[752,828, 860,866, 938,920, 974,1000, 880,1000, 820,900])
    p.cut(night,[40,1000, 78,932, 170,876, 220,900, 200,1000])
    p.cut(0x13203c,[186,872, 276,842, 296,888, 206,918])
    p.cut(0x1f3158,[728,822, 818,850, 800,894, 712,866])
    p.pips(gold,14,[236,886, 768,862])
    p.cut(mid,[424,690, 590,686, 596,806, 560,860, 460,862, 420,810])
    p.cut(skin,[540,700, 590,686, 596,806, 560,860, 534,861])
    p.cut(shade,[424,690, 590,686, 592,726, 500,752, 474,800, 470,862, 460,862, 420,810])
    p.brush(shade,[560,748,0, 552,796,4, 536,846,0])
    p.cut(0xdfe2e6,[420,850, 612,846, 590,1000, 436,1000])
    p.cut(0xd4d7dc,[398,784, 430,806, 512,830, 592,802, 622,776, 630,834, 512,876, 394,840])
    p.cut(linen,[512,830, 592,802, 622,776, 630,834, 512,876])
    p.cut(0x1f3158,[372,812, 296,852, 330,960, 372,1000, 462,1000, 414,900])
    p.cut(0x4a6aa0,[646,804, 722,842, 690,960, 652,1000, 566,1000, 636,896])
    p.cut(black,[492,874, 552,872, 544,922, 500,924])
    p.cut(black,[502,926, 543,924, 558,1000, 490,1000])
    p.brush(0x4a556b,[532,930,0, 540,966,4, 544,1000,0])
    p.cut(0xe6e7ea,[390,798, 410,904, 474,988, 514,866])
    p.cut(linen,[630,792, 646,898, 600,988, 530,866])

    // CAIRN CARS, three stones high. Nobody mentions it. And the pencil, on its string.
    p.cut(gold,[704,912, 768,904, 776,966, 712,975])
    p.cut(band,[713,920, 760,914, 767,958, 720,965])
    p.gems(linen,15,6,[742,952])
    p.gems(linen,11,5,[740,941])
    p.gems(linen,8,5,[738,930])
    p.brush(linen,[288,862,2, 272,926,2])
    p.cut(0xffc93c,[264,926, 278,927, 280,1000, 262,1000])

    // Hair getting out at the back, and the hearing aid that's been guessing.
    p.lean(508,752,-3.5,16,1.08)
    p.cut(cool,[346,262, 292,214, 256,196, 262,250, 236,262, 262,310, 240,336, 272,372, 254,408, 292,428,
                282,470, 330,478, 362,420])
    p.cut(white,[346,262, 292,214, 256,196, 276,248, 246,266, 286,312, 252,338, 300,366, 330,360])
    p.cut(white,[664,300, 712,292, 702,330, 730,344, 704,376, 722,404, 692,420, 690,462, 656,440])
    p.cut(mid,[356,424, 326,408, 302,428, 306,490, 326,544, 360,556])
    p.cut(shade,[342,434, 322,430, 322,484, 342,514])
    p.cut(0x9fb4bd,[306,476, 290,492, 296,534, 320,540, 320,504])
    p.cut(0xf7c79a,[664,424, 698,412, 716,436, 708,496, 686,540, 660,544])

    p.cut(skin,[352,300, 346,400, 346,480, 358,560, 380,632, 412,696, 456,740, 508,754, 560,740, 602,696,
                634,632, 656,560, 668,480, 668,400, 662,300])
    p.cut(lit,[590,360, 664,340, 668,400, 668,480, 656,560, 634,632, 602,696, 570,728, 596,640, 584,590,
               622,540, 600,470])
    p.cut(mid,[352,300, 346,400, 346,480, 358,560, 380,632, 412,696, 456,740, 508,754, 494,718, 448,664,
               424,604, 438,540, 404,470, 400,380, 420,300])
    p.cut(shade,[352,300, 662,300, 666,376, 600,368, 508,380, 420,372, 348,390])
    p.cut(0xba7859,[388,556, 424,574, 442,632, 432,676, 408,644, 392,600])
    p.cut(0xe0a27a,[630,556, 606,582, 592,636, 602,670, 624,626])
    p.cut(0xe09a7c,[360,500, 402,486, 438,506, 420,536, 380,538])
    p.cut(0xf9b78e,[588,508, 626,490, 662,498, 650,530, 610,538])
    p.cut(0xfff0cf,[610,497, 648,485, 665,497, 634,508])

    // He looks at the car first. He'll get to you.
    p.cut(0xe9e2d8,[398,458, 418,441, 442,434, 464,442, 480,460, 458,470, 432,472])
    p.cut(0xfffcf4,[546,460, 562,442, 586,434, 610,441, 628,457, 602,470, 574,472])
    p.pips(0x4fa3ca,18,[449,455, 594,454])
    p.gems(deep,8,9,[452,457, 597,456])
    p.cut(0xffffff,[455,445, 464,448, 457,454])
    p.cut(0xffffff,[600,444, 609,447, 602,453])
    p.cut(0xc98767,[388,462, 404,430, 442,416, 476,428, 490,464, 464,443, 442,434, 418,441])
    p.cut(0xf0bd92,[536,464, 552,428, 588,415, 624,428, 638,460, 610,441, 586,434, 562,442])
    p.brush(deep,[392,462,0, 420,440,4, 460,439,4, 486,464,0])
    p.brush(deep,[540,464,0, 564,440,4, 608,439,4, 634,460,0])
    p.brush(shade,[402,480,0, 442,498,5, 478,480,0])
    p.brush(mid,[550,480,0, 588,498,5, 624,479,0])
    p.cut(shade,[384,462, 356,448, 356,455])
    p.cut(shade,[384,474, 354,474, 356,480])
    p.cut(mid,[642,460, 663,446, 664,453])
    p.cut(mid,[642,472, 665,470, 664,477])
    p.cut(0xe2dfde,[496,420, 480,392, 440,380, 398,380, 354,356, 372,392, 344,398, 376,416, 360,432,
                    408,422, 450,412])
    p.cut(0xfffcf4,[522,420, 538,392, 578,378, 620,378, 666,350, 648,388, 680,394, 646,414, 664,430,
                    612,422, 566,412])
    p.brush(cool,[380,386,0, 420,398,4, 476,406,0])
    p.brush(cool,[638,384,0, 600,396,4, 544,406,0])

    p.cut(shade,[500,410, 506,470, 490,520, 464,562, 470,584, 500,592, 520,594, 506,560, 512,500, 514,430])
    p.cut(lit,[514,414, 512,500, 506,560, 520,594, 550,586, 562,568, 542,530, 530,470, 524,420])
    p.cut(0xf0987a,[492,564, 520,552, 548,568, 534,586, 504,586])
    p.cut(0xfff3d8,[518,472, 527,502, 535,546, 521,558, 514,520])
    p.cut(deep,[478,588, 492,578, 502,592])
    p.cut(deep,[528,592, 540,578, 552,584])

    // Dry, and only on the one side.
    p.brush(shade,[464,580,0, 430,624,5, 426,682,0])
    p.brush(mid,[558,578,0, 602,608,5, 616,662,0])
    p.cut(mid,[492,620, 497,620, 494,642])
    p.cut(mid,[508,618, 513,618, 510,642])
    p.cut(mid,[524,620, 529,620, 527,640])
    p.cut(0xb8655a,[446,652, 480,644, 506,648, 530,642, 572,640, 594,630, 556,654, 508,658, 474,658])
    p.cut(0xcf8070,[466,660, 508,662, 556,654, 540,673, 508,679, 480,675])
    p.brush(deep,[440,652,0, 474,657,4, 508,658,4, 560,650,4, 602,624,0])
    p.cut(lit,[494,712, 524,702, 552,712, 524,736])
    p.brush(shade,[484,694,0, 512,700,4, 542,692,0])

    // The cap goes on last. It comes off for one thing, and that's upstairs.
    p.cut(white,[350,336, 396,350, 372,362, 384,376, 356,372])
    p.cut(navy,[286,148, 296,94, 380,62, 508,48, 636,58, 724,88, 736,142, 700,216, 318,222])
    p.cut(night,[286,148, 296,94, 380,62, 420,140, 396,220, 318,222])
    p.cut(sky,[636,58, 724,88, 736,142, 700,216, 622,218, 612,130])
    p.brush(0x6d8cc0,[560,58,0, 650,70,4, 718,94,0])
    p.cut(0x17233f,[322,238, 508,228, 698,232, 694,304, 508,312, 328,310])
    p.cut(0x2b4169,[600,230, 698,232, 694,304, 604,308])
    p.cut(band,[318,214, 508,204, 700,208, 698,234, 508,230, 322,240])
    p.cut(0x0b7fa8,[318,214, 412,209, 414,235, 322,240])
    p.cut(0x5fd4f2,[606,206, 700,208, 698,234, 608,232])
    p.pips(gold,10,[362,284, 664,276])
    p.cut(gold,[528,120, 596,116, 600,184, 532,188])
    p.cut(0xfff3c0,[528,120, 596,116, 590,124, 536,127])
    p.cut(band,[543,135, 583,133, 586,169, 546,172])
    p.cut(0x141b2a,[334,292, 420,276, 508,272, 600,274, 688,286, 676,330, 600,348, 508,354, 416,350, 344,334])
    p.cut(0x6d7d98,[470,340, 600,334, 670,316, 662,330, 600,343, 508,349])
    return p.sheet
}

// MARK: Imogen Last

private func engraveImogen()->[SixStamp] {
    let teal=0x0f6690,wall=0x0b3450,post=0x0a2b45,amber=0xf5a83c,bulb=0xffd27a
    let hair=0x17151f,sheen=0x4b4768
    let skin=0xf6c9a4,lit=0xffe6c6,cool=0xb58fa6,dim=0x8a688c,deep=0x2c1a30
    let coat=0xfff3dc,shade=0xb4bcd8,fold=0x8c96bd
    let king=0x1fa6d4,glove=0xc9813f
    var p=SixPress()

    // The roof, with one lamp on, and the only thing up here she wants.
    p.cut(teal,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x1d86ac,[0,440, 1000,390, 1000,640, 0,640])
    p.cut(0x4aa3b0,[146,142, 214,150, 330,640, 20,640])
    p.oval(0xe0963a,[180,138,86,86],10)
    p.cut(0x0d4467,[0,640, 0,548, 96,548, 96,520, 176,520, 176,566, 262,566, 262,640])
    p.cut(0x0d4467,[740,640, 740,526, 812,526, 812,478, 896,478, 896,510, 1000,510, 1000,640])
    p.gems(amber,7,7,[40,590, 78,574, 150,548, 220,600, 780,552, 852,512, 960,542])
    p.cut(wall,[0,640, 1000,640, 1000,700, 0,700])
    p.cut(0x59b6d4,[0,654, 1000,654, 1000,664, 0,664])
    p.cut(0x59b6d4,[0,680, 1000,680, 1000,690, 0,690])
    p.cut(0x3a4760,[0,700, 1000,700, 1000,1000, 0,1000])
    p.cut(0xf0c23a,[0,722, 340,725, 340,732, 0,729])
    p.cut(0xf0c23a,[664,727, 1000,730, 1000,737, 664,734])
    p.cut(post,[120,118, 134,118, 140,700, 118,700])
    p.cut(post,[96,96, 232,110, 230,128, 96,116])
    p.cut(bulb,[136,122, 226,131, 214,150, 146,142])

    // It's flashing. She hasn't noticed yet.
    p.cut(king,[762,640, 770,618, 798,572, 1000,566, 1000,692, 768,692])
    p.cut(wall,[788,616, 810,582, 1000,577, 1000,616])
    p.cut(king,[888,576, 900,576, 904,618, 890,618])
    p.cut(0x0d6f9a,[762,656, 1000,652, 1000,692, 768,692])
    p.oval(0x141b2a,[848,688,27,27],8)
    p.gems(0x9fb4bd,12,12,[848,688])
    p.gems(amber,20,17,[776,640])
    p.gems(0xfff0b8,9,8,[776,640])

    // A white coat takes the colour of whatever light it's under.
    p.cut(coat,[86,1000, 112,924, 186,864, 300,828, 410,800, 600,800, 712,828, 824,864, 894,922, 920,1000])
    p.cut(shade,[506,828, 600,800, 712,828, 824,864, 894,922, 920,1000, 500,1000])
    p.cut(0xffc877,[112,924, 186,864, 300,828, 306,846, 206,884, 134,938, 112,1000, 86,1000])
    p.brush(0xcfc4b4,[236,872,0, 214,934,5, 228,1000,0])
    p.brush(fold,[778,872,0, 800,934,5, 786,1000,0])
    p.cut(0xe9dfcc,[306,846, 400,850, 436,1000, 330,1000])
    p.cut(0xa3acd0,[608,850, 702,846, 678,1000, 572,1000])

    // One bob, cut with a spirit level.
    p.cut(hair,[502,102, 424,110, 352,146, 304,206, 280,290, 268,400, 262,540, 270,660, 300,726, 350,756,
                392,762, 380,700, 624,700, 612,762, 654,756, 704,726, 734,660, 742,540, 736,400, 724,290,
                700,206, 652,146, 580,110])
    p.cut(skin,[410,660, 596,660, 602,806, 404,806])
    p.cut(dim,[409,690, 597,690, 602,806, 504,810, 500,768, 430,748])
    p.cut(coat,[386,768, 418,792, 504,812, 588,792, 620,768, 634,836, 504,876, 372,836])
    p.cut(shade,[504,812, 588,792, 620,768, 634,836, 504,876])
    p.cut(0xfffaf0,[362,806, 388,920, 470,990, 512,870])
    p.cut(0xe2d7c2,[379,880, 512,870, 470,990, 388,920])
    p.cut(0xccd3ea,[646,806, 620,920, 538,990, 496,870])
    p.cut(0x97a2c8,[629,880, 496,870, 538,990, 620,920])
    p.brush(fold,[503,940,0, 500,972,4, 500,1000,4])
    p.gems(0x7680ab,9,9,[524,984])

    // Everybody else on these sheets is leaning. She isn't.
    p.cut(skin,[342,364, 662,364, 666,480, 658,570, 638,640, 598,694, 542,726, 462,726, 406,694, 366,640,
                346,570, 338,480])
    p.cut(cool,[512,364, 662,364, 666,480, 658,570, 638,640, 598,694, 542,726, 498,726, 508,640, 520,606,
                502,562, 514,480])
    p.cut(0xe3a98a,[366,640, 346,570, 370,556, 424,636, 456,702, 462,726, 406,694])
    p.cut(0x9a7592,[638,640, 658,570, 634,556, 580,636, 548,702, 542,726, 598,694])
    p.cut(0xd99f8a,[342,364, 512,364, 513,388, 341,384])
    p.cut(0x94708e,[512,364, 662,364, 663,384, 513,388])
    p.cut(0xdda289,[484,410, 501,436, 495,494, 480,476, 464,440])
    p.cut(0x9a7592,[520,410, 503,436, 509,494, 524,476, 540,440])
    p.cut(lit,[352,528, 392,512, 430,527, 402,556, 364,558])
    p.cut(0xc8a2b4,[652,528, 612,512, 574,527, 602,556, 640,558])

    // The shine on it comes in blocks, two rows of them, and two more down the lamp side.
    p.cut(sheen,[324,214, 348,205, 330,262, 305,270])
    p.cut(sheen,[472,200, 520,200, 521,262, 468,262])
    p.cut(sheen,[562,201, 602,203, 610,262, 567,261])
    p.cut(sheen,[303,276, 328,268, 318,322, 292,328])
    p.cut(sheen,[347,268, 381,264, 379,317, 341,322])
    p.cut(sheen,[424,262, 521,262, 521,316, 421,318])
    p.cut(sheen,[567,261, 610,262, 616,319, 571,317])
    p.cut(sheen,[652,266, 683,270, 688,325, 656,320])
    p.cut(sheen,[286,414, 306,412, 302,508, 281,510])
    p.cut(sheen,[278,516, 324,520, 322,632, 270,610])
    p.cut(amber,[352,146, 304,206, 280,290, 268,400, 262,540, 274,540, 281,402, 294,294, 318,214, 362,152])
    p.cut(0x4aa5cc,[700,206, 724,290, 736,400, 742,540, 733,540, 725,402, 712,294, 690,214])
    p.brush(sheen,[700,440,0, 704,590,5, 670,732,0])

    // The very good dentist. This won't hurt, and she'd tell you if it would.
    p.cut(0xcf8f90,[360,480, 381,449, 419,436, 457,450, 476,486, 446,466, 419,458, 392,466])
    p.cut(0x86607f,[644,480, 623,449, 585,436, 547,450, 528,486, 558,466, 585,458, 612,466])
    p.cut(0xfff8ee,[371,485, 393,466, 419,458, 446,466, 463,487, 438,497, 417,500, 392,497])
    p.cut(0xddd2e2,[633,485, 611,466, 585,458, 558,466, 541,487, 566,497, 587,500, 612,497])
    p.pips(0x3f7fa6,20,[418,480, 586,480])
    p.gems(hair,9,11,[418,480, 586,480])
    p.cut(0xffffff,[423,467, 434,471, 426,479])
    p.cut(0xffffff,[591,467, 602,471, 594,479])
    p.cut(hair,[350,470, 392,459, 419,452, 448,460, 474,491, 446,472, 419,465, 394,472])
    p.cut(hair,[654,470, 612,459, 585,452, 556,460, 530,491, 558,472, 585,465, 610,472])
    p.brush(0xc08a84,[380,502,0, 417,510,3, 458,502,0])
    p.brush(dim,[624,502,0, 587,510,3, 546,502,0])
    p.cut(hair,[350,424, 384,398, 424,388, 478,405, 476,417, 424,400, 387,410])
    p.cut(hair,[654,424, 620,398, 580,388, 526,405, 528,417, 580,400, 617,410])

    p.cut(lit,[502,434, 511,472, 519,546, 506,560, 477,556, 485,534, 495,490])
    p.cut(dim,[510,440, 523,492, 536,538, 531,554, 518,560, 519,546, 512,480])
    p.cut(deep,[484,557, 493,551, 502,561])
    p.cut(deep,[515,562, 523,553, 532,558])
    p.brush(0xd59c86,[468,568,0, 442,598,3, 433,626,0])
    p.brush(dim,[536,568,0, 562,598,3, 571,626,0])

    // Not quite a smile. She'd have said.
    p.cut(0x8c1a34,[444,638, 476,626, 494,621, 503,626, 512,621, 530,626, 562,636, 530,641, 503,643, 474,642])
    p.cut(0xc22f4a,[452,640, 474,642, 503,644, 530,642, 554,639, 532,660, 503,666, 474,660])
    p.brush(0x3a0d1c,[438,635,0, 474,642,3, 532,642,3, 568,633,0])
    p.cut(0xf0808a,[484,651, 506,650, 500,657, 490,657])
    p.cut(lit,[480,698, 502,692, 502,716, 486,714])

    // Have hers. She always pays.
    p.cut(0xffc23f,[742,770, 828,752, 854,862, 768,882])
    p.cut(0x2b3350,[752,792, 830,775, 834,790, 755,808])
    p.cut(0xb9772a,[760,826, 806,816, 808,826, 762,836])
    p.cut(glove,[744,1000, 734,946, 750,900, 788,876, 838,878, 870,910, 874,958, 862,1000])
    p.cut(0xdf9a52,[790,890, 806,848, 828,840, 840,856, 832,896])
    p.cut(0xf0b26a,[742,922, 746,876, 764,852, 784,858, 788,888, 772,934])
    p.brush(0x8a5426,[800,912,0, 836,918,4, 868,908,0])
    p.brush(0x8a5426,[796,944,0, 834,950,4, 870,940,0])
    p.brush(0x8a5426,[800,976,0, 832,982,4, 864,974,0])
    return p.sheet
}

private let comfortPlate=engraveComfort()
private let regPlate=engraveReg()
private let imogenPlate=engraveImogen()

extension Canvas {
    static let sixIDs=["comfort","reg","imogen"]

    func sixPrint(_ voice:String,_ x:Float,_ y:Float,_ side:Float) {
        switch voice.lowercased() {
        case "comfort":pullSix(comfortPlate,x,y,side)
        case "reg":pullSix(regPlate,x,y,side)
        case "imogen":pullSix(imogenPlate,x,y,side)
        default:break
        }
    }

    private func pullSix(_ plate:[SixStamp],_ x:Float,_ y:Float,_ side:Float) {
        guard side>0 else {return}
        let corner=V2(x,y)
        for s in plate {
            let a:V2=corner+s.a*side
            let b:V2=corner+s.b*side
            let c:V2=corner+s.c*side
            tri(a,b,c,s.color)
        }
    }
}
