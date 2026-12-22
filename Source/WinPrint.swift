import simd

// Portraits for the Penny Bank, printed to sit beside the sixteen on the cast sheet.
// Outlines are in thousandths of a tile, y down, listed from back to front. Each
// plate is cut into triangles once and kept, so drawing it only scales and inks it.

private struct PennyStamp {
    let a:V2
    let b:V2
    let c:V2
    let color:Int
}

private struct PennyPress {
    // Turned fifteen degrees, so a row of coins looks sewn on by hand.
    private static let six:[V2]=[
        V2(0.97,0.26),V2(0.26,0.97),V2(-0.71,0.71),
        V2(-0.97,-0.26),V2(-0.26,-0.97),V2(0.71,-0.71)
    ]
    var sheet:[PennyStamp]=[]
    private var pivot=V2(0,0)
    private var axis=V2(1,0)
    private var slide=V2(0,0)

    init(){sheet.reserveCapacity(400)}

    // Heads are drawn upright, then leaned about the chin. Turn is cosine, sine.
    mutating func lean(_ about:V2,_ turn:V2,_ shift:Float) {
        pivot=about
        axis=turn
        slide=V2(shift,0)
    }
    private func at(_ x:Int,_ y:Int)->V2 {
        let dx:Float=Float(x)-pivot.x
        let dy:Float=Float(y)-pivot.y
        let px:Float=dx*axis.x-dy*axis.y
        let py:Float=dx*axis.y+dy*axis.x
        let p:V2=pivot+slide+V2(px,py)
        return p*Float(0.001)
    }

    // Any simple outline will do, hollows included. Ears come off one at a
    // time, so n points always cost n-2 triangles.
    mutating func cut(_ color:Int,_ outline:[Int]) {
        var ring:[V2]=[]
        ring.reserveCapacity(outline.count/2)
        for i in stride(from:0,to:outline.count-1,by:2) {
            ring.append(at(outline[i],outline[i+1]))
        }
        var area:Float=0
        for i in 0..<ring.count {
            area+=cross2(ring[i],ring[(i+1)%ring.count])
        }
        if area<0 {ring.reverse()}
        while ring.count>2 {
            let n=ring.count
            var ear=0
            for i in 0..<n where isEar(ring,i) {
                ear=i
                break
            }
            sheet.append(PennyStamp(a:ring[(ear+n-1)%n],b:ring[ear],c:ring[(ear+1)%n],color:color))
            ring.remove(at:ear)
        }
    }
    private func isEar(_ ring:[V2],_ i:Int)->Bool {
        let n=ring.count
        let a=ring[(i+n-1)%n]
        let b=ring[i]
        let c=ring[(i+1)%n]
        let ab=b-a,bc=c-b,ca=a-c
        if cross2(ab,bc)<=0 {return false}
        for q in ring where q != a && q != b && q != c {
            if cross2(ab,q-a)>=0 && cross2(bc,q-b)>=0 && cross2(ca,q-c)>=0 {return false}
        }
        return true
    }

    // Coins, bulbs and the light on a coin are given as a list of centres.
    mutating func pips(_ color:Int,_ radius:Float,_ centres:[Int]) {
        let r:Float=radius*0.001
        for i in stride(from:0,to:centres.count-1,by:2) {
            let o=at(centres[i],centres[i+1])
            let first=o+PennyPress.six[0]*r
            for j in 1..<5 {
                let b=o+PennyPress.six[j]*r
                let c=o+PennyPress.six[j+1]*r
                sheet.append(PennyStamp(a:first,b:b,c:c,color:color))
            }
        }
    }
    mutating func bulbs(_ color:Int,_ r:Int,_ centres:[Int]) {
        for i in stride(from:0,to:centres.count-1,by:2) {
            let x=centres[i],y=centres[i+1]
            cut(color,[x,y-r, x+r,y, x,y+r, x-r,y])
        }
    }
    mutating func glints(_ color:Int,_ centres:[Int]) {
        for i in stride(from:0,to:centres.count-1,by:2) {
            let x=centres[i],y=centres[i+1]
            cut(color,[x-4,y-15, x+14,y-9, x+11,y+6])
        }
    }
}

// MARK: Win Hocking, 1188 vertices

private func engraveWin()->[PennyStamp] {
    let ink=0x17212b,seam=0x26343f
    let amber=0xf0a13c,glow=0xfff0c6
    let navy=0x14233a,collar=0x1e3853,lit=0x315a7e
    let copper=0xd9853f,dull=0xa65b34,shine=0xffcb8e
    let skin=0xe5a77f,shade=0xa6503a,deep=0x6c312b,pale=0xf9d3ac,rouge=0xd9694f
    let white=0xf7eedc,cool=0xa5b7ba,strand=0x8499a1
    let red=0xce2730,claret=0x9c1626
    var p=PennyPress()

    // The arcade at night, with the lighthouse beam across the back wall.
    p.cut(0x7a2032,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0xa53239,[1000,150, 1000,250, 0,420, 0,0, 330,0])
    p.cut(0x932935,[0,655, 1000,640, 1000,1000, 0,1000])

    // The bulbs over her door. W and N stand either side, and she is the I.
    p.cut(amber,[18,388, 56,388, 94,640, 55,640])
    p.cut(amber,[101,440, 127,440, 94,640, 62,640])
    p.cut(amber,[101,440, 127,440, 165,640, 133,640])
    p.cut(amber,[171,388, 209,388, 172,640, 133,640])
    p.cut(amber,[806,388, 846,388, 846,640, 806,640])
    p.cut(amber,[806,388, 852,388, 982,640, 936,640])
    p.cut(amber,[942,388, 982,388, 982,640, 942,640])
    p.bulbs(glow,10,[38,420, 114,478, 189,420, 826,420, 894,514, 962,612])

    // Coat, cardigan and throat, then the collar standing up in front.
    p.cut(navy,[0,1000, 0,900, 160,854, 310,800, 744,792, 890,848, 1000,886, 1000,1000])
    p.cut(lit,[800,814, 890,848, 1000,886, 1000,908, 886,872])
    p.cut(0x4fa39c,[440,880, 620,880, 524,1000])
    p.cut(0xd59770,[430,690, 640,680, 634,800, 612,872, 532,938, 448,872])
    p.cut(ink,[430,690, 640,680, 622,748, 570,792, 540,852, 524,930, 448,872])
    p.cut(collar,[262,628, 386,664, 440,716, 462,850, 520,1000, 404,1000, 304,900, 258,780])
    p.cut(ink,[788,772, 742,898, 640,1000, 666,1000, 762,906, 808,790])
    p.cut(lit,[786,612, 662,650, 618,706, 602,850, 528,1000, 640,1000, 742,898, 788,772])

    // Eighteen of the four hundred and twelve tuppences.
    p.pips(dull,21,[290,676, 290,740, 304,804, 338,864, 388,918, 206,888, 136,910, 66,934, 232,952])
    p.pips(copper,21,[756,662, 758,726, 746,790, 714,850, 666,906, 806,880, 874,904, 942,930, 778,948])
    p.glints(shine,[756,662, 758,726, 746,790, 714,850, 666,906])

    // Four degrees over to the left, with everything she means going up on the right.
    p.lean(V2(505,740),V2(0.99755,-0.06994),26)
    p.cut(ink,[286,530, 350,545, 372,660, 318,652, 280,600])
    p.cut(ink,[664,545, 728,528, 738,600, 700,655, 640,660])
    p.cut(skin,[345,350, 331,565, 356,650, 400,712, 452,752, 505,763, 558,750, 610,710, 652,648, 675,565, 665,350])
    p.cut(shade,[345,350, 331,565, 356,650, 400,712, 452,752, 505,763, 452,716, 408,656, 376,590, 352,520, 360,440, 384,350])
    p.cut(rouge,[572,546, 618,530, 664,540, 668,586, 656,612, 636,586, 602,564])
    p.cut(0xb7503f,[430,552, 386,546, 354,576, 362,622, 400,584])
    p.cut(pale,[602,530, 640,516, 670,524, 664,552, 628,548])

    // Nose, and the lines she has earned.
    p.cut(shade,[480,430, 497,470, 495,545, 503,567, 487,583, 464,576, 460,556, 477,530])
    p.cut(pale,[506,455, 520,510, 533,541, 515,557, 502,540])
    p.cut(ink,[472,570, 484,563, 496,572, 483,579])
    p.cut(ink,[512,572, 524,563, 536,568, 525,578])
    p.cut(shade,[541,546, 552,565, 538,582])
    p.cut(shade,[638,478, 668,470, 642,484])
    p.cut(shade,[636,490, 664,494, 640,497])
    p.cut(shade,[548,516, 590,526, 632,506, 590,535])
    p.cut(deep,[460,560, 420,578, 392,608, 380,652, 402,616, 428,592])
    p.cut(shade,[546,558, 590,568, 622,592, 634,638, 612,602, 584,580])
    p.cut(shade,[474,714, 505,720, 540,711, 505,729])
    p.cut(pale,[494,736, 530,727, 552,733, 528,750])

    // The stare. Sea green lids, wet liner, and one eyebrow already asking.
    p.cut(0x23707a,[350,436, 386,411, 430,404, 464,420, 473,456, 424,444])
    p.cut(0xe6d8c2,[374,468, 396,452, 428,447, 452,460, 464,488, 420,496])
    p.cut(ink,[405,456, 441,456, 446,476, 434,493, 412,493, 400,476])
    p.cut(0x3f9ca2,[408,478, 438,478, 431,489, 415,489])
    p.cut(white,[428,461, 440,465, 430,473])
    p.cut(deep,[376,471, 420,494, 466,489, 420,506])
    p.cut(ink,[346,438, 388,440, 430,433, 460,448, 474,490, 452,466, 428,456, 396,459, 372,471])
    p.cut(ink,[340,426, 372,388, 424,374, 480,400, 424,390, 378,403])
    p.cut(0x35999b,[650,432, 616,408, 572,400, 540,416, 528,454, 576,444])
    p.cut(0xfff5e0,[538,488, 550,460, 574,447, 606,451, 628,466, 582,496])
    p.cut(ink,[561,456, 597,456, 602,476, 590,493, 568,493, 556,476])
    p.cut(0x4db0b2,[564,478, 594,478, 587,489, 571,489])
    p.cut(white,[584,461, 596,465, 586,473])
    p.cut(deep,[536,489, 582,494, 627,469, 582,506])
    p.cut(ink,[526,490, 540,448, 572,432, 614,439, 658,434, 630,470, 606,457, 574,456, 549,466])
    p.cut(ink,[522,398, 566,362, 622,364, 668,410, 620,381, 572,378])

    // The smile. One of those teeth cost somebody a good summer.
    p.cut(ink,[418,603, 505,620, 597,592, 580,638, 543,664, 505,671, 466,665, 434,642])
    p.cut(0xfff5e0,[430,611, 466,619, 505,622, 543,616, 583,604, 568,631, 540,651, 505,658, 469,653, 444,636])
    p.cut(0xb79d80,[483,655, 489,656, 486,632])
    p.cut(0xb79d80,[502,657, 508,657, 505,633])
    p.cut(0xb79d80,[521,655, 527,654, 524,632])
    p.cut(amber,[545,616, 560,611, 557,638, 546,646])
    p.cut(claret,[409,599, 446,596, 480,593, 505,602, 532,591, 570,589, 608,585, 583,605, 543,617, 505,623, 466,620, 430,612])
    p.cut(red,[416,606, 434,642, 466,665, 505,671, 543,664, 580,638, 599,594, 593,650, 551,690, 505,700, 461,692, 423,655])
    p.cut(0xf99a82,[478,680, 522,682, 548,673, 524,691])

    // Hair set like a meringue: two side rolls, three turns and a peak.
    p.cut(white,[340,556, 286,532, 242,474, 230,402, 264,330, 240,276, 256,216, 308,184, 306,134, 350,88,
                 424,64, 500,56, 548,28, 610,20, 580,60, 646,82, 690,130, 694,180, 744,216, 762,272,
                 744,326, 780,394, 768,470, 724,532, 668,554, 674,450, 630,356, 530,332, 420,346, 350,420])
    p.cut(cool,[340,556, 286,532, 242,474, 230,402, 264,330, 274,400, 296,466, 341,512])
    p.cut(cool,[264,330, 350,286, 470,263, 600,266, 744,326, 610,242, 460,236, 320,246, 256,216, 240,276])
    p.cut(cool,[308,184, 390,160, 500,148, 600,154, 694,180, 598,132, 480,124, 392,128, 350,88, 306,134])
    p.cut(cool,[424,64, 500,56, 548,28, 566,50, 480,84, 416,92])
    p.cut(strand,[470,336, 448,304, 456,274, 438,306])
    p.cut(strand,[566,338, 584,304, 574,276, 596,306])
    p.cut(strand,[392,372, 344,338, 326,306, 334,344])
    p.cut(strand,[642,378, 684,342, 698,308, 694,348])
    p.cut(strand,[560,232, 576,196, 566,164, 590,198])
    p.cut(strand,[704,524, 740,464, 744,398, 754,468])
    p.cut(strand,[684,516, 706,454, 700,392, 718,456])
    p.cut(seam,[264,330, 344,284, 452,260, 540,258, 452,270, 352,298])
    p.cut(seam,[744,326, 684,292, 606,266, 680,305])
    p.cut(seam,[308,184, 392,156, 486,146, 394,168])
    p.cut(seam,[694,180, 640,160, 586,153, 636,171])
    p.cut(seam,[576,62, 532,84, 456,92, 528,96])
    p.pips(copper,25,[318,606, 690,600])
    return p.sheet
}

private let winPlate=engraveWin()

extension Canvas {
    func winPrint(_ x:Float,_ y:Float,_ side:Float) {pullPenny(winPlate,x,y,side)}

    private func pullPenny(_ plate:[PennyStamp],_ x:Float,_ y:Float,_ side:Float) {
        guard side>0 else {return}
        let corner=V2(x,y)
        for s in plate {
            tri(corner+s.a*side,corner+s.b*side,corner+s.c*side,s.color)
        }
    }
}
