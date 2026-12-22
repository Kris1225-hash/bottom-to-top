import Foundation
import simd

// The Aye Rights and Slipway 98.5, printed to sit beside Win and the sixteen on the
// cast sheet. Outlines are in thousandths of a tile, y down, listed back to front.
// Each plate is cut into triangles once and kept, so drawing it only scales and inks it.
// Senga, Rafferty and Donnie take their colours from the figures in rafferty.py, and
// whatever they wear on one side is on that side here.

private struct HallStamp {
    let a:V2
    let b:V2
    let c:V2
    let color:Int
}

private struct HallPress {
    // Turned fifteen degrees, the same as Win's coins.
    private static let six:[V2]=[
        V2(0.97,0.26),V2(0.26,0.97),V2(-0.71,0.71),
        V2(-0.97,-0.26),V2(-0.26,-0.97),V2(0.71,-0.71)
    ]
    var sheet:[HallStamp]=[]
    private var pivot=V2(0,0)
    private var axis=V2(1,0)
    private var slide:Float=0

    init(){sheet.reserveCapacity(400)}

    // Heads are drawn upright, then leaned about the chin. Plus is clockwise.
    mutating func lean(_ x:Float,_ y:Float,_ degrees:Float,_ shift:Float) {
        let a:Float=degrees*Float.pi/180
        pivot=V2(x,y)
        axis=V2(cos(a),sin(a))
        slide=shift
    }
    private func at(_ x:Float,_ y:Float)->V2 {
        let dx:Float=x-pivot.x
        let dy:Float=y-pivot.y
        let px:Float=dx*axis.x-dy*axis.y
        let py:Float=dx*axis.y+dy*axis.x
        let p:V2=V2(pivot.x+slide+px,pivot.y+py)
        return p*Float(0.001)
    }
    private mutating func ink(_ a:V2,_ b:V2,_ c:V2,_ color:Int) {
        // Trim angled lapels and loose brush tips to the edge of the card.
        let hi=V2(repeating:1)
        sheet.append(HallStamp(a:simd_clamp(a,.zero,hi),b:simd_clamp(b,.zero,hi),
                               c:simd_clamp(c,.zero,hi),color:color))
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
    mutating func oval(_ color:Int,_ o:[Int],_ n:Int,_ tilt:Float=0) {
        let turn:Float=tilt*Float.pi/180
        let c:Float=cos(turn)
        let s:Float=sin(turn)
        var ring:[V2]=[]
        ring.reserveCapacity(n)
        for i in 0..<n {
            let a:Float=(Float(i)+0.5)*2*Float.pi/Float(n)
            let ox:Float=Float(o[2])*cos(a)
            let oy:Float=Float(o[3])*sin(a)
            let x:Float=Float(o[0])+ox*c-oy*s
            let y:Float=Float(o[1])+ox*s+oy*c
            ring.append(at(x,y))
        }
        for i in 1..<(n-1) {ink(ring[0],ring[i],ring[i+1],color)}
    }

    // Small things come as a list of centres: four, two or one triangle each.
    mutating func pips(_ color:Int,_ radius:Float,_ centres:[Int]) {
        let r:Float=radius*0.001
        for i in stride(from:0,to:centres.count-1,by:2) {
            let o:V2=at(Float(centres[i]),Float(centres[i+1]))
            let first:V2=o+HallPress.six[0]*r
            for j in 1..<5 {
                let b:V2=o+HallPress.six[j]*r
                let c:V2=o+HallPress.six[j+1]*r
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
    // Herringbone, two triangles a fleck.
    mutating func chevrons(_ color:Int,_ centres:[Int]) {
        for i in stride(from:0,to:centres.count-1,by:2) {
            let x=centres[i],y=centres[i+1]
            cut(color,[x-22,y+11, x,y-11, x+22,y+11, x,y])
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
        ribbon(color,line,half)
    }
    // A curl, wound in from its rim: the same four numbers as an oval, then where it
    // starts in degrees, how many turns, how many steps and half the width.
    mutating func coil(_ color:Int,_ o:[Int],_ start:Float,_ turns:Float,_ steps:Int,_ wide:Float) {
        var line:[V2]=[]
        var half:[Float]=[]
        for i in 0...steps {
            let t:Float=Float(i)/Float(steps)
            let a:Float=(start+360*turns*t)*Float.pi/180
            let r:Float=1-0.85*t
            let x:Float=Float(o[0])+Float(o[2])*r*cos(a)
            let y:Float=Float(o[1])+Float(o[3])*r*sin(a)
            line.append(V2(x,y))
            half.append(i==0 || i==steps ? 0:wide)
        }
        ribbon(color,line,half)
    }
    private mutating func ribbon(_ color:Int,_ line:[V2],_ half:[Float]) {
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

// MARK: Senga Quinn

private func engraveSenga()->[HallStamp] {
    let hair=0x19161c,strand=0x6c6080
    let lit=0xc08254,skin=0x955c3e,mid=0x784630,shade=0x4f2b21,deep=0x2b1715
    let ivory=0xefe6d0,red=0xcb2b3b,plum=0x6e2f4e
    let steel=0xc9656b,slate=0x37465a
    var p=HallPress()

    // First light on the quay, which is when pigeons want feeding.
    p.cut(0xee9c86,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0xf7c3a0,[0,300, 1000,90, 1000,560, 0,760])
    p.cut(0xdb7b70,[0,760, 1000,560, 1000,1000, 0,1000])
    p.cut(steel,[0,364, 262,384, 262,400, 0,418])
    p.cut(steel,[98,286, 114,286, 128,372, 84,372])
    p.cut(steel,[58,410, 74,410, 60,930, 38,930])
    p.cut(steel,[138,404, 154,404, 178,900, 156,900])
    p.brush(steel,[66,480,5, 152,640,5])
    p.brush(steel,[106,290,4, 258,388,4])
    p.brush(steel,[106,290,4, 6,344,4])
    p.cut(0x8f4a5c,[806,150, 838,166, 872,142, 840,180])
    p.cut(0x8f4a5c,[896,226, 922,238, 950,218, 924,250])

    // The boiler suit, gone pale where the sun and the scaffolding have been at it.
    p.cut(0x2b50a6,[0,1000, 0,934, 110,884, 270,834, 400,786, 640,776, 800,826, 940,886, 1000,926, 1000,1000])
    p.cut(0x203d86,[590,1000, 640,776, 800,826, 940,886, 1000,926, 1000,1000])
    p.cut(0x5b7ec9,[110,884, 270,834, 360,801, 330,838, 246,864, 112,914])

    // One that didn't leave with the others. It has something to tell her.
    p.cut(0x93a5b8,[768,640, 760,700, 752,760, 770,824, 816,872, 880,896, 1000,908, 1000,786,
                    930,730, 876,678, 846,632, 800,600])
    p.cut(0x4e6079,[764,608, 778,574, 806,562, 836,578, 850,634, 876,678, 836,702, 762,692, 772,648])
    p.cut(0x3f9a86,[762,692, 836,702, 876,678, 892,694, 842,732, 756,728])
    p.cut(0xbccad6,[846,762, 900,738, 1000,806, 1000,880, 930,868, 870,832])
    p.cut(slate,[908,744, 930,758, 912,858, 888,846])
    p.cut(slate,[956,776, 978,790, 966,874, 944,870])
    p.cut(hair,[768,600, 736,618, 734,630, 770,624])
    p.cut(ivory,[770,597, 752,605, 769,612])
    p.pips(0xf39a3d,12,[802,602])
    p.specks(hair,6,[801,602])

    // Neck, shirt and lapels, with the badges on her right.
    p.cut(skin,[376,596, 640,640, 622,760, 646,838, 570,964, 492,952, 412,850, 428,770, 410,690])
    p.cut(deep,[400,640, 640,640, 622,760, 646,838, 570,964, 544,884, 500,808, 436,764])
    p.cut(0xcfcbb9,[470,964, 606,960, 566,1000, 500,1000])
    p.cut(0x23428c,[388,800, 326,824, 284,906, 354,920, 336,952, 424,1000, 500,1000, 470,966, 372,882])
    p.cut(0x182f69,[670,792, 732,822, 790,918, 668,1000, 566,1000, 606,962, 708,878])
    p.cut(0xece8d8,[422,764, 388,800, 372,882, 470,966, 502,952, 454,870])
    p.cut(0xb4b1a6,[628,756, 670,792, 708,878, 606,962, 566,964, 616,868])
    p.pips(0xd8404a,17,[338,864])
    p.pips(ivory,13,[312,898])
    p.pips(0x2f8c86,14,[380,918])

    // Two of the three rolls, and hair pulled up tight enough to hold an opinion.
    p.lean(518,742,-4.5,18)
    p.cut(hair,[392,150, 290,148, 254,172, 238,232, 254,292, 290,316, 392,330])
    p.cut(hair,[292,250, 480,236, 480,420, 384,560, 332,612, 290,520, 280,400])
    p.cut(hair,[470,236, 690,214, 702,284, 692,352, 672,432, 560,430])
    p.oval(hair,[300,566,47,64],8)
    p.coil(strand,[290,232,38,64],-90,1,5,4)
    p.coil(strand,[300,566,32,45],-90,0.8,4,4)
    p.cut(mid,[364,440, 338,428, 324,446, 328,490, 342,530, 362,544])
    p.cut(deep,[354,452, 337,447, 337,482, 349,510])

    // Turned a little to our right, with the light coming from the left.
    p.cut(skin,[388,296, 364,368, 350,452, 354,540, 376,612, 416,674, 466,724, 518,742, 568,728, 614,676,
                648,606, 668,548, 658,492, 670,432, 658,350, 628,288, 560,250, 470,248, 420,264])
    p.cut(shade,[628,288, 658,350, 670,432, 658,492, 668,548, 648,606, 614,676, 568,728, 518,742, 500,736,
                 560,690, 598,620, 596,572, 638,508, 634,440, 640,400, 616,330])
    p.cut(mid,[360,556, 400,566, 440,596, 428,640, 444,694, 416,674, 376,612])
    p.cut(mid,[388,296, 364,368, 350,452, 372,420, 380,360, 404,300])
    p.cut(lit,[418,296, 470,268, 550,270, 590,300, 556,326, 470,322, 424,334])
    p.cut(lit,[372,508, 410,500, 464,514, 478,538, 440,558, 396,550])
    p.cut(shade,[524,430, 542,506, 560,540, 584,556, 584,578, 560,594, 520,598, 490,584, 506,576, 530,584,
                 552,572, 538,530])
    p.cut(lit,[512,436, 524,446, 536,520, 548,552, 534,562, 518,532])
    p.cut(deep,[498,583, 514,575, 524,586])
    p.cut(deep,[550,586, 562,576, 574,582])
    p.brush(shade,[492,548,0, 481,566,4, 492,584,0])

    // Plum lids, and the eyebrow that does most of the talking.
    p.cut(plum,[382,434, 404,408, 440,398, 472,410, 490,446, 446,430])
    p.cut(plum,[544,444, 554,416, 586,401, 618,407, 644,432, 596,431])
    p.cut(ivory,[392,455, 412,441, 444,437, 470,446, 486,464, 456,474, 418,474])
    p.cut(0xd6cab4,[552,465, 566,447, 594,439, 620,446, 634,459, 612,473, 576,474])
    p.pips(hair,19,[434,456, 582,457])
    p.cut(0x7a4526,[420,460, 448,460, 441,472, 427,472])
    p.cut(0x7a4526,[569,461, 595,461, 589,472, 575,472])
    p.cut(ivory,[440,445, 450,449, 442,455])
    p.cut(ivory,[588,446, 598,450, 590,456])
    p.cut(hair,[366,430, 392,436, 416,428, 446,424, 474,434, 494,466, 470,449, 444,441, 416,445, 396,457, 382,456])
    p.cut(hair,[544,468, 558,440, 590,425, 620,429, 658,434, 640,456, 622,450, 594,443, 568,451])
    p.brush(deep,[394,462,0, 438,479,3, 488,467,0])
    p.brush(deep,[552,469,0, 596,479,3, 636,462,0])
    p.cut(hair,[492,404, 490,382, 454,352, 414,336, 378,358, 356,398, 386,374, 416,356, 454,376])
    p.cut(hair,[546,402, 550,382, 590,370, 632,376, 668,408, 630,393, 590,389])
    p.cut(shade,[376,468, 354,464, 355,470])
    p.cut(shade,[380,478, 358,486, 361,491])

    // The side the joke comes out of.
    p.cut(0x8f1728,[448,622, 482,620, 510,609, 525,615, 542,610, 572,624, 602,643, 560,648, 524,646, 484,641])
    p.cut(red,[458,630, 484,641, 524,646, 560,648, 594,646, 572,672, 530,684, 490,674])
    p.brush(hair,[436,612,0, 462,630,4, 524,646,4, 566,647,3, 608,642,0])
    p.cut(0xf07a7a,[494,655, 530,659, 522,668, 500,664])
    p.brush(shade,[446,590,0, 428,616,5, 434,652,0])
    p.brush(shade,[496,693,0, 532,700,7, 568,690,0])
    p.cut(lit,[492,710, 526,718, 548,710, 526,733])
    p.specks(shade,5,[500,520, 456,526, 430,508, 408,530, 566,518, 606,520])

    p.pips(ivory,12,[342,562])
    p.gems(0xd8404a,15,31,[342,608])
    p.cut(0xf39a8e,[336,596, 343,592, 340,608])
    p.gems(0xa9293a,10,26,[676,606])

    // The big one, wound over the brow. One strand has gone grey and she's left it.
    p.cut(hair,[392,40, 480,24, 580,26, 660,52, 706,98, 716,156, 690,214, 640,246, 540,258, 440,254,
                380,240, 342,196, 330,140, 344,84])
    p.cut(hair,[424,250, 448,250, 436,290])
    p.cut(hair,[590,256, 614,262, 604,298])
    p.cut(0x3c3446,[474,46, 590,44, 664,74, 690,108, 600,70, 480,66])
    p.coil(strand,[392,141,54,90],-90,1.5,10,5)
    p.brush(0xb9b2ae,[548,30,0, 590,92,4, 594,182,5, 556,254,0])
    p.brush(strand,[606,38,0, 650,140,5, 612,248,0])
    p.brush(strand,[656,60,0, 690,146,4, 656,232,0])
    p.pips(0xd8404a,21,[486,124])
    p.pips(0x2f8c86,16,[524,76])
    p.pips(ivory,17,[474,186])
    return p.sheet
}

// MARK: Mrs Rafferty

private func engraveRafferty()->[HallStamp] {
    let gold=0xd9a441,blaze=0xf7d98a,bronze=0xa8732b,stand=0x0f3036
    let silver=0xefe9dd,cool=0xb9b4b6,lap=0x857e8a,copper=0xcf7238,rust=0x94451f
    let skin=0xf2c8ab,mid=0xd58f73,shade=0xb9705a,deep=0x5f2a28,pale=0xffe6cf
    let canary=0xf6cb3c,tangerine=0xe2722b,velvet=0x6e1f35
    let frame=0x2f62b8,teal=0x3e938c,powder=0x86afc9
    var p=HallPress()

    // The hall lights through the smoke, and a cymbal at either hand.
    p.cut(0x184b4e,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x23696a,[560,0, 1000,0, 1000,300, 0,900, 0,640])
    p.cut(stand,[131,396, 139,396, 139,920, 131,920])
    p.cut(stand,[864,318, 872,318, 872,920, 864,920])
    p.oval(gold,[134,396,126,44],8,16)
    p.oval(gold,[868,318,126,40],8,-14)
    p.cut(blaze,[134,396, 41,347, 85,345])
    p.cut(blaze,[134,396, 227,445, 183,447])
    p.cut(blaze,[868,318, 920,271, 963,274])
    p.cut(blaze,[868,318, 816,365, 773,362])
    p.oval(bronze,[134,390,27,16],6,16)
    p.oval(bronze,[868,312,27,15],6,-14)

    // The 1966 print off a roll from the market, and the velvet waistcoat over it.
    p.cut(0xf0c02f,[0,1000, 0,944, 70,884, 200,840, 380,800, 630,800, 810,840, 936,884, 1000,942, 1000,1000])
    p.gems(tangerine,26,28,[120,908, 186,962, 880,908, 814,962])
    p.gems(0xf6eac8,22,24,[62,956, 938,956])
    p.cut(velvet,[222,1000, 214,905, 244,828, 336,806, 352,880, 436,1000])
    p.cut(0x8a2c47,[788,1000, 798,905, 768,828, 676,806, 660,880, 574,1000])
    p.brush(0x9a3a56,[262,850,0, 248,920,7, 262,996,0])
    p.brush(0xc25f7c,[752,846,0, 742,920,9, 754,996,0])
    p.cut(mid,[418,700, 592,700, 598,806, 620,862, 505,930, 392,862, 412,806])
    p.cut(skin,[548,806, 598,792, 620,862, 528,916])
    p.cut(deep,[414,740, 596,740, 598,792, 505,820, 412,784])
    p.cut(0xd9a326,[410,806, 368,832, 342,1000, 416,1000, 500,908, 436,866])
    p.cut(0xbf5a22,[404,838, 380,852, 362,976, 404,974, 472,904, 428,880])
    p.cut(canary,[600,806, 642,832, 668,1000, 594,1000, 510,908, 574,866])
    p.cut(tangerine,[606,838, 630,852, 648,976, 606,974, 538,904, 582,880])
    p.cut(0xc98f1f,[505,908, 416,1000, 594,1000])
    p.pips(teal,23,[505,914])
    p.cut(0xa8e0d4,[498,900, 512,903, 503,912])

    // Set on a Friday and not touched since. The copper's still in the winding.
    p.lean(505,772,3,-10)
    p.cut(lap,[350,440, 338,580, 380,660, 632,660, 672,580, 660,440])
    p.cut(silver,[332,470, 304,404, 292,330, 302,252, 336,172, 396,100, 470,54, 540,50, 612,92, 672,168,
                  706,254, 718,330, 706,404, 678,470])
    p.cut(cool,[332,470, 304,404, 292,330, 302,252, 336,172, 396,100, 470,54, 428,130, 390,220, 374,320, 384,450])
    p.cut(copper,[297,366, 373,337, 505,300, 634,264, 700,238, 684,198, 634,222, 505,260, 373,297, 294,322])
    p.cut(copper,[317,217, 400,188, 505,146, 612,92, 540,50, 490,98, 400,142, 344,162])
    p.cut(copper,[600,440, 690,408, 711,376, 717,338, 690,362, 600,396])
    p.brush(lap,[298,370,0, 373,344,5, 505,307,6, 634,271,5, 699,243,0])
    p.brush(lap,[319,221,0, 400,195,5, 505,153,5, 606,98,0])
    p.brush(cool,[400,250,0, 520,206,3, 668,176,0])
    p.brush(cool,[566,332,0, 640,310,3, 714,296,0])

    // A pencil for the raffle, and somebody's half.
    p.cut(0xf2a6b4,[566,178, 624,160, 640,208, 582,226])
    p.cut(0xe9b23a,[650,156, 656,171, 392,262, 386,246])
    p.cut(0xe6cfa4,[386,246, 392,262, 360,266])
    p.cut(deep,[369,257, 371,264, 360,266])
    p.cut(0xe58a8a,[650,156, 656,171, 678,164, 671,149])

    p.cut(skin,[366,404, 352,480, 354,560, 368,630, 392,690, 440,744, 505,772, 570,744, 618,690, 642,630,
                656,560, 658,480, 644,404, 580,380, 430,380])
    p.cut(mid,[366,404, 352,480, 354,560, 368,630, 392,690, 440,744, 505,772, 478,742, 430,700, 406,640,
               396,580, 384,500, 396,430])
    p.cut(0xd2745f,[378,600, 404,582, 446,592, 448,622, 416,642, 386,634])
    p.cut(0xf09a80,[564,592, 606,580, 640,596, 628,636, 594,644, 562,622])
    p.cut(pale,[588,584, 628,578, 644,592, 614,596])

    // The front wave, combed over a finger, and a set curl by each ear.
    p.cut(0xfbf6ea,[350,470, 384,420, 440,400, 505,408, 570,398, 630,422, 664,470, 690,420, 660,346, 580,298,
                    470,290, 376,336, 324,420])
    p.cut(copper,[474,404, 505,408, 488,350, 446,300, 452,352])
    p.cut(copper,[600,410, 630,422, 612,364, 578,304, 580,356])
    p.brush(lap,[440,402,0, 428,350,4, 392,326,0])
    p.brush(lap,[505,408,0, 488,350,5, 446,300,0])
    p.brush(lap,[570,400,0, 552,348,5, 512,294,0])
    p.brush(lap,[630,422,0, 612,364,5, 578,304,0])
    p.pips(rust,24,[334,530])
    p.pips(cool,25,[682,534])
    p.oval(copper,[340,476,31,33],8)
    p.oval(silver,[674,478,32,34],8)
    p.brush(rust,[324,472,0, 344,462,5, 350,486,0])
    p.brush(lap,[690,472,0, 670,464,5, 662,488,0])

    // Blue ovals, turned up at the corners, and powder blue behind them.
    p.brush(frame,[378,516,5, 348,508,4])
    p.brush(frame,[632,516,5, 664,508,4])
    p.oval(frame,[434,531,60,45],10,8)
    p.oval(frame,[576,531,60,45],10,-8)
    p.oval(0xe0a488,[434,531,50,34],8,8)
    p.oval(0xfde2cb,[576,531,50,34],8,-8)
    p.brush(0xe3b650,[488,528,5, 522,528,5])
    p.brush(0x7fb0f0,[548,497,0, 586,488,4, 622,500,0])
    p.cut(powder,[399,526, 414,507, 440,502, 464,510, 476,532, 440,517])
    p.cut(powder,[611,526, 596,507, 570,502, 546,510, 534,532, 570,517])
    p.cut(0xf1ebdd,[401,533, 416,520, 440,516, 462,522, 474,537, 446,546, 414,544])
    p.cut(0xfbf6ea,[609,533, 594,520, 570,516, 548,522, 536,537, 564,546, 596,544])
    p.pips(0x4f8068,15,[441,532, 575,532])
    p.specks(deep,9,[441,533, 575,533])
    p.cut(0xffffff,[445,523, 453,526, 447,531])
    p.cut(0xffffff,[579,523, 587,526, 581,531])
    p.cut(deep,[395,526, 414,508, 440,503, 466,512, 480,541, 462,525, 440,519, 416,523, 403,536])
    p.cut(deep,[615,526, 596,508, 570,503, 544,512, 530,541, 548,525, 570,519, 594,523, 607,536])
    p.brush(0xb5602c,[382,486,0, 412,468,6, 450,464,6, 486,476,3])
    p.brush(0xb5602c,[526,470,3, 562,444,6, 604,444,6, 634,470,0])

    p.cut(shade,[497,540, 488,576, 472,600, 478,616, 498,624, 514,620, 502,608, 499,572])
    p.cut(pale,[507,560, 517,590, 519,604, 508,606])
    p.cut(deep,[484,614, 496,608, 502,618])
    p.cut(deep,[511,618, 520,608, 530,613])
    p.brush(shade,[531,590,0, 538,604,3, 529,618,0])
    p.brush(shade,[468,620,0, 440,648,4, 430,692,0])
    p.brush(shade,[542,618,0, 571,646,4, 583,686,0])

    // Shut, and going up at one side. She knows something and she'll not say what.
    p.cut(0xa23a31,[452,668, 480,665, 498,658, 507,662, 517,657, 540,661, 568,656, 540,677, 507,684, 476,681])
    p.cut(0xd25b45,[460,674, 476,681, 507,684, 540,677, 562,663, 546,693, 510,705, 476,698])
    p.brush(deep,[442,660,0, 464,674,3, 507,683,3, 546,674,3, 578,648,0])
    p.cut(0xf4a08a,[494,691, 524,688, 518,695, 500,697])
    p.brush(shade,[434,648,0, 428,668,3, 438,688,0])
    p.brush(shade,[587,636,0, 594,658,3, 585,682,0])
    p.brush(shade,[480,718,0, 508,724,5, 538,716,0])
    p.specks(0xc9855f,5,[472,586, 536,584, 552,600, 600,606, 618,614, 420,606])

    p.pips(canary,11,[328,572, 687,576])
    p.gems(teal,13,27,[328,612, 687,616])
    return p.sheet
}

// MARK: Donnie

private func engraveDonnie()->[HallStamp] {
    let hair=0x2b272d,gloss=0x4d4756,steel=0x7b7580,ash=0xc4bdb3
    let skin=0xb67f58,lit=0xcb9267,pale=0xe6b586,mid=0x955f42,shade=0x71452f,deep=0x3a2420
    let rust=0xa6574a,slate=0x4a5a63,thread=0xdccfa4
    let gold=0xe2a93f,blaze=0xfce3a0,bronze=0x935c27
    let red=0xd8404a,silver=0xa9c3d0,back=0x355a83
    var p=HallPress()

    // A curtain, a spotlight, and a joke that's off the edge before he gets to the end of it.
    p.cut(0x5f4797,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x4b3680,[76,0, 128,0, 104,1000, 40,1000])
    p.cut(0x4b3680,[932,0, 968,0, 1000,620, 1000,1000, 956,1000])
    p.oval(0x9b83d6,[600,410,344,344],12)
    p.cut(0xf1ecf8,[0,58, 296,52, 334,84, 336,282, 308,318, 276,324, 284,420, 312,552, 228,440, 188,330, 0,338])
    p.brush(red,[138,158,6, 158,108,6, 224,92,6, 336,128,6])
    p.cut(back,[138,152, 184,124, 192,162])
    p.cut(silver,[42,198, 88,160, 156,148, 214,166, 244,184, 292,144, 276,192, 298,238, 244,206, 208,228, 148,242, 88,232])
    p.cut(back,[42,198, 88,160, 156,148, 214,166, 244,184, 292,144, 276,192, 244,194, 200,184, 148,180, 92,188])
    p.cut(red,[128,152, 150,148, 148,242, 126,240])
    p.brush(back,[106,170,0, 116,200,4, 102,228,0])
    p.gems(0xfff8e6,13,13,[80,198])
    p.gems(deep,6,7,[77,198])

    // Plaid that's been washed since 1984, a polo neck, and the tin daffodil.
    p.cut(0x7b8d85,[0,1000, 0,952, 70,902, 200,862, 330,830, 424,812, 656,812, 760,830, 890,862, 1000,902, 1000,1000])
    p.cut(0x586a64,[0,1000, 0,952, 70,902, 200,862, 300,837, 250,1000])
    p.cut(rust,[34,1000, 62,906, 100,893, 82,1000])
    p.cut(rust,[196,1000, 222,857, 262,847, 246,1000])
    p.cut(rust,[930,1000, 912,869, 950,883, 974,1000])
    p.cut(rust,[784,1000, 770,832, 812,842, 832,1000])
    p.cut(slate,[0,976, 306,874, 308,894, 0,996])
    p.cut(slate,[1000,946, 770,866, 772,886, 1000,966])
    p.gems(thread,13,13,[66,964, 234,908, 940,935, 796,885])
    p.cut(0x22252a,[404,748, 420,812, 436,900, 500,1000, 562,1000, 642,896, 660,806, 680,744])
    p.brush(0x4a515e,[430,836,0, 490,874,5, 570,878,5, 650,832,0])
    p.cut(0x4c5d57,[424,800, 352,830, 300,926, 356,940, 372,1000, 500,1000, 440,900])
    p.cut(0x97a99d,[656,800, 730,828, 786,924, 730,940, 714,1000, 562,1000, 640,898])
    p.cut(0xf7cb38,[364,836, 407,911, 321,911])
    p.cut(0xdfa71f,[364,936, 321,861, 407,861])
    p.pips(0xe2872b,17,[364,886])
    p.gems(0x8f4a17,7,8,[366,888])

    // A square head, cropped, and grey where his glasses used to go.
    p.lean(540,778,5,0)
    p.cut(hair,[352,470, 332,400, 334,312, 356,226, 412,160, 496,128, 588,128, 668,158, 722,224, 746,310, 748,400, 728,470])
    p.cut(gloss,[588,128, 668,158, 722,224, 742,292, 704,240, 650,188, 590,162])
    p.cut(shade,[356,440, 326,424, 302,440, 300,494, 320,544, 356,562])
    p.cut(deep,[344,452, 320,446, 318,494, 336,522])
    p.cut(skin,[724,440, 754,424, 778,440, 780,494, 760,544, 724,562])
    p.cut(shade,[740,452, 762,446, 764,492, 746,520])
    p.cut(skin,[358,330, 346,420, 344,500, 352,590, 376,680, 428,746, 496,778, 584,778, 652,746, 704,680, 728,590,
                736,500, 734,420, 722,330, 700,282, 650,238, 596,254, 540,266, 484,254, 430,238, 380,282])
    p.cut(shade,[430,238, 380,282, 358,330, 346,420, 344,500, 352,590, 376,680, 428,746, 496,778, 548,778, 500,744,
                 448,700, 420,630, 398,570, 424,506, 404,436, 414,350, 446,290])
    p.cut(mid,[704,680, 652,746, 584,778, 556,778, 620,742, 668,690])
    p.cut(steel,[380,282, 358,330, 350,410, 350,452, 334,420, 334,330, 356,262])
    p.cut(ash,[700,282, 722,330, 730,410, 730,452, 746,420, 746,330, 724,262])
    p.cut(mid,[356,524, 396,504, 434,524, 430,566, 394,590, 362,574])
    p.cut(lit,[628,500, 676,482, 730,500, 726,562, 692,592, 650,560])
    p.cut(pale,[654,494, 702,476, 732,492, 708,510])
    p.cut(lit,[566,288, 640,262, 692,304, 706,376, 660,344, 600,328])
    p.brush(shade,[452,320,0, 500,302,4, 540,308,4, 580,302,4, 634,318,0])

    // This time they'll let him finish.
    p.cut(deep,[390,438, 414,408, 454,396, 494,412, 512,448, 460,430])
    p.cut(shade,[690,438, 666,408, 626,396, 586,412, 568,448, 620,430])
    p.cut(0xd9cdb8,[406,452, 426,434, 454,427, 484,436, 502,458, 466,471, 428,469])
    p.cut(0xf8eeda,[674,452, 654,434, 626,427, 596,436, 578,458, 614,471, 652,469])
    p.pips(0x2e2018,19,[456,448, 624,448])
    p.cut(0x80502c,[443,456, 469,456, 463,466, 449,466])
    p.cut(0x80502c,[611,456, 637,456, 631,466, 617,466])
    p.cut(0xffffff,[462,437, 471,440, 464,446])
    p.cut(0xffffff,[630,437, 639,440, 632,446])
    p.cut(hair,[394,458, 418,430, 454,418, 490,430, 512,464, 484,442, 454,431, 426,439])
    p.cut(hair,[686,458, 662,430, 626,418, 590,430, 568,464, 596,442, 626,431, 654,439])
    p.brush(deep,[412,468,0, 454,480,3, 500,464,0])
    p.brush(shade,[668,468,0, 626,480,3, 580,464,0])
    p.brush(shade,[664,492,0, 624,506,4, 580,492,0])
    p.cut(hair,[382,412, 400,386, 450,362, 502,340, 516,362, 468,384, 420,404, 394,422])
    p.cut(hair,[698,412, 680,386, 630,362, 578,340, 564,362, 612,384, 660,404, 686,422])

    // The mouth, then the moustache, which gets everywhere a second before he does.
    p.cut(0x35131a,[474,650, 606,650, 612,676, 590,706, 540,718, 490,706, 468,676])
    p.cut(0xf8eeda,[494,640, 586,640, 582,664, 540,668, 498,664])
    p.cut(0xb7544f,[504,704, 540,686, 576,704, 540,718])
    p.cut(0x9c5446,[468,676, 490,706, 540,718, 590,706, 612,676, 598,722, 540,738, 482,722])
    p.cut(ash,[524,742, 556,742, 550,763, 540,770, 530,763])
    p.brush(deep,[474,546,0, 432,566,5, 398,606,0])
    p.brush(shade,[606,546,0, 648,566,5, 682,606,0])
    p.cut(hair,[540,592, 506,580, 462,582, 424,602, 396,632, 376,638, 356,622, 340,588, 330,622, 342,660, 374,684,
                412,684, 448,668, 484,648, 520,640, 540,644, 560,640, 596,648, 632,668, 668,684, 706,684, 738,660,
                750,622, 740,588, 724,622, 704,638, 684,632, 656,602, 618,582, 574,580])
    p.brush(steel,[506,592,0, 452,616,5, 404,664,0])
    p.brush(steel,[526,622,0, 474,640,4, 428,676,0])
    p.brush(steel,[344,606,0, 351,646,4, 384,676,0])
    p.brush(ash,[574,592,0, 628,616,5, 676,664,0])
    p.brush(ash,[554,622,0, 606,640,4, 652,676,0])
    p.brush(ash,[736,606,0, 729,646,4, 696,676,0])
    p.cut(skin,[488,548, 540,520, 594,548, 602,574, 584,594, 540,602, 498,594, 480,574])
    p.cut(shade,[522,424, 510,490, 490,536, 480,574, 498,594, 540,602, 556,600, 534,580, 524,540, 530,476])
    p.cut(pale,[544,432, 558,490, 570,536, 552,552, 536,526, 538,474])
    p.cut(shade,[588,546, 602,574, 584,594, 572,592, 586,572])
    p.cut(deep,[498,590, 516,580, 530,595])
    p.cut(deep,[552,596, 564,583, 582,590])

    // The horn, which does get to finish.
    p.lean(0,0,0,0)
    p.cut(gold,[788,700, 834,736, 856,786, 864,846, 868,1000, 908,1000, 906,842, 914,774, 936,706, 984,642])
    p.cut(bronze,[788,700, 834,736, 856,786, 864,846, 868,1000, 882,1000, 876,800, 852,722])
    p.brush(blaze,[944,690,0, 914,754,5, 898,840,5, 896,1000,4])
    p.oval(0xf3c766,[886,668,104,38],10,-16)
    p.oval(0x6b3f1c,[888,669,86,25],8,-16)
    return p.sheet
}

// MARK: Dot

private func engraveDot()->[HallStamp] {
    let dark=0x162a54,wood=0x372a5c,ember=0xffb43c
    let skin=0xeab083,lit=0xfbd19a,pale=0xffe8ba,mid=0xcd8766,shade=0x8b5872,deep=0x40264a
    let frost=0xf4f0e6,slate=0x52608f,seam=0x3d4878
    let red=0xcf3a36,wine=0x8a2342,shell=0xf2d9a2,moon=0x86a6dc
    var p=HallPress()

    // Four in the morning on the Dancing Belle. One lamp down here, and one light up there.
    p.cut(0x284c8a,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x4470ad,[0,452, 1000,420, 1000,660, 0,660])
    p.cut(dark,[700,660, 700,608, 760,608, 760,582, 818,582, 818,612, 1000,612, 1000,660])
    p.cut(dark,[830,252, 872,252, 884,660, 818,660])
    p.cut(dark,[844,150, 858,150, 860,252, 842,252])
    p.cut(dark,[704,222, 1000,222, 1000,248, 704,248])
    p.brush(dark,[851,158,4, 1000,218,4])
    p.brush(dark,[851,158,4, 706,226,4])
    p.pips(0x6a6f93,46,[806,272])
    p.cut(dark,[784,248, 828,248, 828,298, 784,298])
    p.pips(ember,19,[806,272])
    p.gems(0xfff3c4,9,10,[806,272])
    p.cut(wood,[172,0, 206,0, 206,650, 172,650])
    p.cut(wood,[0,650, 1000,650, 1000,1000, 0,1000])
    p.cut(0x6e4763,[0,664, 340,664, 220,1000, 0,1000])
    p.cut(0x8a5e6c,[0,646, 1000,646, 1000,664, 0,664])

    // Mustard cardigan, and the scarf she's named after, or the other way about.
    p.cut(0xdb9c2e,[0,1000, 0,962, 100,904, 240,862, 380,838, 690,838, 800,866, 920,908, 1000,956, 1000,1000])
    p.cut(0x8c5a35,[640,1000, 700,840, 800,866, 920,908, 1000,956, 1000,1000])
    p.cut(0xf2bd52,[380,846, 330,866, 428,1000, 500,1000])
    p.cut(0xa9702c,[690,842, 738,868, 640,1000, 560,1000])
    p.cut(red,[400,686, 366,748, 354,812, 376,876, 440,926, 524,940, 610,922, 674,868, 696,806, 704,748, 688,690])
    p.cut(wine,[560,932, 610,922, 674,868, 696,806, 704,748, 688,690, 660,740, 640,820, 600,884])
    p.brush(wine,[368,770,0, 430,846,6, 520,878,6, 604,850,0])
    p.cut(red,[650,916, 694,906, 752,1000, 676,1000])
    p.cut(wine,[688,892, 764,926, 806,984, 716,938])
    p.cut(0xe5574c,[630,876, 680,862, 708,900, 664,934, 630,916])
    p.pips(0xfff0d0,13,[396,746, 384,810, 424,870, 474,832, 512,908, 566,860])
    p.pips(0xdcb4b0,13,[656,806, 680,742])

    // Headphones with one ear off, in case anybody rings.
    p.lean(520,772,-5,26)
    p.oval(shell,[282,452,44,84],10)
    p.oval(0x7b3b3a,[310,454,28,72],8)
    p.cut(skin,[358,444, 328,432, 308,450, 306,504, 324,552, 358,568])
    p.cut(mid,[344,458, 326,454, 322,500, 338,528])
    p.cut(0xb87468,[436,722, 474,782, 540,806, 604,786, 640,716])
    p.cut(skin,[388,262, 360,340, 346,430, 342,510, 354,580, 376,648, 418,712, 474,756, 532,770, 584,752, 630,704,
                658,636, 674,556, 678,470, 672,376, 650,290, 596,236, 480,228])
    p.cut(shade,[650,290, 672,376, 678,470, 674,556, 658,636, 630,704, 584,752, 532,770, 508,766, 566,724, 604,660,
                 602,606, 644,530, 640,450, 650,396, 628,316])
    p.cut(moon,[674,556, 658,636, 630,704, 598,740, 592,732, 621,698, 648,632, 664,554])
    p.cut(0xea9068,[366,548, 402,528, 446,540, 456,570, 424,596, 384,590])
    p.cut(pale,[378,520, 416,508, 452,518, 420,532])
    p.cut(lit,[408,300, 474,256, 556,256, 590,306, 500,330, 416,352])
    p.cut(lit,[500,716, 542,712, 556,730, 530,752, 502,742])

    // She's looking at the light on the crane. It's in both her eyes.
    p.cut(0xfff6e2,[386,464, 408,440, 438,428, 468,440, 488,468, 456,478, 416,478])
    p.cut(0xcfc6dc,[650,460, 632,438, 606,428, 576,438, 560,466, 588,477, 626,476])
    p.pips(0x2a2f55,18,[451,446, 613,445])
    p.cut(0x5f8bbb,[439,453, 465,453, 458,464, 445,464])
    p.cut(0x5f8bbb,[601,452, 626,452, 619,463, 607,463])
    p.cut(ember,[455,434, 465,438, 458,445])
    p.cut(ember,[617,433, 627,437, 620,444])
    p.cut(deep,[380,470, 406,434, 438,420, 470,432, 494,474, 466,448, 438,435, 410,445])
    p.cut(deep,[656,466, 634,431, 606,420, 574,431, 554,472, 578,446, 606,434, 630,443])
    p.brush(mid,[386,438,0, 436,404,4, 490,440,0])
    p.brush(deep,[654,436,0, 606,404,4, 558,440,0])
    p.brush(shade,[396,482,0, 440,490,3, 484,475,0])
    p.brush(deep,[564,475,0, 606,488,3, 646,473,0])
    p.cut(0x63587c,[368,404, 408,372, 452,366, 498,386, 452,381, 410,389])
    p.cut(0x4a4470,[556,384, 600,362, 638,367, 670,396, 636,382, 600,377])
    p.cut(shade,[380,474, 354,464, 355,470])
    p.cut(shade,[382,484, 356,486, 359,492])

    p.cut(shade,[534,436, 548,500, 566,548, 588,572, 582,596, 556,606, 524,608, 496,596, 512,590, 538,592, 552,578,
                 544,540, 532,500])
    p.cut(pale,[516,440, 528,452, 540,520, 550,560, 534,570, 518,536])
    p.cut(deep,[502,595, 518,586, 530,598])
    p.cut(deep,[556,599, 568,588, 582,594])
    p.brush(mid,[492,562,0, 482,580,4, 494,598,0])

    // Twenty-six years of being heard without raising it.
    p.cut(0x4c1a2c,[462,646, 500,650, 528,654, 560,649, 592,640, 566,664, 530,670, 496,664])
    p.cut(0xfff0dc,[496,650, 528,654, 562,649, 555,658, 528,661, 499,658])
    p.cut(0xb23b3c,[454,645, 490,635, 514,629, 528,634, 544,628, 568,631, 600,634, 562,649, 528,654, 494,650])
    p.cut(0xd9604f,[466,650, 496,664, 530,670, 566,664, 590,645, 570,682, 530,692, 490,684])
    p.cut(0xffb08c,[500,674, 528,678, 522,685, 504,682])
    p.brush(mid,[470,586,0, 434,624,5, 430,670,0])
    p.brush(deep,[600,588,0, 622,620,4, 616,662,0])
    p.brush(mid,[402,668,0, 422,706,5, 462,738,0])

    p.cut(0x8e9fbe,[358,456, 330,430, 314,370, 314,292, 338,214, 388,150, 460,112, 540,104, 620,124, 676,176, 702,250,
                    708,334, 702,410, 686,446, 676,384, 648,284, 568,246, 490,248, 412,292, 378,376])
    p.cut(0xf1dfba,[314,370, 314,292, 338,214, 388,150, 460,112, 448,176, 402,222, 378,290, 378,376, 358,456, 330,430])
    p.cut(0xccd3df,[490,248, 568,246, 566,190, 520,140, 460,112, 448,176, 460,214])
    p.cut(frost,[568,246, 610,264, 612,200, 580,136, 540,104, 520,140, 566,190])
    p.cut(slate,[648,284, 676,384, 686,446, 702,410, 708,334, 702,250, 676,176, 656,220])
    p.brush(seam,[490,248,0, 456,200,5, 462,118,0])
    p.brush(seam,[568,246,0, 556,186,5, 514,122,0])
    p.brush(seam,[614,264,0, 614,196,5, 576,122,0])
    p.brush(0xb09a86,[398,298,0, 380,240,4, 400,164,0])

    p.brush(0xdcc08a,[294,384,12, 300,290,12, 340,192,12, 420,124,12, 520,100,12, 618,114,12, 690,170,12, 716,262,12, 724,384,12])
    p.brush(0xfff2c8,[302,284,0, 344,188,4, 424,119,4, 520,95,0])
    p.oval(0x4b2438,[694,464,28,78],8)
    p.oval(0xb89a74,[722,464,36,84],8)
    p.brush(moon,[744,400,0, 757,464,4, 744,528,0])

    // The microphone came out of the bus station with her.
    p.lean(0,0,0,0)
    p.brush(0x7f8da6,[196,826,10, 176,900,10, 178,1000,10])
    p.oval(0xaab8c8,[236,748,60,92],10,28)
    p.brush(dark,[220,685,6, 297,726,6])
    p.brush(dark,[198,710,6, 289,758,6])
    p.brush(dark,[183,738,6, 274,787,6])
    p.brush(dark,[175,770,6, 252,811,6])
    p.brush(0xffe0a0,[214,684,0, 184,722,6, 172,766,0])
    return p.sheet
}

// MARK: Shug

private func engraveShug()->[HallStamp] {
    let iron=0x3a4468,cloud=0xf4f1ee,ember=0xffb43c
    let skin=0xf0c0a4,pink=0xec8f7c,raw=0xe0665a,mid=0xd3947e,shade=0xae6c64,deep=0x4c2832,pale=0xffe6d6
    let white=0xf8f4ee,grey=0xc5bfca
    let tweed=0x7a765e,dim=0x535040,fleck=0xa5a184
    let green=0x2f6f52,pine=0x1d4939
    var p=HallPress()

    // Two hundred feet up, just after sundown. There's a bus. There's also a boat with its lamp on.
    p.cut(0x86b5d4,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0x5f93bf,[0,0, 1000,0, 1000,140, 0,270])
    p.cut(0xf5cbb2,[0,548, 1000,510, 1000,670, 0,690])
    p.cut(0x51679a,[0,668, 120,654, 260,670, 420,652, 1000,640, 1000,1000, 0,1000])
    p.cut(0x8398c0,[0,714, 380,698, 380,706, 0,724])
    p.cut(0xd8404a,[258,688, 304,686, 304,706, 258,708])
    p.cut(0xa5cbdd,[0,764, 140,744, 360,752, 360,806, 150,806, 0,836])
    p.cut(cloud,[0,612, 44,584, 112,580, 150,556, 228,562, 270,590, 340,598, 330,618, 190,630, 60,634])
    p.pips(0xffe2a8,23,[175,738])
    p.cut(0x2a2f4e,[116,772, 234,772, 216,796, 132,796])
    p.cut(cloud,[156,750, 194,750, 194,772, 156,772])
    p.pips(ember,13,[175,738])
    p.cut(ember,[165,800, 185,800, 175,838])
    p.specks(0xffd98a,5,[40,690, 96,684, 150,692, 210,684, 330,684, 60,742])
    p.cut(iron,[902,0, 922,0, 922,1000, 902,1000])
    p.cut(iron,[980,0, 1000,0, 1000,1000, 980,1000])
    p.brush(iron,[912,40,6, 990,250,6])
    p.brush(iron,[990,40,6, 912,250,6])
    p.brush(iron,[912,280,6, 990,490,6])
    p.brush(iron,[990,280,6, 912,490,6])
    p.brush(iron,[912,520,6, 990,730,6])
    p.brush(iron,[990,520,6, 912,730,6])
    p.cut(iron,[902,30, 1000,30, 1000,46, 902,46])
    p.cut(iron,[902,262, 1000,262, 1000,278, 902,278])
    p.cut(iron,[902,502, 1000,502, 1000,518, 902,518])
    p.cut(iron,[902,742, 1000,742, 1000,758, 902,758])

    p.cut(0x2e3a52,[0,1000, 0,940, 110,884, 260,846, 360,820, 660,820, 780,848, 910,888, 1000,940, 1000,1000])
    p.cut(0x4c5f80,[700,829, 780,848, 910,888, 1000,940, 1000,974, 880,920, 770,878])
    p.cut(0x3f4e6c,[356,764, 306,806, 326,904, 424,966, 400,914, 352,860])
    p.cut(0x5f7396,[668,770, 718,804, 710,904, 616,970, 640,896, 674,840])
    p.cut(pine,[372,712, 348,760, 400,800, 620,800, 662,752, 642,706])

    // All ears, and a nose that's been out in it.
    p.lean(510,790,4,-14)
    p.cut(0xcf7266,[390,410, 356,380, 320,390, 306,442, 318,504, 352,540, 392,526])
    p.cut(0x94444a,[374,428, 348,410, 330,434, 336,484, 364,508])
    p.cut(0xf49c86,[634,404, 674,368, 720,380, 738,440, 724,510, 684,554, 634,536])
    p.cut(0xcb5f58,[654,426, 686,402, 708,430, 700,490, 666,520])
    p.cut(skin,[384,330, 374,420, 382,520, 402,606, 430,684, 466,752, 500,786, 542,784, 578,746, 608,676, 630,600,
                642,510, 644,420, 636,330])
    p.cut(shade,[384,330, 374,420, 382,520, 402,606, 430,684, 466,752, 500,786, 520,786, 490,740, 460,672, 440,610,
                 424,540, 412,470, 420,400, 440,330])
    p.cut(0x96565a,[384,330, 636,330, 643,390, 590,372, 520,364, 440,366, 377,390])
    p.cut(pink,[566,520, 604,506, 636,524, 626,580, 596,606, 568,572])
    p.cut(pale,[586,508, 622,496, 641,510, 616,522])
    p.cut(mid,[622,598, 608,676, 578,746, 556,760, 580,690, 590,630])

    // Two days of stubble, gone white since he last looked.
    p.cut(0xab8a92,[402,606, 430,684, 466,752, 500,786, 520,786, 490,740, 464,680, 450,636, 424,628])
    p.cut(0xe6d0c8,[450,636, 464,680, 490,740, 520,786, 542,784, 578,746, 608,676, 630,600, 600,640, 566,652,
                    540,640, 500,634])
    p.specks(white,6,[474,664, 506,652, 544,664, 582,668, 590,700, 562,728, 536,752, 506,764, 486,730, 458,700])

    // He's looking at the boat, and he'd rather nobody said so.
    p.cut(0xdb9a84,[528,466, 546,438, 584,428, 622,440, 636,468, 592,455, 556,457])
    p.cut(white,[536,466, 556,457, 592,455, 626,467, 598,484, 558,486])
    p.cut(0x35546e,[544,460, 572,456, 574,480, 560,487, 546,478])
    p.gems(deep,7,9,[558,470])
    p.cut(0xffffff,[564,460, 572,463, 565,469])
    p.cut(deep,[524,470, 556,451, 592,448, 640,470, 592,462, 556,464])
    p.brush(shade,[542,488,0, 582,498,3, 624,480,0])
    p.brush(mid,[540,508,0, 582,522,4, 626,500,0])
    p.cut(0xb87468,[398,466, 410,440, 438,430, 466,440, 480,470, 452,456, 424,455])
    p.cut(0xe2d5d2,[404,464, 424,456, 450,457, 474,468, 450,484, 416,482])
    p.cut(0x2c465e,[410,460, 434,456, 437,480, 424,486, 412,477])
    p.gems(deep,6,9,[422,470])
    p.cut(deep,[394,468, 424,450, 452,450, 484,472, 452,463, 424,463])
    p.brush(deep,[410,486,0, 442,496,3, 474,482,0])
    p.cut(white,[526,420, 540,400, 584,386, 630,398, 652,432, 624,420, 584,408, 546,418])
    p.cut(grey,[476,424, 466,402, 436,390, 404,402, 386,430, 406,420, 436,411, 462,419])

    p.cut(0xa85e57,[500,424, 480,470, 462,530, 444,580, 452,606, 478,618, 512,616, 480,600, 466,578, 486,520, 498,470])
    p.cut(0xf5b096,[500,424, 498,470, 486,520, 466,578, 480,600, 512,616, 540,604, 542,574, 524,540, 514,480])
    p.cut(raw,[466,578, 490,562, 522,574, 522,600, 492,609, 476,598])
    p.cut(pale,[492,572, 510,575, 503,586])
    p.cut(deep,[508,612, 524,601, 537,607])
    p.cut(deep,[460,605, 473,600, 482,612])
    p.gems(0xe4f6ff,6,11,[468,626])
    p.brush(shade,[544,602,0, 580,640,5, 582,700,0])
    p.brush(0x84484c,[446,608,0, 428,650,4, 436,700,0])
    p.brush(deep,[444,694,0, 474,688,4, 512,692,4, 560,682,0])
    p.cut(shade,[556,672, 573,680, 561,696])
    p.cut(0xcf7c6c,[470,702, 510,706, 546,697, 510,719])
    p.brush(shade,[482,730,0, 512,736,4, 542,727,0])

    p.cut(tweed,[330,332, 300,306, 296,250, 330,190, 400,146, 500,126, 604,134, 690,174, 738,236, 740,296, 700,332,
                 640,312, 500,288, 380,304])
    p.cut(dim,[330,332, 300,306, 296,250, 330,190, 400,146, 440,138, 396,196, 374,256, 380,304])
    p.cut(fleck,[604,134, 690,174, 738,236, 740,296, 716,258, 676,206, 612,166])
    p.chevrons(fleck,[474,168, 542,164, 432,208, 502,204, 572,202, 640,212, 418,254, 480,248, 550,246, 620,252, 686,270])
    p.gems(dim,14,8,[504,128])
    p.cut(0x454334,[342,338, 352,306, 400,290, 500,279, 600,289, 664,314, 670,346, 610,326, 500,317, 400,326])
    p.brush(fleck,[350,312,0, 430,291,4, 520,283,4, 610,295,4, 666,320,0])

    // Scarf up over his chin, and the cup off the flask that knows all the words.
    p.lean(0,0,0,0)
    p.cut(green,[352,744, 338,802, 346,862, 396,916, 480,942, 570,936, 640,898, 676,842, 670,776, 644,738, 604,766,
                 546,778, 476,778, 412,764])
    p.cut(pine,[352,744, 338,802, 346,862, 396,916, 480,942, 506,940, 440,884, 404,826, 412,764])
    p.brush(0x5ea680,[430,780,0, 470,850,5, 540,900,0])
    p.brush(0x5ea680,[490,784,0, 530,840,5, 596,880,0])
    p.brush(0x5ea680,[560,782,0, 596,820,5, 650,846,0])
    p.cut(green,[556,934, 632,902, 664,1000, 584,1000])
    p.cut(0xd5503d,[742,866, 858,866, 846,968, 756,968])
    p.cut(0x9c3236,[742,866, 774,866, 782,968, 756,968])
    p.oval(0xf58d72,[800,866,58,15],8)
    p.oval(0x6b3a2a,[800,867,46,9],6)
    p.cut(0xefab96,[786,892, 858,880, 878,900, 870,916, 794,914])
    p.cut(0xefab96,[784,920, 866,914, 884,934, 874,948, 792,944])
    p.cut(0xefab96,[788,950, 864,948, 880,966, 868,980, 796,974])
    p.cut(0x6a3a4e,[860,874, 902,882, 934,932, 930,1000, 856,1000, 880,940])
    p.brush(0xe9f3f7,[792,842,0, 770,782,9, 806,716,8, 782,640,0])
    p.brush(0xe9f3f7,[820,836,0, 838,784,6, 818,730,0])
    return p.sheet
}

// MARK: Mrs Beattie

private func engraveBeattie()->[HallStamp] {
    let grout=0x7dbda3,note=0x2c6658
    let skin=0xf5d1b6,rouge=0xe99a88,mid=0xdba48a,shade=0xb9796a,deep=0x56303a,pale=0xfff0df
    let foam=0xf27ba6,dull=0xd65f8e,fluff=0xffc8d9,hole=0xb5436f
    let hair=0xebe4f4,satin=0xc4b3ec,dusk=0x6f589f
    let enamel=0x3b6fb8,yolk=0xffa51f
    var p=HallPress()

    // Her kitchen, and a song coming out of the pan.
    p.cut(0xa4d7c0,[0,0, 1000,0, 1000,1000, 0,1000])
    p.cut(0xc0e7d4,[704,294, 896,294, 896,486, 704,486])
    p.cut(grout,[96,0, 104,0, 104,1000, 96,1000])
    p.cut(grout,[296,0, 304,0, 304,1000, 296,1000])
    p.cut(grout,[696,0, 704,0, 704,1000, 696,1000])
    p.cut(grout,[896,0, 904,0, 904,1000, 896,1000])
    p.cut(grout,[0,86, 1000,86, 1000,94, 0,94])
    p.cut(grout,[0,286, 1000,286, 1000,294, 0,294])
    p.cut(grout,[0,486, 1000,486, 1000,494, 0,494])
    p.cut(grout,[0,686, 1000,686, 1000,694, 0,694])
    p.cut(0x58b7f0,[6,884, 28,850, 52,876, 78,848, 104,876, 130,850, 152,884])
    p.cut(enamel,[0,752, 176,752, 164,846, 0,846])
    p.cut(0x2b3c55,[180,756, 290,736, 292,752, 182,776])
    p.cut(0xf7efe0,[0,742, 184,742, 184,758, 0,758])
    p.oval(note,[92,640,30,21],6,-20)
    p.cut(note,[111,632, 121,632, 121,520, 111,520])
    p.cut(note,[121,520, 162,562, 152,598, 121,554])
    p.oval(note,[140,420,28,20],6,-20)
    p.oval(note,[218,398,28,20],6,-20)
    p.cut(note,[158,412, 168,412, 168,302, 158,302])
    p.cut(note,[236,390, 246,390, 246,278, 236,278])
    p.cut(note,[158,302, 246,278, 246,306, 158,330])

    // Quilted, lilac, and done up to the neck.
    p.cut(0x9b85cb,[0,1000, 0,952, 90,896, 230,846, 370,806, 630,806, 770,846, 910,896, 1000,952, 1000,1000])
    p.cut(dusk,[0,1000, 0,952, 90,896, 230,846, 330,818, 290,1000])
    p.brush(0x4f3d7c,[40,928,3, 140,1000,3])
    p.brush(0x4f3d7c,[136,880,3, 280,984,3])
    p.brush(0x4f3d7c,[30,1000,3, 176,866,3])
    p.brush(0x4f3d7c,[170,1000,3, 300,880,3])
    p.brush(satin,[960,928,3, 860,1000,3])
    p.brush(satin,[864,880,3, 720,984,3])
    p.brush(satin,[970,1000,3, 824,866,3])
    p.brush(satin,[830,1000,3, 700,880,3])
    p.cut(mid,[446,690, 556,690, 564,812, 506,866, 436,812])
    p.cut(shade,[446,690, 540,706, 512,770, 506,866, 436,812])
    p.cut(0xfbeaf0,[438,812, 452,900, 500,1000, 548,900, 562,812, 506,856])
    p.cut(0x7d68b0,[436,744, 372,772, 318,832, 350,922, 420,1000, 500,1000, 452,900, 438,812])
    p.cut(satin,[564,744, 628,772, 682,832, 650,922, 580,1000, 500,1000, 548,900, 562,812])

    // Eighty-four, and she'd like to know who's asking.
    p.cut(hair,[352,470, 290,440, 284,330, 306,230, 380,130, 500,76, 620,130, 694,230, 716,330, 710,440, 648,470])
    p.cut(0xb6a9d0,[352,470, 290,440, 284,330, 306,230, 380,130, 400,200, 360,300, 372,400])
    p.cut(shade,[364,452, 342,444, 328,466, 332,520, 352,556, 376,548])
    p.cut(skin,[638,452, 662,444, 676,466, 672,520, 650,556, 628,548])
    p.gems(0xfffaf2,12,12,[350,568, 652,568])
    p.cut(skin,[384,330, 364,400, 358,470, 370,536, 396,596, 420,650, 454,694, 500,714, 548,698, 582,654, 606,598,
                632,536, 644,470, 638,400, 616,330, 560,300, 440,300])
    p.cut(shade,[440,300, 384,330, 364,400, 358,470, 370,536, 396,596, 420,650, 454,694, 500,714, 476,676, 452,628,
                 434,586, 404,540, 398,440, 424,340])
    p.cut(0xd07f72,[386,520, 414,508, 440,524, 434,556, 408,564])
    p.cut(rouge,[616,520, 588,508, 560,524, 566,556, 592,564])
    p.cut(pale,[580,502, 612,490, 636,506, 608,516])
    p.brush(mid,[432,352,0, 500,344,3, 572,352,0])
    p.brush(mid,[440,374,0, 500,366,3, 560,374,0])

    p.cut(mid,[398,454, 420,426, 450,418, 484,430, 494,458, 450,436])
    p.cut(mid,[606,454, 584,426, 554,420, 520,434, 510,462, 554,440])
    p.cut(0xe9dfe0,[410,460, 428,447, 450,443, 470,449, 480,463, 452,471, 426,470])
    p.cut(0xfffaf0,[594,461, 578,452, 556,449, 536,455, 526,466, 552,472, 578,471])
    p.pips(0x2f8ad8,13,[449,457, 553,460])
    p.gems(deep,6,7,[449,457, 553,460])
    p.cut(0xffffff,[452,449, 459,452, 453,457])
    p.cut(0xffffff,[556,453, 563,456, 557,461])
    p.cut(deep,[402,466, 422,441, 450,434, 476,443, 490,470, 470,455, 450,448, 428,453])
    p.cut(deep,[602,467, 582,446, 556,441, 530,451, 516,473, 536,461, 556,455, 578,458])
    p.brush(shade,[414,479,0, 450,491,3, 482,475,0])
    p.brush(mid,[524,477,0, 558,489,3, 592,475,0])
    p.cut(0x9486ae,[392,416, 420,400, 458,408, 492,432, 486,442, 454,421, 420,413])
    p.cut(0x9486ae,[606,408, 578,392, 544,402, 510,432, 516,442, 548,416, 580,406])
    p.cut(shade,[494,420, 500,418, 498,448])
    p.cut(shade,[507,422, 512,424, 506,446])
    p.cut(mid,[608,458, 634,450, 633,457])
    p.cut(mid,[608,468, 636,468, 635,475])
    p.cut(deep,[394,460, 370,452, 371,458])
    p.cut(deep,[394,470, 372,474, 374,480])

    p.cut(shade,[490,452, 478,516, 462,546, 468,568, 494,577, 506,573, 488,556, 494,516])
    p.cut(pale,[508,466, 520,520, 528,546, 512,556, 501,528])
    p.cut(rouge,[484,550, 512,538, 532,554, 516,568, 490,566])
    p.cut(deep,[474,566, 488,559, 497,570])
    p.cut(deep,[508,571, 519,561, 530,567])

    // A mouth like a drawstring bag. She has it shut on purpose.
    p.cut(0xc8707a,[464,626, 484,611, 500,616, 516,610, 538,625, 520,620, 500,626, 480,621])
    p.cut(0xda8a8e,[472,631, 500,634, 530,630, 516,645, 486,646])
    p.cut(deep,[460,628, 480,621, 500,626, 520,620, 542,627, 520,630, 500,634, 480,631])
    p.cut(shade,[472,610, 477,608, 470,588])
    p.cut(shade,[487,606, 491,606, 486,586])
    p.cut(shade,[509,606, 513,606, 514,586])
    p.cut(shade,[524,608, 529,610, 532,590])
    p.cut(shade,[486,650, 490,650, 484,664])
    p.cut(shade,[499,650, 503,650, 501,666])
    p.cut(shade,[513,649, 517,649, 520,663])
    p.brush(shade,[456,610,0, 446,636,4, 452,666,0])
    p.brush(shade,[546,610,0, 556,636,4, 550,666,0])
    p.cut(pale,[480,670, 500,662, 526,667, 532,688, 504,703, 482,692])
    p.cut(deep,[527,690, 531,689, 546,708])

    // Foam rollers. They've been in since Thursday.
    p.brush(dull,[318,470,20, 317,450,34, 309,346,34, 308,326,20])
    p.brush(foam,[682,470,20, 683,450,34, 691,346,34, 692,326,20])
    p.brush(dull,[312,318,20, 322,300,35, 384,186,35, 394,168,20])
    p.brush(foam,[688,318,20, 678,300,35, 616,186,35, 606,168,20])
    p.brush(foam,[410,118,20, 428,117,34, 572,113,34, 590,112,20])
    p.brush(foam,[392,190,24, 412,189,40, 588,185,40, 608,184,24])
    p.brush(foam,[398,268,22, 416,267,38, 584,261,38, 602,260,22])
    p.brush(fluff,[436,96,5, 570,92,5])
    p.brush(fluff,[424,164,5, 586,160,5])
    p.brush(fluff,[428,243,5, 582,237,5])
    p.brush(fluff,[694,291,5, 632,177,5])
    p.brush(fluff,[703,450,5, 711,346,5])
    p.brush(hair,[474,82,0, 468,115,6, 474,150,0])
    p.brush(hair,[536,80,0, 530,114,6, 536,148,0])
    p.brush(hair,[452,148,0, 446,187,7, 452,228,0])
    p.brush(hair,[552,144,0, 546,185,7, 552,226,0])
    p.brush(hair,[458,228,0, 452,265,7, 458,304,0])
    p.brush(hair,[544,225,0, 538,262,7, 544,300,0])
    p.brush(hair,[322,226,0, 352,242,7, 385,260,0])
    p.brush(hair,[678,226,0, 648,242,7, 615,260,0])
    p.brush(hair,[279,400,0, 313,396,7, 347,398,0])
    p.brush(hair,[653,398,0, 687,396,7, 721,400,0])
    p.oval(hole,[591,112,8,21],6)
    p.oval(hole,[609,184,9,25],6)
    p.oval(hole,[603,260,9,24],6)

    // Three minutes fifteen.
    p.cut(0xf7f3ea,[800,874, 896,874, 880,930, 862,948, 884,1000, 812,1000, 834,948, 816,930])
    p.cut(enamel,[806,894, 890,894, 886,909, 811,909])
    p.oval(0xeab88a,[848,838,46,60],10)
    p.oval(0xfffaf0,[848,792,34,12],8)
    p.oval(yolk,[848,791,23,8],6)
    p.cut(yolk,[836,794, 856,794, 852,838, 844,828])
    p.cut(0xe0a055,[850,792, 872,795, 908,716, 884,707])
    return p.sheet
}

private let sengaPlate=engraveSenga()
private let raffertyPlate=engraveRafferty()
private let donniePlate=engraveDonnie()
private let dotPlate=engraveDot()
private let shugPlate=engraveShug()
private let beattiePlate=engraveBeattie()

extension Canvas {
    func slipPrint(_ voice:String,_ x:Float,_ y:Float,_ side:Float) {
        switch voice.lowercased() {
        case "senga":pullHall(sengaPlate,x,y,side)
        case "rafferty":pullHall(raffertyPlate,x,y,side)
        case "donnie":pullHall(donniePlate,x,y,side)
        case "dot":pullHall(dotPlate,x,y,side)
        case "shug":pullHall(shugPlate,x,y,side)
        case "beattie":pullHall(beattiePlate,x,y,side)
        default:break
        }
    }

    private func pullHall(_ plate:[HallStamp],_ x:Float,_ y:Float,_ side:Float) {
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
