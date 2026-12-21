import Foundation
import simd

struct PrintPoint {
    var p:V2
    var color:V4
}

// Cut-paper shorts. One layout unit is 1/960th of the width of the
// cloth. All of the animation is indexed by the mechanical projector,
// including the head of the print, the changes of shot and the tail.
final class PicturePlane {
    var v=[PrintPoint]()
    var frame:Float=0
    private var center=V2.zero
    private var east=V2(1,0)
    private var south=V2(0,1)
    static func inView(_ view:Viewpoint)->Bool {
        let p=v3(Redway.screen,Redway.hall+3.30)
        let d=p-view.eye
        return d.z < -0.028 && length_squared(d)<sq(133) && dot(view.forward,d) > -3.8
    }
    let night=0x10243f,black=0x101d2b,slate=0x214161,peacock=0x176776
    let mint=0x70c3b9,cream=0xffe9b4,salt=0xfff5d7,red=0xea5334
    let brass=0xffbb3f,tangerine=0xff802f,rose=0xe78966,foam=0xc5e1c6

    init() {v.reserveCapacity(13824)}
    func place(_ p:V2,_ scale:Float=1,_ yaw:Float=0,_ flip:Bool=false) {
        center=p
        let f=V2(cos(yaw),sin(yaw))
        east=f*(flip ? -scale:scale);south=V2(-f.y,f.x)*scale
    }
    @inline(__always) func vertex(_ p:V2,_ c:V4) {
        v.append(PrintPoint(p:center+east*p.x+south*p.y,color:c))
    }
    @inline(__always) func tri(_ a:V2,_ b:V2,_ c:V2,_ color:Int,_ alpha:Float=1) {
        let ink=V4(rgb(color),alpha)
        vertex(a,ink);vertex(b,ink);vertex(c,ink)
    }
    func quad(_ a:V2,_ b:V2,_ c:V2,_ d:V2,_ color:Int,_ opacity:Float=1) {
        let k=V4(rgb(color),opacity)
        vertex(a,k);vertex(b,k);vertex(c,k)
        vertex(c,k);vertex(d,k);vertex(a,k)
    }
    func rect(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ color:Int,_ alpha:Float=1) {
        quad(V2(x,y),V2(x+w,y),V2(x+w,y+h),V2(x,y+h),color,alpha)
    }
    func blend(_ a:Float,_ b:Float,_ from:Int,_ to:Int) {
        let hi=V4(rgb(from),1),lo=V4(rgb(to),1)
        vertex(V2(-25,a),hi);vertex(V2(985,a),hi);vertex(V2(985,b),lo)
        vertex(V2(-25,a),hi);vertex(V2(985,b),lo);vertex(V2(-25,b),lo)
    }
    func line(_ a:V2,_ b:V2,_ width:Float,_ color:Int,_ alpha:Float=1) {
        let d=right(unit(b-a))*(width*0.5)
        quad(a-d,b-d,b+d,a+d,color,alpha)
    }
    func oval(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ color:Int,_ alpha:Float=1,_ steps:Int=20) {
        let ring=ringTables[steps],c=V2(x,y),ink=V4(rgb(color),alpha),r=V2(w,h)
        for i in 0..<steps {
            vertex(c,ink);vertex(c+ring[i]*r,ink);vertex(c+ring[i+1]*r,ink)
        }
    }
    func circle(_ x:Float,_ y:Float,_ r:Float,_ color:Int,_ alpha:Float=1,_ steps:Int=24) {
        oval(x,y,r,r,color,alpha,steps)
    }
    func ring(_ x:Float,_ y:Float,_ r:Float,_ weight:Float,_ color:Int,_ steps:Int=24) {
        let pts=ringTables[steps],c=V2(x,y)
        for k in 0..<steps {
            quad(c+pts[k]*r,c+pts[k+1]*r,c+pts[k+1]*(r-weight),c+pts[k]*(r-weight),color)
        }
    }
    func star(_ p:V2,_ r:Float,_ color:Int) {
        for i in 0..<4 {
            tri(p+dir(Float(i)*pi*0.5)*r,p+dir(Float(i)*pi*0.5+pi*0.75)*r*0.23,p+dir(Float(i)*pi*0.5-pi*0.75)*r*0.23,color)
        }
    }
    func stars(_ t:Float,_ pan:Float=0) {
        var rng=RNG(1297)
        for i in 0..<58 {
            let p=V2(-50+rng.range(0,1170)-pan,rng.range(8,248))
            if i%7==0 {star(p,5.6+2.61*cos(t*1.76+Float(i)),cream)}
            else {circle(p.x,p.y,rng.range(0.76,1.78),salt,rng.range(0.61,0.97),6)}
        }
    }
    func clouds(_ t:Float,_ ink:Int,_ opacity:Float) {
        for i in 0..<10 {
            let f=Float(i)
            let x=(f*314.78+1420-t*(8+4*cos(f))).truncatingRemainder(dividingBy:1280)-124
            let y:Float=36+f*24+11*cos(f*3.79)
            let w=74+cos(f*2.5)*61
            quad(V2(x-w,y+5),V2(x-23,y-6),V2(x+w*0.82,y-2),V2(x+w,y+5),ink,opacity)
            rect(x-16,y+10,w*1.24,2,ink,opacity*0.61)
            tri(V2(x-52,y-4),V2(x+18,y-23),V2(x+61,y-1),ink,opacity)
        }
    }
    func shore(_ y:Float,_ phase:Float,_ height:Float,_ ink:Int,_ n:Int=28) {
        func point(_ i:Int)->V2 {
            let x=Float(i)*1040/Float(n)-40
            let h=cos(x*0.011+phase)+sin(x*0.039-phase)*0.15+sin(x*0.026-phase*0.35)*0.33
            return V2(x,y+h*height)
        }
        for i in 0..<n {
            let a=point(i),b=point(i+1)
            quad(a,b,V2(b.x,555),V2(a.x,555),ink)
        }
    }
    func leader(_ far:Bool,_ distance:Float) {
        rect(0,0,960,540,black)
        let k=far ? red:mint
        for x:Float in [24,936] {
            for i in 0...13 {rect(x-8,3+40*Float(i),16,22,cream,0.83)}
        }
        line(V2(480,40),V2(480,500),1.8,cream)
        line(V2(48,270),V2(912,270),1.8,cream)
        ring(480,270,204,3,cream,40)
        ring(480,270,183,1,cream,40)
        let clock=V2(480,270)
        let f=dir(pi-distance*tau)
        line(clock,clock+f*202,8,k)
        circle(480,270,124,k,1,40)
        circle(480,270,110,night,1,40)
        star(clock,42,k)
    }
    func compose(_ run:Run) {
        v.removeAll(keepingCapacity:true);place(.zero)
        let show=run.show
        frame=floor(show?.frames ?? 0)
        if let lamp=show,lamp.started {
            if frame<18 {leader(lamp.far,frame/18);return}
            let u=(frame-18)/(lamp.duration-18)
            let step=min(4,Int(u*5))
            let f=sat(u*5-Float(step)),t=frame/18
            if lamp.far {post(step,f,t)} else {light(step,f,t)}
            place(.zero)
            if step==4 && f>0.73 {rect(0,0,960,540,black,ease(0.73,0.91,f))}
            if lamp.flash>0 {rect(0,0,960,540,cream,0.45*lamp.flash)}
        } else {
            playbill(show?.far)
        }
    }
}

extension Mesh {
    func pictureLettering(_ s:Run) {
        let old=t
        defer {t=old}
        t=Basis(v3(Redway.screen,Redway.hall+3.30))
        func line(_ title:String,_ y:Float,_ h:Float,_ w:Float,_ ink:Int,_ x:Float=480) {
            label(title,V3((480-x)*0.00662,(270-y)*0.00661,0.041),V2(w*0.00662,h*0.00662),ink)
        }
        let cream=0xffecc1
        if let show=s.show,show.started {
            let u=(floor(show.frames)-18)/(show.duration-18)
            if u>0.98 {line("F   I   N",270,72,360,cream)}
        } else if let film=s.show {
            line("M   K      /      C O U R T Y A R D",91,19,393,cream,293)
            line(film.far ? "NIGHT":"THE LAST",214,103,407,cream,293)
            line(film.far ? "POST":"LIGHT",317,127,411,cream,293)
            line(film.far ? "02     •     STARLIGHT":"01     •     WHISTLE",425,25,388,0xffaf51,293)
        } else {
            line("M I L T O N     K E Y N E S",100,24,357,cream)
            line("COURTYARD",230,91,606,cream)
            line("C I N E M A",310,42,371,0xffbd52)
            line("WHISTLE     /     STARLIGHT",432,21,396,cream)
        }
    }
}

extension PicturePlane {
    // First programme • a small trawler comes in under the headland.
    func beacon(_ at:V2,_ k:Float,_ heading:Float,_ glow:Float=1) {
        place(at,k)
        let left=V2(-5,-216),right=V2(5,-216)
        let end=V2(2780*heading,-245)
        if glow>0 {
            quad(left,end-V2(0,311),end+V2(0,336),right,cream,0.30*glow)
            tri(left,end-V2(0,102),end+V2(0,111),salt,0.25*glow)
        }
        quad(V2(-42,0),V2(42,0),V2(24,-188),V2(-24,-188),cream)
        quad(V2(8,0),V2(42,0),V2(24,-188),V2(3,-188),0xe6a464)
        for i in 0..<2 {
            let h:Float=55+Float(i)*77
            let a=42-h*0.095,b=a-3.76
            quad(V2(-a,-h),V2(a,-h),V2(b,-h-39),V2(-b,-h-39),red)
            quad(V2(7,-h),V2(a,-h),V2(b,-h-39),V2(4,-h-39),0xb63332)
            rect(-8,-h-59,10,18,slate)
        }
        oval(-8,-31,9,8,night);rect(-17,-31,18,32,night)
        rect(-41,-194,82,9,black);rect(-30,-198,60,5,brass)
        for i in -4...4 {rect(Float(i)*9-1,-210,2,19,black)}
        rect(-39,-211,78,2,black)
        rect(-20,-238,40,39,black)
        rect(-17,-234,34,31,brass)
        rect(-4,-234,10,31,salt)
        for x:Float in [-11,10] {rect(x,-234,1.8,31,night)}
        rect(-26,-239,52,6,black)
        tri(V2(-26,-238),V2(26,-238),V2(0,-258),red)
        rect(-1.6,-271,3.2,20,black)
        circle(0,-269,4,brass)
        circle(0,-218,38,brass,0.19*glow)
        circle(0,-218,20,cream,0.26*glow)
        if glow>0 {star(V2(0,-217),18+glow*9,salt)}
        place(.zero)
    }

    func headland(_ x:Float,_ y:Float,_ k:Float) {
        place(V2(x,y),k)
        let pts=[V2(-188,93),V2(-148,13),V2(-116,7),V2(-90,-6),V2(1,-13),V2(88,-1),V2(119,32),V2(152,35),V2(164,72),V2(219,83),V2(265,127)]
        for i in 0..<(pts.count-1) {
            let a=pts[i],b=pts[i+1]
            quad(a,b,V2(b.x+42,170),V2(a.x-40,170),night)
            tri(a,b,b+V2(-25,96),i%2==1 ? slate:0x143850)
            if i<6 {tri(a,b,a+V2(-8,18),0x648570)}
        }
        for i in 0..<2 {
            let x:Float=41+Float(i)*45
            rect(x,-29,40,26,salt)
            rect(x+21,-26,19,23,0xce7864)
            tri(V2(x-3,-28),V2(x+19,-45),V2(x+43,-28),red)
            rect(x+24,-19,6,9,brass);rect(x+6,-23,8,18,night)
        }
        place(.zero)
    }

    func boat(_ p:V2,_ k:Float,_ pitch:Float,_ time:Float) {
        place(p,k,pitch)
        // Handrail, cabin, pot winch, masthead pennant and a pair of
        // floats. The wake and pennant trail the heading of the hull.
        quad(V2(-97,-23),V2(106,-35),V2(75,3),V2(-82,10),red)
        quad(V2(-94,-13),V2(101,-27),V2(96,-21),V2(-92,-8),cream)
        quad(V2(-85,1),V2(83,-10),V2(66,9),V2(-75,14),black)
        line(V2(-99,-23),V2(107,-35),6,black)
        for i in 0..<8 {
            let x:Float = -88+Float(i)*25
            let y:Float = -28-x*0.06
            rect(x,y-15,2.2,16,black)
        }
        line(V2(-94,-39),V2(92,-49),2,black)
        rect(-32,-76,66,47,cream)
        rect(-7,-76,41,47,0xf2ad50)
        for x:Float in [-28,-7,14] {
            rect(x,-69,17,20,night)
            tri(V2(x,-69),V2(x+14,-69),V2(x,-57),peacock)
            rect(x+1,-68,14,2.2,mint)
        }
        rect(-37,-80,74,6,red)
        rect(-25,-87,12,7,black)
        circle(-19,-87,4,brass)
        rect(39,-136,3.8,104,black)
        rect(26,-117,30,4,black)
        line(V2(42,-130),V2(95,-38),1.9,cream)
        line(V2(41,-129),V2(-47,-31),1.6,cream)
        let lift=8*sin(time*9.74)
        tri(V2(40,-133),V2(40,-116),V2(6,-131+lift),red)
        circle(41,-136,4,cream)
        rect(-75,-72,4,47,black)
        line(V2(-73,-72),V2(-96,-57),3.2,black)
        circle(-75,-70,7,brass)
        ring(-8,-30,14,4.4,red);ring(-8,-30,9,1.7,cream)
        circle(-51,-21,9,night);circle(-51,-21,4,red)
        rect(57,-24,18,4.1,salt)
        for i in 0..<9 {
            let f=(Float(i)/9+time*0.88).truncatingRemainder(dividingBy:1)
            let x:Float = -76-f*151,y=cos(f*16)*2.3
            oval(x,y,8+f*9,2.26,salt,1-f,7)
        }
        place(.zero)
    }
    func water(_ y:Float,_ ink:Int,_ flecks:Int,_ t:Float,_ rough:Float=1,_ count:Int=66) {
        func sample(_ x:Float)->V2 {
            let k=x*0.021+t*2.12
            return V2(x,y+rough*(sin(k)*10+cos(1.57*k+t)*5+cos(x*0.009-t)*7))
        }
        for i in 0..<50 {
            let x=Float(i)*20-20,a=sample(x),b=sample(x+20)
            quad(a,b,V2(b.x,560),V2(a.x,560),ink)
            if b.y<y-rough*8 {line(a,b,2+rough*1.4,flecks,0.8)}
        }
        var rng=RNG(3849+Int(y)*333)
        for i in 0..<count {
            let x=rng.range(-10,980)+24*sin(t+Float(i))
            let h=rng.range(y+21,max(y+22,561))
            let w=rng.range(2,43)
            line(V2(x,h),V2(x+w,h+rough*rng.range(-4,3)),rng.range(1.2,4.6),flecks,0.22+0.18*cos(t*3+Float(i)))
        }
    }
    func gulls(_ t:Float,_ y:Float,_ ink:Int) {
        for i in 0..<6 {
            let f=Float(i),a=0.47+0.53*sin(f*1.42)
            let x=(200+f*97+t*39).truncatingRemainder(dividingBy:1210)-130
            let b=y+sin(f)*43+sin(1.8*t+f)*11
            for s:Float in [-1,1] {
                let bend=V2(x+s*(13+a*8),b-4-sin(t*5.6+f)*7)
                tri(V2(x,b+4),V2(x,b-1),bend,ink)
                tri(bend,V2(x+s*6,b-1),bend+V2(s*12,7),ink)
            }
        }
    }
    func light(_ scene:Int,_ u:Float,_ time:Float) {
        let blow=scene==1 || scene==2
        blend(0,394,blow ? night:scene==3 ? 0x244268:0x498b9d,blow ? peacock:scene==3 ? rose:cream)
        blend(394,541,peacock,night)
        let e=ease(0,1,u)
        switch scene {
        case 0:
            circle(695-37*u,169,117,0xffda6e,1,40)
            clouds(time,salt,0.67)
            shore(289,u,32,0x5f8b92)
            water(321,peacock,mint,time,0.49)
            beacon(V2(174-20*u,255),0.58,0.83,0)
            headland(174-20*u,255,0.89)
            boat(V2(347+u*252,398+sin(time*2)*5),1.21,0.04*cos(time*3.23),time)
            water(424,0x13516a,cream,time*0.86,0.67)
            water(507,night,mint,time*1.36,1.14,25)
            gulls(time,107,night)
        case 1:
            clouds(time*4,0x426085,0.6)
            shore(310,-time*0.32,35,slate)
            water(297,peacock,foam,time*1.23,1.64)
            water(349,0x18546a,mint,time*1.21,1.58,45)
            boat(V2(440+u*66,384+sin(time*3.39)*25),2.25,sin(time*3.391+1.46)*0.15,time)
            water(418,0x123853,mint,time*1.12,2.39)
            water(495,night,foam,time,1.9,28)
            for j in 0..<93 {
                let i=Float(j)
                let x=(1000+i*731.5-time*102).truncatingRemainder(dividingBy:1056)
                let y=(i*83.1+time*526).truncatingRemainder(dividingBy:650)-68
                line(V2(x,y),V2(x-11,y+41),1.94,salt,0.26)
            }
        case 2:
            stars(time)
            clouds(time*2.5,mint,0.23)
            shore(339,time*0.07,66,slate)
            water(381,peacock,foam,time)
            beacon(V2(711-134*e,415),1.42,cos(7.22*u+0.43),ease(0.07,0.24,u))
            headland(711-134*e,415,1.69)
            water(535,night,foam,time,1.49,10)
        case 3:
            stars(time)
            clouds(time,brass,0.26)
            shore(305,-0.2+u,40,slate)
            water(304,0x245c6a,0xff9646,time,0.44)
            beacon(V2(754-41*u,277),0.82,-0.73-0.25*cos(time*0.94))
            headland(754-41*u,277,1.14)
            boat(V2(91+u*465,387+sin(time*2)*8),0.88+u*0.38,0.054*cos(time*3),time)
            water(415,0x144661,cream,time,0.79)
            water(503,night,mint,time*1.22,0.82,26)
        default:
            circle(614,248-u*79,137,brass,1,40)
            clouds(time,cream,0.55)
            shore(266,-0.2,27,0x62778a)
            shore(324,1.9,47,0x285365)
            water(318,0x207d82,foam,time,0.33)
            var dice=RNG(631)
            for j in 0..<18 {
                let x=Float(j)*62.63-27
                if x>309 && x<681 {continue}
                let h=dice.range(37,104)
                rect(x,349-h,66,h,j%3==0 ? rose:cream)
                tri(V2(x-7,349-h),V2(x+68,349-h),V2(x+29,321-h),night)
                for k in 0..<3 {rect(x+7+Float(k)*19,358-h,9,19,slate)}
                rect(x+14,328,12,21,night)
            }
            for x:Float in [0,675] {rect(x,348,294,31,slate)}
            boat(V2(222+u*211,397+cos(time*1.89)*4),1.27,0.026*sin(time),time)
            water(423,0x125269,salt,time,0.44)
            gulls(time,97,black)
            for i in -1...5 {
                let x:Float=Float(i)*213+e*75
                rect(x,438,26,112,black)
                circle(x+13,437,13,black)
                line(V2(x+12,461),V2(x+117,501),5,black)
                line(V2(x+117,501),V2(x+225,461),5,black)
            }
        }
    }
}

extension PicturePlane {
    // Second programme • an overnight mail van crosses the moor.
    func viaduct(_ x:Float,_ y:Float,_ w:Float,_ h:Float,_ color:Int,_ rim:Int) {
        let width=w*0.409
        let n=Int(1040/w)+4
        let start=x.truncatingRemainder(dividingBy:w)-w*2
        for i in 0...n {
            let mid=start+w*Float(i)
            rect(mid-width-w*0.105,y,w*0.11,h,color)
            rect(mid-width-w*0.084,y,w*0.043,h,rim,0.76)
            let top=y+w*0.102
            func arch(_ j:Int)->V2 {
                let t=Float(j)/14*pi
                return V2(mid-width*cos(t),top+width*(1-sin(t)))
            }
            for j in 0..<14 {
                let a=arch(j),b=arch(j+1)
                quad(a,b,V2(b.x,y),V2(a.x,y),color)
                line(a,b,2.81,rim)
            }
            let edge=mid+width
            rect(edge,y,0.092*w,h,color)
            rect(edge+2,y,w*0.045,h,rim,0.6)
            for k in 0...2 {rect(edge+0.03*w,y+w*(0.51+Float(k)*0.31),w*0.065,2.5,rim)}
            for j in 0...10 {
                let x=mid-w*0.5+Float(j)*w*0.1
                rect(x,y-14,1.8,16,color)
            }
        }
        rect(0,y-15,960,2.4,color)
        rect(0,y-4,960,12,color)
        rect(0,y+3,960,3,rim)
    }
    func train(_ at:V2,_ k:Float,_ time:Float,_ lamps:Bool=true) {
        place(at,k)
        if lamps {
            tri(V2(-2,-31),V2(369,-2),V2(322,-94),cream,0.21)
            tri(V2(-2,-31),V2(298,-27),V2(281,-50),salt,0.33)
        }
        // Drive axle phase follows the distance of a powered wheel.
        let turn=at.x/(k*13.0)+time*1.96
        for i in 0...4 {
            let x:Float = -414-Float(i)*220
            if (x+220)*k+at.x < -4 || x*k+at.x>966 {continue}
            rect(x,-77,214,61,0xb33638)
            rect(x,-78,214,7,black)
            rect(x,-83,214,6,slate)
            rect(x,-71,214,26,cream)
            rect(x,-44,214,28,red)
            rect(x,-21,220,11,black)
            for a:Float in [12,28,176,192] {
                circle(x+a,-9,9,black,1,10)
                circle(x+a,-9,3.17,0x64778b,1,8)
            }
            for j in 0..<9 {
                let pane=x+7.42+Float(j)*22.5
                rect(pane,-67,17.8,18.4,night)
                rect(pane+1,-65.5,14.7,15.3,(i+j)%5==3 ? peacock:brass)
                if (i+j)%3==0 {
                    circle(pane+7,-57,3,night,1,7)
                    rect(pane+4,-54,8,4,night)
                }
            }
            rect(x+78,-39,37,21,black)
            rect(x+81,-37,31,16,cream)
            tri(V2(x+81,-37),V2(x+111,-37),V2(x+96,-26),red)
            tri(V2(x+82,-37),V2(x+110,-37),V2(x+96,-29),salt)
        }
        rect(-203,-23,192,10,black)
        for i in 0..<5 {
            let x:Float = -161+Float(i)*32
            circle(x,-13,14,black)
            ring(x,-13,12,2.7,brass)
            for j in 0..<3 {
                let bar=dir(turn+Float(j)*pi/3)*10
                line(V2(x,-13)+bar,V2(x,-13)-bar,1.6,0x8a4342)
            }
            circle(x,-13,3.5,tangerine)
        }
        let offset=dir(turn)*6.6
        line(V2(-160,-13)+offset,V2(-56,-13)+offset,3.35,cream)
        line(V2(-65,-13)+offset,V2(-21,-16),3.1,cream)
        rect(-193,-86,112,19,slate)
        rect(-103,-82,41,25,black)
        rect(-198,-76,153,51,red)
        tri(V2(-45,-76),V2(-45,-24),V2(-2,-24),red)
        quad(V2(-46,-76),V2(-19,-69),V2(-3,-43),V2(-2,-24),red)
        quad(V2(-43,-68),V2(-21,-63),V2(-10,-47),V2(-40,-47),night)
        rect(-57,-68,11,20,night)
        rect(-55,-66,8,16,brass)
        rect(-198,-43,193,5,cream)
        rect(-198,-34,195,2,brass)
        rect(-187,-70,4,44,0x99323c)
        rect(-147,-63,59,11,night)
        for i in 0..<9 {rect(-143+Float(i)*6.05,-63,1.53,11,0xb55a47)}
        rect(-203,-25,204,6,black)
        oval(-5,-32,6,8,cream)
        circle(-5,-32,16,brass,0.22)
        star(V2(-4,-32),13,salt)
        place(.zero)
    }
    func pine(_ x:Float,_ y:Float,_ k:Float,_ ink:Int) {
        rect(x-2*k,y-21*k,4*k,21*k,ink)
        for i in 0..<3 {
            let w=(27-Float(i)*5)*k
            tri(V2(x-w,y-k*14),V2(x+w,y-k*14),V2(x,y-k*74),ink)
            place(V2(0,-Float(i+1)*18*k))
        }
        place(.zero)
    }
    func copse(_ t:Float,_ y:Float,_ height:Float,_ color:Int,_ n:Int) {
        var rng=RNG(5848+Int(y))
        for i in 0..<n {
            let x:Float=(Float(i)*1290/Float(n)+rng.range(-19,19)+12400-t).truncatingRemainder(dividingBy:1260)-110
            if x > -116 && x<1075 {pine(x,y,height*rng.range(0.61,1.37),color)}
        }
    }
    func post(_ scene:Int,_ u:Float,_ t:Float) {
        let e=ease(0,1,u)
        blend(0,452,scene==4 ? peacock:0x0a1930,scene==4 ? 0xffcb88:0x376783)
        rect(0,451,960,104,night)
        if scene != 4 {stars(t,u*30)}
        let x:Float=scene==3 ? 223:669
        circle(x,105+u*18,scene==3 ? 98:63,scene==4 ? brass:salt,1,40)
        clouds(t*0.46,0x58819b,0.39)
        switch scene {
        case 0:
            shore(254,1.3,45,0x245273)
            shore(316,5.4,83,night)
            for i in 0..<6 {
                let x:Float=Float(i)*183-27
                rect(x,281,112,95,slate)
                tri(V2(x-6,281),V2(x+54,229),V2(x+122,281),black)
                for j in 0..<4 {rect(x+14+Float(j)*23,295,12,22,(i+j)%3==1 ? brass:night)}
            }
            rect(0,365,960,211,black)
            rect(0,361,960,12,slate)
            train(V2(450+763*u*u,359),1.42,t)
            for i in 0..<6 {
                let x:Float=Float(i)*220+17
                rect(x,192,6,192,night)
                oval(x+3,187,8,15,brass)
                circle(x+3,187,29,brass,0.17)
                tri(V2(x-16,183),V2(x+21,183),V2(x+2,165),black)
            }
            rect(0,375,960,4,brass)
            for i in 0..<13 {rect(Float(i)*84,392,67,6,0x41556a)}
        case 1:
            shore(247,u*1.4,58,0x265271)
            copse(u*411,312,0.91,slate,29)
            rect(0,299,960,250,slate)
            train(V2(577+u*281,381),2.19,t)
            rect(0,379,960,10,salt)
            rect(0,387,960,160,night)
            for i in 0..<18 {
                let x=Float(i)*80-76-(u*1500).truncatingRemainder(dividingBy:80)
                rect(x,402,63,6,0x375069)
            }
            copse(u*1900,581,1.97,black,11)
        case 2:
            shore(256,u*0.25,51,0x254b6d)
            water(364,peacock,mint,t,0.17,50)
            viaduct(49-u*44,233,173,362,night,0x456381)
            train(V2(-53+1381*u,228),0.734,t)
            rect(0,233,960,9,black)
            water(442,0x163452,0x608ea0,t,0.25,40)
            copse(u*109,561,1.15,black,17)
        case 3:
            shore(297,u*0.17,49,0x173555)
            shore(334,u*0.4+3,41,slate)
            viaduct(71-u*187,318,305,269,night,0x384566)
            train(V2(219+u*1464,313),1.1,t)
            rect(0,319,960,8,black)
            copse(u*790,561,2.27,black,9)
            for i in 0..<25 {
                let f=Float(i)
                let x=(f*116.73+1839-u*890).truncatingRemainder(dividingBy:980)
                star(V2(x,263+cos(f*4+t)*14-f*5),1+f*0.098,brass)
            }
        default:
            clouds(t,salt,0.42)
            shore(270,-u,43,0x356e7b)
            rect(0,329,960,330,slate)
            train(V2(700+186*(1-sq(1-u)),327),1.46,t)
            rect(0,324,960,12,cream)
            for j in 0..<11 {rect(Float(j)*99,351,72,4,0x9b9259)}
            rect(0,0,255,410,night)
            rect(0,0,420,58,night)
            tri(V2(234,51),V2(401,51),V2(234,165),night)
            rect(26,197,186,137,0x283857)
            rect(0,407,960,143,black)
            let x=400+84*e,y:Float=262-61*e+3*sin(4*t)
            line(V2(341,55),V2(341,99),6,black)
            circle(341,118,30,brass);circle(341,118,26,cream)
            line(V2(341,118),V2(341,96),3,black);line(V2(341,118),V2(353,126),3,black)
            // The last letter goes out with the sunrise.
            place(V2(x,y),0.95+e*0.59,-0.11*(1-e))
            rect(-142,-82,284,164,salt)
            tri(V2(-142,82),V2(142,82),V2(0,-14),cream)
            tri(V2(-142,-82),V2(142,-82),V2(0,26),red)
            tri(V2(-131,-82),V2(131,-82),V2(0,17),cream)
            circle(0,12,23,red);ring(0,12,15,3,brass)
            star(V2(0,12),12,cream)
            place(.zero)
        }
    }
}

extension PicturePlane {
    func playbill(_ title:Bool?) {
        blend(0,540,night,0x145060)
        stars(0)
        let ochre=0xf3af49
        if let title {
            if title {
                circle(762,132,91,salt,1,40)
                shore(308,0,58,0x274368)
                viaduct(75,342,161,246,black,0x367182)
                train(V2(862,338),1.53,0)
                water(466,0x142844,0x589a99,0,0.4,35)
            } else {
                circle(718,191,130,ochre,1,40)
                clouds(30,cream,0.48)
                shore(355,0,31,0x276979)
                water(365,0x35798b,mint,0,0.41)
                beacon(V2(802,294),0.9,-1,0.68)
                headland(802,294,0.99)
                boat(V2(656,398),0.9,-0.09,0)
                water(423,0x193653,mint,0,0.58)
            }
            quad(V2(0,0),V2(545,0),V2(504,540),V2(0,540),night)
            line(V2(535,11),V2(496,527),3.4,brass)
            for y:Float in [135,393] {rect(104,y,377,2.3,ochre)}
            star(V2(292,476),17,ochre)
        } else {
            circle(480,273,402,0x114252,1,40)
            for i in 0..<28 {
                let a=Float(i)*tau/28
                tri(V2(480,273),V2(480,273)+dir(a)*682,V2(480,273)+dir(a+0.103)*682,0x297072,0.66)
            }
            for x:Float in [83,877] {
                circle(x,274,70,night);ring(x,274,66,4,cream,36)
                circle(x,274,10,brass)
                for i in 0..<6 {
                    let p=V2(x,274)+dir(Float(i)*tau/6)*38
                    circle(p.x,p.y,14.37,0x47a19d)
                    circle(p.x,p.y+1.9,11.99,0x143947)
                }
            }
            let a=V2(217,59),b=V2(743,59),c=V2(835,272),d=V2(743,481)
            let e=V2(217,481),f=V2(125,272)
            quad(a,b,d,e,black)
            tri(a,e,f,black);tri(b,c,d,black)
            for (p,q) in [(a,b),(b,c),(c,d),(d,e),(e,f),(f,a)] {line(p,q,4.6,brass)}
            for x:Float in [231,729] {star(V2(x,310),22,red)}
            for y:Float in [151,380] {
                rect(252,y,456,2,0x5b9380)
                rect(465,y-8,30,18,black)
                star(V2(480,y),14,cream)
            }
        }
        for x:Float in [14,940] {rect(x,14,5,512,ochre)}
        for y:Float in [14,522] {rect(14,y,931,5,ochre)}
    }
}
