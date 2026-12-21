import Foundation
import simd

extension Canvas {
    func bandBadge(_ key:String,_ x:Float,_ y:Float,_ side:Float)->Bool {
        guard side>0 else {return false}
        let ink=0x182329,cream=0xf1e6c8
        let middle=V2(0.5,0.5)
        func p(_ v:V2)->V2 {V2(x,y)+v*side}
        func stroke(_ a:V2,_ b:V2,_ width:Float,_ color:Int) {
            line(p(a),p(b),width*side,color)
        }
        func dot(_ at:V2,_ rad:Float,_ color:Int,_ segments:Int=10) {
            disc(p(at),rad*side,color,1,segments)
        }
        func patch(_ points:[V2],_ center:V2,_ color:Int) {
            guard let end=points.last else {return}
            let hub=p(center)
            var last=p(end)
            for at in points {
                let next=p(at)
                tri(hub,last,next,color)
                last=next
            }
        }
        func enamel(_ edge:[V2],_ tile:Int,_ rim:Int,_ fill:Int) {
            box(x,y,side,side,ink)
            box(x+0.023*side,y+0.023*side,0.954*side,0.954*side,tile)
            patch(edge,middle,ink)
            patch(edge.map{middle+($0-middle)*0.94},middle,rim)
            patch(edge.map{middle+($0-middle)*0.84},middle,ink)
            patch(edge.map{middle+($0-middle)*0.79},middle,fill)
        }

        switch key {
        case "nettle":
            enamel([V2(0.17,0.13),V2(0.81,0.13),V2(0.90,0.22),V2(0.87,0.70),
                    V2(0.73,0.83),V2(0.50,0.93),V2(0.27,0.83),V2(0.13,0.70),V2(0.10,0.22)],
                   0xb39f73,0xe0c48c,0x294638)
            func leaf(_ base:V2,_ tip:V2,_ width:Float) {
                let axis=tip-base,across=right(unit(axis))*width
                // Teeth point outward and up toward the tip on both halves.
                let teeth:[V2]=[V2(0,0),V2(0.52,0.16),V2(0.38,0.24),V2(0.87,0.34),V2(0.66,0.40),
                                V2(1,0.52),V2(0.70,0.58),V2(0.84,0.67),V2(0.49,0.72),
                                V2(0.56,0.80),V2(0.28,0.84),V2(0,1)]
                let center=base+axis*0.47
                patch(teeth.map{base+axis*$0.y+across*$0.x},center,0xa1b368)
                patch(teeth.map{base+axis*$0.y-across*$0.x},center,0xcbd68b)
                stroke(base,base+axis*0.83,0.013,0x526848)
                for t:Float in [0.32,0.54] {
                    let at=base+axis*t,end=at+axis*0.13
                    stroke(at,end+across*0.51,0.009,0x6c8153)
                    stroke(at,end-across*0.51,0.009,0x78905a)
                }
            }
            stroke(V2(0.49,0.78),V2(0.53,0.42),0.025,0xe5d597)
            leaf(V2(0.50,0.68),V2(0.235,0.43),0.092)
            leaf(V2(0.51,0.61),V2(0.765,0.395),0.087)
            leaf(V2(0.52,0.55),V2(0.53,0.23),0.093)

        case "burdock":
            enamel([V2(0.35,0.08),V2(0.65,0.08),V2(0.90,0.26),V2(0.94,0.51),V2(0.83,0.83),
                    V2(0.62,0.92),V2(0.38,0.92),V2(0.17,0.83),V2(0.06,0.51),V2(0.10,0.26)],
                   0xa37159,0xdfb483,0x52343b)
            func heart(_ base:V2,_ tip:V2,_ width:Float) {
                let axis=tip-base,across=right(unit(axis))*width
                let lobe:[V2]=[V2(0,0.18),V2(0.43,0.01),V2(0.80,0.06),V2(1,0.25),
                               V2(0.93,0.47),V2(0.67,0.69),V2(0.30,0.88),V2(0,1)]
                let center=base+axis*0.39
                patch(lobe.map{base+axis*$0.y+across*$0.x},center,0x839c67)
                patch(lobe.map{base+axis*$0.y-across*$0.x},center,0xaabb77)
                stroke(base+axis*0.18,base+axis*0.85,0.015,0x4e654d)
            }
            func burr(_ center:V2,_ radius:Float) {
                for i in 0..<10 {
                    let a=Float(i)*tau/10
                    let axis=V2(cos(a),sin(a)),side=right(axis)
                    let root=center+axis*(radius*0.76),tip=center+axis*(radius*1.40)
                    tri(p(root+side*0.019),p(root-side*0.019),p(tip),0xe7bd78)
                    stroke(tip,tip+side*0.021-axis*0.013,0.012,0xe7bd78)
                }
                dot(center,radius,0xbd8953,12)
                dot(center+V2(-0.017,-0.014),radius*0.57,0xe7bd78)
                dot(center+V2(-0.019,-0.018),radius*0.23,0x98664c,8)
            }
            let fork=V2(0.51,0.61)
            stroke(fork,V2(0.48,0.79),0.026,0xc9c084)
            stroke(fork,V2(0.378,0.383),0.023,0x9e9f68)
            stroke(fork,V2(0.613,0.333),0.023,0xc9c084)
            heart(V2(0.475,0.58),V2(0.205,0.65),0.102)
            heart(V2(0.54,0.62),V2(0.77,0.70),0.101)
            burr(V2(0.61,0.324),0.074)
            burr(V2(0.375,0.39),0.090)

        case "dandelion":
            box(x,y,side,side,ink)
            box(x+0.023*side,y+0.023*side,0.954*side,0.954*side,0x819b92)
            dot(middle,0.449,ink,28)
            dot(middle,0.422,0xe1c88e,28)
            dot(middle,0.392,ink,28)
            dot(middle,0.372,0x29464f,28)
            let head=V2(0.428,0.415),joint=V2(0.48,0.574),foot=V2(0.44,0.786)
            stroke(head,joint,0.024,0xaabd83)
            stroke(joint,foot,0.024,0xaabd83)
            let leaf=V2(0.421,0.696)
            patch([foot,V2(0.355,0.752),V2(0.371,0.717),V2(0.307,0.719),V2(0.322,0.684),
                   V2(0.264,0.638),V2(0.351,0.647),V2(0.342,0.668),V2(0.408,0.668),
                   V2(0.391,0.692),V2(0.466,0.72)],leaf,0x819c72)
            stroke(foot,V2(0.307,0.655),0.012,0xc6cf91)
            // Leave a gap in the seed clock where the two loose seeds have lifted.
            for i in 1...11 {
                let a=Float(i)*tau/12
                let axis=V2(cos(a),sin(a)),across=right(axis)
                let tip=head+axis*(i%2==0 ? 0.162:0.139)
                stroke(head+axis*0.014,tip,0.012,0xe9e7d2)
                stroke(tip,tip+axis*0.023+across*0.023,0.013,0xfff9e7)
                stroke(tip,tip+axis*0.023-across*0.023,0.013,0xfff9e7)
            }
            dot(head,0.042,0xf5efda)
            dot(head,0.018,0xcab479,8)
            func seed(_ at:V2,_ direction:V2) {
                let lateral=right(direction),stem=at-direction*0.062
                stroke(stem,at,0.014,0xe6d6ac)
                dot(stem,0.014,0xd8bc7c,8)
                stroke(at,at+direction*0.024+lateral*0.025,0.014,0xfff9e7)
                stroke(at,at+direction*0.033,0.014,0xfff9e7)
                stroke(at,at+direction*0.024-lateral*0.025,0.014,0xfff9e7)
            }
            seed(V2(0.65,0.282),V2(0.88,-0.47))
            seed(V2(0.749,0.399),V2(0.78,-0.63))

        case "thistle":
            enamel([V2(0.50,0.067),V2(0.72,0.12),V2(0.87,0.28),V2(0.91,0.49),V2(0.84,0.72),
                    V2(0.67,0.87),V2(0.50,0.94),V2(0.33,0.87),V2(0.16,0.72),
                    V2(0.09,0.49),V2(0.13,0.28),V2(0.28,0.12)],
                   0x948293,0xdec7a3,0x3a384e)
            stroke(V2(0.491,0.79),V2(0.518,0.50),0.026,0xb7b982)
            patch([V2(0.50,0.74),V2(0.38,0.728),V2(0.41,0.699),V2(0.309,0.697),
                   V2(0.339,0.668),V2(0.238,0.601),V2(0.352,0.628),V2(0.336,0.582),
                   V2(0.412,0.639),V2(0.416,0.608),V2(0.46,0.664)],V2(0.416,0.677),0x9eaf7a)
            patch([V2(0.50,0.713),V2(0.55,0.632),V2(0.575,0.66),V2(0.644,0.585),V2(0.637,0.624),
                   V2(0.759,0.572),V2(0.696,0.652),V2(0.738,0.658),V2(0.648,0.685),
                   V2(0.669,0.709),V2(0.583,0.702)],V2(0.592,0.674),0xbbc68d)
            stroke(V2(0.495,0.727),V2(0.334,0.65),0.012,0x526b58)
            stroke(V2(0.51,0.702),V2(0.704,0.611),0.012,0x526b58)
            // One violet crown above a round, armoured green bulb.
            patch([V2(0.394,0.442),V2(0.337,0.358),V2(0.311,0.297),V2(0.371,0.334),
                   V2(0.348,0.244),V2(0.418,0.31),V2(0.418,0.214),V2(0.477,0.292),
                   V2(0.493,0.199),V2(0.533,0.29),V2(0.579,0.209),V2(0.59,0.304),
                   V2(0.656,0.245),V2(0.633,0.335),V2(0.707,0.298),V2(0.676,0.367),
                   V2(0.611,0.448)],V2(0.508,0.384),0xbf77aa)
            stroke(V2(0.433,0.376),V2(0.41,0.298),0.023,0xe3afd0)
            stroke(V2(0.505,0.377),V2(0.502,0.26),0.023,0xe3afd0)
            stroke(V2(0.575,0.374),V2(0.601,0.298),0.023,0xe3afd0)
            patch([V2(0.508,0.589),V2(0.438,0.557),V2(0.399,0.51),V2(0.354,0.409),
                   V2(0.423,0.445),V2(0.412,0.385),V2(0.475,0.423),V2(0.514,0.375),
                   V2(0.55,0.424),V2(0.613,0.382),V2(0.602,0.443),V2(0.663,0.406),
                   V2(0.618,0.513),V2(0.578,0.56)],V2(0.511,0.478),0x859b71)
            for u:Float in [-1,0,1] {
                let tip=V2(0.515+u*0.062,0.464+abs(u)*0.013)
                tri(p(tip),p(tip+V2(-0.025,0.045)),p(tip+V2(0.028,0.033)),0xc3c78b)
            }

        case "kite":
            enamel([V2(0.29,0.115),V2(0.72,0.115),V2(0.93,0.31),V2(0.93,0.68),V2(0.72,0.885),
                    V2(0.29,0.885),V2(0.07,0.68),V2(0.07,0.31)],0x556b79,0xe3bb69,0x263c50)
            let brass=0xedb74c,lit=0xffd679,shadow=0xa96e39,glass=0x203241
            func body(_ along:Float,_ across:Float)->V2 {
                V2(0.472,0.502)+V2(-0.805,0.593)*along+V2(0.593,0.805)*across
            }
            let lamp=body(0.158,0.047)
            patch([lamp,V2(0.67,0.754),V2(0.55,0.806),V2(0.38,0.776)],V2(0.505,0.709),0x416679)
            patch([lamp,V2(0.585,0.783),V2(0.443,0.784)],V2(0.485,0.727),0x5f8290)
            let shaft=V2(0.455,0.437)
            stroke(V2(0.174,0.401),V2(0.815,0.461),0.027,cream)
            stroke(V2(0.333,0.247),V2(0.575,0.623),0.024,0xa1b6b4)
            stroke(V2(0.174,0.401),V2(0.231,0.406),0.028,lit)
            stroke(V2(0.761,0.456),V2(0.815,0.461),0.028,lit)
            stroke(shaft,V2(0.471,0.479),0.039,brass)
            patch([body(-0.082,-0.052),body(-0.295,-0.028),body(-0.310,-0.091),body(-0.361,-0.081),
                   body(-0.34,0.026),body(-0.099,0.047)],body(-0.22,0.006),brass)
            stroke(body(-0.311,-0.074),body(-0.35,0.028),0.018,0xa1b6b4)
            stroke(body(-0.367,-0.036),body(-0.283,-0.013),0.015,0xa1b6b4)
            dot(body(-0.324,-0.026),0.017,lit,8)
            patch([body(-0.273,-0.061),body(-0.257,0.077),body(-0.297,0.068),body(-0.309,-0.052)],
                  body(-0.282,0.004),lit)
            patch([body(-0.117,-0.068),body(-0.063,-0.112),body(0.078,-0.117),body(0.17,-0.082),
                   body(0.22,-0.037),body(0.21,0.053),body(0.148,0.121),body(0.037,0.129),
                   body(-0.075,0.092),body(-0.125,0.045)],body(0.038,0.007),lit)
            patch([body(-0.126,0.028),body(-0.033,-0.008),body(0.135,0.011),body(0.177,0.054),
                   body(0.145,0.111),body(0.039,0.116),body(-0.075,0.083)],body(0.019,0.048),shadow)
            patch([body(-0.09,0.022),body(0.109,0.011),body(0.148,0.057),body(0.098,0.093),
                   body(-0.012,0.091)],body(0.03,0.052),glass)
            patch([body(0.088,-0.102),body(0.157,-0.071),body(0.198,-0.038),body(0.184,-0.009),
                   body(0.102,-0.039),body(0.067,-0.072)],body(0.134,-0.057),glass)
            stroke(body(0.107,-0.074),body(0.173,-0.035),0.015,0x739399)
            // From below, the two skids cross the sides of the painted belly.
            for offset:Float in [-0.132,0.149] {
                stroke(body(-0.041,offset),body(-0.065,offset*0.58),0.021,glass)
                stroke(body(0.093,offset),body(0.065,offset*0.58),0.021,glass)
                stroke(body(-0.107,offset),body(0.159,offset),0.025,0xa3b2a7)
                stroke(body(0.159,offset),body(0.18,offset*0.83),0.024,0xa3b2a7)
            }
            dot(lamp,0.032,glass,10)
            dot(lamp,0.020,cream,10)

        default:
            return false
        }
        return true
    }
}
