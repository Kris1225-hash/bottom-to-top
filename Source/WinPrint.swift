import simd

// Win Hocking and Mr Keast, printed to sit beside the sixteen on the cast sheet.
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
            sheet.append(PennyStamp(a:ring[(ear+n-1)%n],b:ring[ear],c:ring[(ear+1)%n],color:color))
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

    // Coins, bulbs and the light on a coin are given as a list of centres.
    mutating func pips(_ color:Int,_ radius:Float,_ centres:[Int]) {
        let r:Float=radius*0.001
        for i in stride(from:0,to:centres.count-1,by:2) {
            let o:V2=at(centres[i],centres[i+1])
            let first:V2=o+PennyPress.six[0]*r
            for j in 1..<5 {
                let b:V2=o+PennyPress.six[j]*r
                let c:V2=o+PennyPress.six[j+1]*r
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

// MARK: Win Hocking, 1197 vertices

private func engraveWin()->[PennyStamp] {
    let ink=0x17212b,seam=0x26343f
    let amber=0xf0a13c,glow=0xfff0c6
    let navy=0x14233a,collar=0x1e3853,lit=0x315a7e
    let copper=0xd9853f,dull=0xa65b34,shine=0xffcb8e
    let skin=0xe5a77f,fold=0xbd6b50,shade=0x9a4838,deep=0x5f2a2a,pale=0xfbd8b4
    let white=0xf7eedc,cool=0xa5b7ba,strand=0x8499a1
    let red=0xce2730,claret=0x9c1626
    var p=PennyPress()

    // The arcade at night, with the lighthouse beam across the back wall.
    // Plum, so that nothing in the picture is as red as the lipstick.
    p.cut(0x5e2148,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x97375f,[1000,150, 1000,250, 0,420, 0,0])
    p.cut(0x7b2b55,[0,640, 1000,640, 1000,1000, 0,1000])

    // Her sign, in bulbs. W and N stand either side, and she is the I.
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
    p.cut(skin,[345,290, 331,565, 356,650, 400,712, 452,752, 505,763, 558,750, 610,710, 652,648, 675,565, 665,290])
    // One shadow, from under the fringe, down the far cheek and round to the chin.
    p.cut(shade,[348,330, 331,565, 356,650, 400,712, 452,752, 505,763, 474,726, 428,668,
                 398,606, 358,540, 372,430, 400,372, 440,342, 534,326, 644,352, 600,300])
    p.cut(0xd9694f,[572,546, 618,530, 664,540, 668,586, 656,612, 636,586, 602,564])
    p.cut(0xb7503f,[428,536, 386,528, 352,556, 356,600, 396,568])
    p.cut(pale,[602,530, 640,516, 670,524, 664,552, 628,548])

    // Nose, and the lines she has earned.
    p.cut(shade,[480,430, 497,468, 495,537, 503,559, 487,575, 464,568, 460,548, 477,522])
    p.cut(pale,[506,452, 520,503, 533,533, 515,549, 502,532])
    p.cut(ink,[472,562, 484,555, 496,564, 483,571])
    p.cut(ink,[512,564, 524,555, 536,560, 525,570])
    p.cut(shade,[541,538, 552,557, 538,574])
    p.cut(fold,[638,478, 668,470, 642,484])
    p.cut(fold,[636,490, 664,494, 640,497])
    p.cut(fold,[548,516, 590,526, 632,506, 590,535])
    p.cut(deep,[456,552, 410,566, 378,596, 364,646, 388,606, 420,580])
    p.cut(shade,[552,548, 598,556, 636,582, 646,630, 626,592, 590,568])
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
                 744,326, 780,394, 768,470, 724,532, 668,554, 674,450, 642,346, 536,310, 420,324, 348,404])
    p.cut(cool,[340,556, 286,532, 242,474, 230,402, 264,330, 274,400, 296,466, 341,512])
    p.cut(cool,[264,330, 350,280, 470,252, 600,255, 744,326, 610,230, 460,224, 320,238, 256,216, 240,276])
    p.cut(cool,[308,184, 390,160, 500,148, 600,154, 694,180, 598,132, 480,124, 392,128, 350,88, 306,134])
    p.cut(cool,[424,64, 500,56, 548,28, 566,50, 480,84, 416,92])
    p.cut(strand,[470,314, 450,290, 458,264, 440,291])
    p.cut(strand,[572,316, 590,290, 580,264, 602,291])
    p.cut(strand,[384,352, 342,330, 324,309, 331,336])
    p.cut(strand,[656,360, 688,334, 700,313, 701,340])
    p.cut(strand,[560,222, 576,192, 566,162, 590,193])
    p.cut(strand,[704,524, 740,464, 744,398, 754,468])
    p.cut(strand,[684,516, 706,454, 700,392, 718,456])
    p.cut(seam,[264,330, 346,278, 456,249, 540,247, 456,261, 352,293])
    p.cut(seam,[744,326, 682,287, 606,255, 678,300])
    p.cut(seam,[308,184, 392,156, 486,146, 394,168])
    p.cut(seam,[694,180, 640,160, 586,153, 636,171])
    p.cut(seam,[576,62, 532,84, 456,92, 528,96])
    p.pips(copper,25,[318,606, 690,600])
    return p.sheet
}

// MARK: Mr Keast, 1188 vertices

private func engraveKeast()->[PennyStamp] {
    let ink=0x17212b,cream=0xf4ecd6
    let skin=0xdf9f7b,mid=0xc27a5b,shade=0x9a4f3c,deep=0x5f2d29,pale=0xf7d2b0,rouge=0xcf6c55
    let white=0xf7eedc,cool=0xa5b7ba,strand=0x8499a1,scalp=0xdcb49a
    var p=PennyPress()

    // Morning on the lane, and foxgloves in the hedge.
    p.cut(0x737bb0,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x8d95c5,[1000,96, 1000,230, 0,500, 0,40])
    p.cut(0x454b7a,[0,640, 60,604, 118,626, 190,590, 500,700, 830,588, 900,616, 950,586, 1000,610, 1000,1000, 0,1000])
    p.cut(0x3f7f6d,[56,1000, 76,1000, 66,896])
    p.cut(0x3f7f6d,[932,1000, 952,1000, 940,866])
    p.bulbs(0xcf5a80,14,[64,902, 938,872])
    p.bulbs(0xcf5a80,12,[69,876, 934,846])
    p.bulbs(0xcf5a80,10,[73,854, 931,824])
    p.bulbs(0xcf5a80,8,[76,836, 928,806])
    p.bulbs(0xcf5a80,6,[78,822, 926,792])

    // His lollipop, held behind him. ST one side and OP the other, the way she has
    // her W and N, and from the front it happens to be a halo.
    p.lean(V2(500,430),V2(0.99863,-0.05234),0)
    p.cut(0xf0cf49,[918,430, 904,538, 862,639, 796,726, 709,792, 608,834, 392,834, 291,792,
                    204,726, 138,639, 96,538, 82,430, 96,322, 138,221, 204,134, 291,68,
                    392,26, 500,12, 608,26, 709,68, 796,134, 862,221, 904,322])
    p.cut(0xfff0a0,[796,134, 862,221, 904,322, 918,430, 898,430, 884,327, 845,231, 781,149])
    p.cut(0xbf9230,[82,430, 96,538, 138,639, 204,726, 219,711, 155,629, 116,533, 102,430])
    p.cut(ink,[878,430, 865,528, 827,619, 767,697, 689,757, 598,795, 402,795, 311,757,
               233,697, 173,619, 135,528, 122,430, 135,332, 173,241, 233,163, 311,103,
               402,65, 500,52, 598,65, 689,103, 767,163, 827,241, 865,332])
    p.cut(0x263543,[689,103, 767,163, 827,241, 311,757, 233,697, 173,619])
    p.cut(cream,[150,322, 228,322, 228,347, 175,347, 175,372, 228,372, 228,447, 150,447, 150,422, 203,422, 203,397, 150,397])
    p.cut(cream,[238,322, 314,322, 314,347, 289,347, 289,447, 263,447, 263,347, 238,347])
    p.cut(cream,[706,322, 748,322, 766,341, 766,428, 748,447, 706,447, 688,428, 688,341])
    p.cut(ink,[713,348, 741,348, 741,421, 713,421])
    p.cut(cream,[776,322, 832,322, 852,342, 852,384, 832,404, 801,404, 801,447, 776,447])
    p.cut(ink,[801,347, 827,347, 827,379, 801,379])

    // The white coat, a collar with room in it, and a tie the green of her cardigan.
    p.lean(V2(0,0),V2(1,0),0)
    p.cut(0x8fa2b1,[112,1000, 140,930, 222,874, 404,806, 614,800, 784,862, 862,920, 890,1000])
    p.cut(0xf4ecdb,[540,1000, 574,896, 614,800, 784,862, 862,920, 890,1000])
    p.cut(0x64788a,[236,900, 250,1000, 226,1000])
    p.cut(0xbccace,[764,900, 792,1000, 770,1000])
    p.cut(0x9fb0b9,[690,958, 752,948, 754,958, 692,968])
    p.cut(0xd7e0e2,[404,812, 614,806, 556,1000, 446,1000])
    p.cut(ink,[414,786, 604,780, 572,876, 504,908, 436,880])
    p.cut(mid,[438,680, 562,676, 566,790, 562,868, 504,900, 446,870, 444,790])
    p.cut(ink,[438,680, 578,676, 556,740, 528,772, 522,840, 504,900, 446,870, 444,790])
    p.cut(skin,[538,796, 554,812, 540,834])
    p.cut(0x3b837f,[492,956, 518,956, 546,1000, 464,1000])
    p.cut(0x4fa39c,[488,902, 522,902, 534,940, 518,956, 492,956, 476,940])
    p.cut(ink,[490,956, 520,956, 505,964])
    p.cut(0xd3dcdd,[416,796, 434,846, 502,908, 470,952, 402,840])
    p.cut(0xdfe5e4,[602,790, 580,842, 508,908, 546,948, 618,834])
    p.cut(0x5b6f82,[360,836, 368,922, 330,942, 420,1000, 400,1000, 306,940, 352,914, 346,842])
    p.cut(0xaab9c3,[404,804, 360,836, 368,922, 330,942, 420,1000, 470,1000, 448,920])
    p.cut(0x8396a4,[656,830, 648,918, 686,936, 594,1000, 614,1000, 710,936, 664,910, 670,836])
    p.cut(0xfffaee,[614,798, 656,830, 648,918, 686,936, 594,1000, 542,1000, 566,914])

    // A long face, tipped three degrees, which is him listening.
    p.lean(V2(505,740),V2(0.99863,0.05234),-22)
    p.cut(0x95503d,[362,420, 336,406, 318,426, 320,476, 336,528, 362,546])
    p.cut(deep,[352,440, 332,430, 334,474, 346,506])
    p.cut(skin,[638,420, 666,404, 684,424, 682,474, 664,526, 634,546])
    p.cut(shade,[648,440, 670,428, 668,472, 652,508])
    p.cut(skin,[366,250, 354,350, 356,450, 364,540, 384,622, 424,690, 466,724, 508,732,
                550,720, 588,682, 618,616, 636,540, 644,450, 646,350, 634,250, 500,180])
    p.cut(shade,[366,250, 354,350, 356,450, 364,540, 384,622, 424,690, 466,724, 508,732,
                 476,704, 436,660, 430,600, 390,532, 378,462, 388,404, 382,336, 406,258])
    p.cut(shade,[420,216, 620,240, 638,318, 590,278, 528,270, 456,258])
    p.cut(pale,[548,284, 588,290, 620,330, 628,372, 604,356, 580,318])
    p.cut(mid,[428,310, 506,298, 590,308, 506,306])
    p.cut(mid,[420,338, 506,328, 606,336, 506,337])
    p.cut(mid,[396,520, 430,512, 448,538, 434,572, 410,560])
    p.cut(rouge,[562,516, 598,504, 626,516, 608,552, 580,550])
    p.cut(pale,[592,498, 624,482, 638,494, 626,512])
    p.cut(mid,[637,524, 612,558, 602,606, 598,652, 618,616, 636,540])

    // He doesn't speak, so the eyes and one corner of the mouth have to.
    p.cut(deep,[478,384, 428,382, 384,408, 390,430, 430,416, 470,430])
    p.cut(shade,[522,380, 572,378, 616,404, 610,430, 570,416, 530,430])
    p.cut(0xe2d8c6,[396,458, 432,440, 472,460, 438,473, 412,470])
    p.cut(0xfbf3e2,[604,458, 568,440, 528,460, 562,473, 588,470])
    p.pips(0x2f5b72,17,[434,456, 566,456])
    p.bulbs(ink,9,[434,457, 566,457])
    p.cut(white,[436,449, 447,452, 440,460])
    p.cut(white,[568,449, 579,452, 572,460])
    p.cut(ink,[386,468, 406,444, 432,433, 460,442, 478,464, 458,452, 432,443, 410,452])
    p.cut(ink,[614,468, 594,444, 568,433, 540,442, 522,464, 542,452, 568,443, 590,452])
    p.cut(shade,[404,468, 438,476, 470,464, 446,490, 416,486])
    p.cut(mid,[596,468, 562,476, 530,464, 554,490, 584,486])
    p.cut(shade,[618,466, 640,456, 624,473])
    p.cut(shade,[616,480, 638,482, 620,487])
    p.cut(0xd6ddd6,[480,392, 476,364, 428,364, 386,388, 368,422, 396,404, 428,390])
    p.cut(white,[520,388, 524,360, 572,358, 614,382, 632,416, 604,398, 572,384])
    p.cut(shade,[482,404, 494,450, 490,536, 498,560, 486,590, 456,582, 448,556, 470,520])
    p.cut(rouge,[496,548, 528,528, 550,554, 538,580, 504,588])
    p.cut(pale,[506,436, 518,500, 530,534, 516,546, 502,520])
    p.cut(ink,[466,580, 480,572, 494,582, 480,588])
    p.cut(ink,[510,584, 522,573, 538,576, 526,588])
    p.cut(shade,[546,544, 558,566, 542,586])
    p.cut(deep,[448,570, 422,606, 411,648, 424,680, 426,650, 434,612])
    p.cut(shade,[558,566, 586,600, 597,642, 584,676, 583,644, 574,610])
    p.cut(0xb4604b,[456,637, 490,625, 504,629, 524,622, 558,624, 504,640])
    p.cut(0xbb6650,[470,647, 504,651, 542,643, 526,665, 484,666])
    p.cut(ink,[438,642, 474,634, 504,638, 536,632, 572,620, 538,645, 504,651, 474,648])
    p.cut(deep,[570,612, 583,617, 574,630])
    p.cut(shade,[476,680, 506,673, 538,676, 506,688])
    p.cut(pale,[500,704, 528,697, 548,704, 526,718])

    // Hair parted with water, and the one tuft that won't be told.
    p.cut(white,[356,446, 340,392, 336,316, 352,246, 388,194, 430,168, 470,142, 536,126,
                 560,96, 580,132, 628,160, 660,214, 672,292, 666,380, 648,440, 646,360,
                 632,300, 596,262, 530,254, 462,240, 424,212, 398,256, 374,320, 362,384])
    p.cut(cool,[356,446, 340,392, 336,316, 352,246, 388,194, 430,168, 408,226, 380,296, 358,384])
    p.cut(scalp,[434,178, 510,190, 604,196, 512,200])
    p.cut(scalp,[440,206, 516,222, 616,238, 518,232])
    p.cut(scalp,[478,152, 556,158, 626,190, 556,168])
    p.cut(strand,[654,250, 660,320, 652,404, 648,322])
    p.cut(strand,[372,232, 352,300, 352,380, 362,304])
    p.cut(mid,[426,170, 433,214, 421,212])
    return p.sheet
}

private let winPlate=engraveWin()
private let keastPlate=engraveKeast()

extension Canvas {
    func winPrint(_ x:Float,_ y:Float,_ side:Float) {pullPenny(winPlate,x,y,side)}
    func keastPrint(_ x:Float,_ y:Float,_ side:Float) {pullPenny(keastPlate,x,y,side)}

    private func pullPenny(_ plate:[PennyStamp],_ x:Float,_ y:Float,_ side:Float) {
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
