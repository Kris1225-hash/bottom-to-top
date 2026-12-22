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
        sheet.append(HallStamp(a:a,b:b,c:c,color:color))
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

private let sengaPlate=engraveSenga()
private let raffertyPlate=engraveRafferty()

extension Canvas {
    func slipPrint(_ voice:String,_ x:Float,_ y:Float,_ side:Float) {
        switch voice {
        case "senga":pullHall(sengaPlate,x,y,side)
        case "rafferty":pullHall(raffertyPlate,x,y,side)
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
