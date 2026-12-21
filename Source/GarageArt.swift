import Foundation
import simd

extension Mesh {
    func serviceBay(_ title: String) {
        let room = t
        defer { t = room }

        let ink = rgb(0x17292c), iron = rgb(0x374849), zinc = rgb(0x92a4a2)
        let petrol = rgb(0x235756), teal = rgb(0x356b65), porcelain = rgb(0xe8dfc9)
        let orange = rgb(0xcc5939), yellow = rgb(0xe8b754), lens = rgb(0xffedca)
        let rubber = rgb(0x252d30)

        // Each wall has its own bench coordinates, with local +Z facing into the bay.
        func wall(_ side: Int) {
            let yaw = Float(side) * .pi / 2
            t = room.moved(V3(-10 * sin(yaw), 0, -10 * cos(yaw)), yaw)
        }
        func plate(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float,
                   _ colour: V3, _ material: Paint = .matte) {
            panel(V3(x-w/2,y-h/2,z), V3(x+w/2,y-h/2,z),
                  V3(x+w/2,y+h/2,z), V3(x-w/2,y+h/2,z), colour, material)
        }
        func slash(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ colour: V3) {
            panel(V3(x,y,z), V3(x+w,y,z), V3(x+w+h*0.35,y+h,z),
                  V3(x+h*0.35,y+h,z), colour)
        }
        for side in 0..<4 {
            wall(side)
            box(V3(0,3.3,-0.12), V3(20.04,6.6,0.24), rgb(0xcfc6b1))
            plate(0,1.16,0.014,20,2.32,petrol)
            plate(0,2.36,0.016,20,0.08,teal)
            box(V3(0,0.10,0.045), V3(19.98,0.2,0.08), ink)
            // Broken colour between the limewashed brick faces; the exposed joints share the backing.
            let bricks = [0xded6c5, 0xe1d9c8, 0xe4dccb, 0xe1d8c5, 0xdcd4c4].map(rgb)
            for row in 0..<16 {
                let y = 2.405 + Float(row)*0.263
                for column in -1..<28 {
                    let x = -10 + Float(column)*0.744 + (row.isMultiple(of: 2) ? 0 : 0.372)
                    let left = max(-9.99, x+0.012), right = min(9.99,x+0.744)
                    guard right > left else { continue }
                    let shade = abs(column*13 + row*17 + row*column + side) % bricks.count
                    plate((left+right)/2, y+0.125, 0.009, right-left, 0.25, bricks[shade])
                }
            }
            for x: Float in [-9.78,-4.95,4.95,9.78] {
                box(V3(x,3.24,0.1), V3(0.2,6.48,0.18), iron, .trim)
                box(V3(x,3.24,0.21), V3(0.32,6.48,0.06), petrol, .trim)
                box(V3(x,0.12,0.18), V3(0.46,0.24,0.39), iron, .metal)
            }
        }

        // Signwriter's fascia and fitted joiner's bench on the long working wall.
        wall(1)
        box(V3(0,3.86,0.13), V3(9.44,1.51,0.19), ink)
        box(V3(0,3.89,0.24), V3(9.30,1.36,0.055), petrol)
        for i in 0..<3 { slash(-4.4 + Float(i)*0.31,3.42,0.280,0.19,0.93,i == 0 ? orange : yellow) }
        label(title.uppercased(), V3(0.62,3.89,0.289), V2(7.06,0.83), 0xffebcb)
        for x: Float in [-2.92,0,2.92] {
            box(V3(x,0.49,0.61), V3(2.83,0.87,0.96), teal, .trim)
            for j in 0..<4 {
                let y = 0.24+Float(j)*0.18
                box(V3(x,y,1.11), V3(2.69,0.148,0.06), petrol)
                box(V3(x,y+0.044,1.155), V3(2.50,0.026,0.045), zinc, .metal)
            }
        }
        box(V3(0,1.00,0.66), V3(9.03,0.14,1.13), rgb(0xaf865c))
        box(V3(0,1.09,0.13), V3(9,0.23,0.12), iron)
        box(V3(-1.12,2.00,0.12), V3(5.81,1.38,0.11), ink)
        box(V3(-1.12,2.00,0.19), V3(5.67,1.24,0.05), rgb(0x647772))
        // Graduated open-jaw spanners hung by their ring ends.
        for j in 0..<8 {
            let x = -3.63+Float(j)*0.37, bottom = 1.48+Float(j)*0.05
            let top: Float = 2.43
            beam(V3(x,bottom,0.255), V3(x+0.06,top,0.255), 0.052,zinc,.metal)
            beam(V3(x,bottom,0.255), V3(x-0.09,bottom-0.09,0.255), 0.052,zinc,.metal)
            beam(V3(x,bottom,0.255), V3(x+0.07,bottom-0.09,0.255), 0.052,zinc,.metal)
        }
        for j in 0..<5 {
            let x = -0.15+Float(j)*0.32
            box(V3(x,2.22,0.26), V3(0.10,0.27,0.09), j < 3 ? orange : yellow)
            box(V3(x,1.93,0.26), V3(0.035,0.36,0.035), zinc,.metal)
        }
        // Cast bench vice with opposed jaws, screw boss and sliding tommy bar.
        box(V3(3.3,1.14,0.81), V3(0.54,0.14,0.47), iron,.metal)
        box(V3(3.3,1.29,0.81), V3(0.44,0.22,0.29), orange)
        for x: Float in [3.07,3.4] {
            box(V3(x,1.40,0.81), V3(0.16,0.32,0.38), orange)
            box(V3(x,1.55,0.81), V3(0.17,0.075,0.40), zinc,.metal)
        }
        axle(V3(2.96,1.30,0.81),0.066,0.23,iron,10,.metal)
        beam(V3(2.85,1.13,0.75),V3(2.85,1.45,0.87),0.036,zinc,.metal)

        // Rolled-steel windows look into the warm inspection room at the back.
        wall(0)
        for x: Float in [-6.97,-2.42,2.42] {
            let width: Float = x < -5 ? 4.00 : 4.50
            box(V3(x,2.99,0.11), V3(width,2.17,0.18), iron)
            for j in 0..<5 {
                let pane = width/5, cx = x-width/2+(Float(j)+0.5)*pane
                plate(cx,3.53,0.215,pane-0.048,0.90,rgb(j % 3 == 1 ? 0xc7ba93 : 0xbab7a3))
                plate(cx,2.54,0.215,pane-0.048,0.97,rgb(j % 3 == 1 ? 0x8a988d : 0x88958c))
            }
            box(V3(x,1.88,0.23), V3(width+0.14,0.12,0.47), zinc)
        }
        box(V3(6.97,1.38,0.10), V3(2.20,2.76,0.19), ink)
        box(V3(6.97,1.32,0.23), V3(1.98,2.62,0.09), teal)
        plate(6.97,1.88,0.29,1.52,0.75,iron)
        plate(6.97,1.88,0.30,1.40,0.63,rgb(0xaab9ac))
        box(V3(6.37,1.07,0.34), V3(0.33,0.05,0.12), zinc,.metal)
        plate(6.97,0.24,0.29,1.88,0.39,zinc,.metal)
        label("STORES",V3(6.97,3.14,0.12),V2(1.85,0.33),0x334846)

        // A closed sectional door with a row of inspection lights.
        wall(2)
        box(V3(0,2.28,0.20), V3(8.28,4.56,0.37), ink)
        for row in 0..<9 {
            let y = 0.255 + Float(row)*0.49
            box(V3(0,y,0.40), V3(7.92,0.469,0.12), rgb(0x78918b),.trim)
            if row == 5 {
                for x: Float in [-2.8,-1.4,0,1.4,2.8] {
                    plate(x,y,0.473,1.15,0.33,ink)
                    plate(x,y,0.484,1.04,0.23,rgb(0xc2c9b5))
                }
            }
        }
        box(V3(0,4.69,0.28),V3(8.51,0.34,0.57),iron)
        for x: Float in [-4.17,4.17] {
            box(V3(x,1.09,0.35), V3(0.24,2.18,0.37), yellow)
            for i in 0..<4 { plate(x,0.32+Float(i)*0.49,0.55,0.24,0.21,ink) }
        }

        // Stock tyres on a low welded rack, with a genuine open centre and faceted shoulders.
        wall(3)
        for x: Float in [-4.3,0.2,4.3] {
            for z: Float in [0.29,1.15] {
                box(V3(x,1.04,z), V3(0.085,2.08,0.085), iron,.metal)
            }
        }
        for y: Float in [0.18,1.19] {
            for z: Float in [0.40,1.04] {
                box(V3(0,y,z), V3(8.7,0.12,0.085), orange)
            }
            for j in 0..<17 where !(j == 3 || (y > 1 && j > 12)) {
                let x = -4.0+Float(j)*0.48, cy = y+0.35
                let profile: [(Float,Float)] = [(-0.177,0.24),(-0.18,0.35),(-0.14,0.413),
                                                 (0.14,0.413),(0.18,0.35),(0.177,0.24)]
                func point(_ row: Int,_ angle: Float) -> V3 {
                    let (dx,r) = profile[row]
                    return V3(x+dx,cy+r*cos(angle),0.72+r*sin(angle))
                }
                for i in 0..<12 {
                    let a = Float(i)*tau/12, b = Float(i+1)*tau/12
                    for k in profile.indices {
                        let next = (k+1)%profile.count
                        panel(point(k,a),point(k,b),point(next,b),point(next,a),
                              k == 2 ? iron*0.73 : rubber,.rubber)
                    }
                }
            }
        }
        label("TYRE FITTING",V3(0,3.42,0.12),V2(4.3,0.54),0x365551)

        t = room
        box(V3(0,6.67,0),V3(20.22,0.18,20.22),rgb(0x5e6e6b))
        for z: Float in [-9.84,-4.95,0,4.95,9.84] {
            box(V3(0,6.42,z),V3(20,0.32,0.11),iron)
            box(V3(0,6.26,z),V3(20,0.075,0.36),teal)
        }
        for x: Float in [-2.8,2.8] {
            for z: Float in [-2.5,2.5] {
                for end: Float in [-1.40,1.40] {
                    box(V3(x,6.28,z+end),V3(0.052,0.62,0.052),zinc,.metal)
                }
                box(V3(x,5.99,z),V3(0.36,0.18,3.74),iron,.metal)
                box(V3(x,5.90,z),V3(0.30,0.055,3.63),porcelain)
                box(V3(x,5.865,z),V3(0.25,0.04,3.54),lens,.lit)
            }
        }
        // Flush painted corner registers and recessed drainage channels.
        func floorMark(_ x: Float,_ z: Float,_ w: Float,_ l: Float,_ y: Float,_ colour: V3) {
            panel(V3(x-w/2,y,z-l/2),V3(x-w/2,y,z+l/2),V3(x+w/2,y,z+l/2),
                  V3(x+w/2,y,z-l/2),colour)
        }
        for side: Float in [-1,1] {
            for end: Float in [-1,1] {
                floorMark(side*2.10,end*3.15,0.10,1.36,0.012,yellow)
                floorMark(side*1.73,end*3.78,0.64,0.10,0.012,yellow)
            }
            for z: Float in [-2.45,0,2.45] {
                floorMark(side*3.40,z,0.24,2.41,0.013,iron)
                for j in 0..<12 {
                    floorMark(side*3.40,z-1.05+Float(j)*0.19,0.165,0.085,0.018,ink)
                }
                for end: Float in [-1,1] {
                    floorMark(side*3.40,z+end*1.16,0.047,0.047,0.019,zinc)
                }
            }
        }
    }
}
