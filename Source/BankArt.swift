import Foundation
import simd

extension PennyBank {
    static let basis=Basis(v3(centre,level),yaw)
    static let machine=basis.moved(V3(0,0,cabinetZ))
    static func view(_ eye:V3,_ target:V3,_ fov:Float)->Viewpoint {
        Viewpoint(eye:basis.at(eye),target:basis.at(target),fov:fov)
    }
    static func tableView(_ dip:Float=0)->Viewpoint {
        let t=machine
        return Viewpoint(eye:t.at(V3(0,1.675+dip,0.877)),target:t.at(V3(0,1.125,0.051)),fov:0.91)
    }
}

private let wine=rgb(0x672437),teal=rgb(0x194344),brocade=rgb(0xd7a645)
private let bone=rgb(0xe8d8b8),blackwood=rgb(0x231e20),enamel=rgb(0x236367)
private let brassTrim=rgb(0xb98a45),bulb=rgb(0xffdf9a)
private let whiteMetal=rgb(0xacb3b5)

extension Mesh {
    func pennyBank(_ detail:Int) {
        let room=PennyBank.basis,was=t
        t=room
        defer {t=was}
        if let model=ArtLibrary.shared?["pennybank",min(2,detail)] {drawModel(model,room,ArtPaint())}
        if detail>=2 {
            box(V3(0,1.24,2.865),V3(6.5,2.48,0.04),teal,.window)
            return
        }
        box(V3(0,3.749,3.063),V3(3.343,0.350,0.009),rgb(0xddc495),.stone)
        label("PENNY BANK",V3(0,3.749,3.07),V2(3.31,0.353),0x443528,0xbab099)
        box(V3(0,2.962,3.023),V3(2.46,0.619,0.021),rgb(0x5c192b),.paint)
        box(V3(0,-0.037,0),V3(7,0.074,6),rgb(0x842e40))
        box(V3(0,3.111,0),V3(6.555,0.025,5.59),rgb(0xffe9c0))
        for s:Float in [-1,1] {
            box(V3(2.18*s,0.404,2.587),V3(1.91,0.811,0.435),teal,.paint)
            box(V3(2.18*s,0.816,2.608),V3(1.94,0.046,0.52),blackwood,.paint)
            box(V3(2.18*s,2.076,2.895),V3(1.70,0.048,0.064),teal,.paint)
            box(V3(2.18*s,1.574,2.895),V3(0.041,1.596,0.05),teal,.paint)
            box(V3(2.18*s,2.227,2.89),V3(1.693,0.26,0.018),rgb(0xe8b263),.window)
            for x:Float in [1.675,2.685] {
                box(V3(x*s,2.227,2.895),V3(0.041,0.265,0.064),teal,.paint)
            }
            label(s>0 ? "AMUSEMENTS":"CHANGE",V3(2.18*s,2.227,2.91),V2(1.54,0.208),0x5b2430,0xe8c79d)
        }
        // The two little doors have their own frames and scuffed kick plates.
        for x:Float in [-1.012,1.012] {
            box(V3(x,1.21,2.951),V3(0.057,2.45,0.117),brassTrim,.metal)
        }
        for x:Float in [1.082,0,-1.082] {
            let frame=room.moved(V3(x,0,PennyBank.cabinetZ))
            if let m=ArtLibrary.shared?["tuppence",max(x==0 ? 0:1,detail)] {drawModel(m,frame,ArtPaint())}
            t=frame
            label(x==0 ? "SAFE HARBOUR":x>0 ? "LOW WATER":"BLUE PETER",V3(0,1.77,0.45),V2(0.587,0.118),0x632530,0xf6dfaa)
            if x != 0 {
                box(V3(0,1.159,0.131),V3(0.708,0.704,0.026),rgb(0x312422),.metal)
                for i in 0..<6 {
                    let y=Float(i)*0.099+0.89
                    box(V3(0,y,0.238),V3(0.667,0.060,0.066),rgb(i%2==0 ? 0x9f4735:0xa78b44),.metal)
                    box(V3(0,y+0.026,0.253),V3(0.684,0.013,0.042),brocade,.metal)
                }
                box(V3(0,1.242,0.327),V3(0.52,0.175,0.014),bone)
                label("OUT OF ORDER",V3(0,1.242,0.338),V2(0.499,0.149),0x6e212d,0xeddcaf)
            }
        }
        t=room
        guard detail==0 else {return}
        // Flocked stripes, glazed upper panels and the old bank's brass rail.
        for s:Float in [-1,1] {
            for i in -30...30 {
                let z=Float(i)*0.09
                if s>0 && z > -0.103 && z<1.479 {continue}
                box(V3(3.25*s,1.958,z),V3(0.015,1.922,0.091),rgb(i%2==0 ? 0xd3a479:0xcc845d))
                box(V3(3.243*s,0.495,z),V3(0.031,0.982,0.091),i%6==0 ? blackwood:teal,.paint)
            }
            for h:Float in [0.079,0.986,2.924] {
                func trim(_ z:Float,_ d:Float) {
                    box(V3(3.218*s,h,z),V3(0.076,0.112,d),blackwood,.paint)
                    box(V3(3.174*s,h+0.023,z),V3(0.014,0.027,d),brassTrim,.metal)
                }
                if s<0 {trim(0,5.53)} else {trim(-1.421,2.66);trim(2.105,1.296)}
            }
            for z:Float in [-2.02,-0.68,0.68,2.02] where s>0 {
                box(V3(0.01,3.03,z),V3(6.47,0.16,0.099),rgb(0x492d22),.paint)
            }
            let x=s*1.72
            cylinder(V3(x,2.822,0.73),0.016,0.442,blackwood,8)
            cylinder(V3(x,2.548,0.73),0.269,0.187,teal,18,.paint,top:0.077)
            cylinder(V3(x,2.443,0.73),0.283,0.038,brassTrim,18,.metal)
            cylinder(V3(x,2.414,0.73),0.241,0.028,bulb,18,.lit)
            // Salt-water taffy jars and the can of paper windmills.
            for j in 0..<4 {
                let u=Float(j)*0.36-0.52
                let p=V3(x*1.264+u,0.839,2.644)
                let h=Float(j%3)*0.053+0.192
                let tint=rgb([0xc93748,0xf4c15b,0x2c9081,0xc87446][j])
                cylinder(p+up*(h*0.5),0.12,h,tint,12,.paint)
                cylinder(p+up*(h+0.028),0.119,0.058,tint,12,.paint,top:0.068)
                cylinder(p+up*(h+0.065),0.081,0.034,whiteMetal,12,.metal)
                cylinder(p+up*(h*0.46),0.123,0.083,bone,12)
            }
        }
        // Woven lozenges sit just above the floor. A single shared face per
        // colour hides the joins between the patterned carpet and the sill.
        for i in -5...5 {for j in -4...4 {
            let x=Float(i)*0.565,z=Float(j)*0.56
            func lozenge(_ r:Float,_ h:Float,_ ink:V3) {
                panel(V3(x-r,h,z),V3(x,h,z+r),V3(x+r,h,z),V3(x,h,z-r),ink)
            }
            lozenge(0.268,0.002,rgb(0x411e2e))
            lozenge(0.207,0.003,rgb(0xbf8753))
            lozenge(0.189,0.004,rgb(0x652031))
            lozenge(0.071,0.005,rgb(0x983e3c))
        }}
        box(V3(0,0.005,2.873),V3(2.02,0.018,0.211),brassTrim,.metal)
        box(V3(0,0.009,2.305),V3(1.80,0.018,0.787),teal)
        for j in 0..<11 {box(V3(0,0.019,2.02+Float(j)*0.057),V3(1.68,0.004,0.018),blackwood)}
        box(V3(0,2.37,-1.828),V3(3.32,0.085,0.204),teal,.paint)
        box(V3(0,2.319,-1.819),V3(3.17,0.034,0.113),bulb,.lit)
        // Original strongroom with a clover of steel dogs and a key escutcheon.
        t=room.moved(V3(-2.407,0,-2.113))
        let surround=t
        box(V3(0,1.153,-0.557),V3(1.668,2.306,0.188),teal,.metal)
        box(V3(0,1.153,-0.457),V3(1.332,2.037,0.014),rgb(0x172d2f),.metal)
        for s:Float in [-1,1] {
            box(V3(s*0.739,1.153,-0.225),V3(0.19,2.306,0.54),teal,.metal)
            box(V3(s*0.667,1.135,0.02),V3(0.045,2.101,0.072),brassTrim,.metal)
            for y:Float in [0.386,0.572,0.883,1.479,1.996] {
                box(V3(s*0.649,y,-0.018),V3(0.081,0.061,0.114),whiteMetal,.metal)
            }
            box(V3(0,1.145+s*1.075,-0.224),V3(1.363,0.143,0.52),teal,.metal)
            box(V3(0,1.114+s*1.03,0.014),V3(1.375,0.05,0.048),brassTrim,.metal)
        }
        for y:Float in [0.569,1.097,1.968] {
            box(V3(0,y,-0.245),V3(1.311,0.062,0.414),teal,.metal)
            box(V3(0,y+0.014,-0.041),V3(1.311,0.044,0.019),brassTrim,.metal)
        }
        t=surround.moved(V3(0,1.889,-0.289))
        cylinder(V3(0,0.024,0),0.103,0.079,brassTrim,16,.metal,top:0.147)
        cylinder(V3(0,-0.021,0),0.099,0.019,bulb,16,.lit)
        // Change booth facing across the room. The red receiver hangs up wrong.
        t=room.moved(V3(-2.895,0,0.46),pi/2)
        box(V3(0,0.516,0),V3(1.734,1.032,0.715),teal,.paint)
        for x:Float in [-0.82,-0.63,0.63,0.82] {
            box(V3(x,1.31,0.272),V3(0.063,2.62,0.09),brassTrim,.metal)
        }
        box(V3(0,1.071,0.072),V3(1.813,0.079,0.896),rgb(0x6b3b29),.paint)
        box(V3(0,2.376,0),V3(1.775,0.32,0.791),wine,.paint)
        label("CHANGE",V3(0,2.376,0.402),V2(1.531,0.239),0xffdea9,0x661b30)
        for x:Float in [-0.49,0.49] {
            for j in 0..<5 {cylinder(V3(x+Float(j)*0.082*(x<0 ? -1:1),1.66,0.242),0.014,1.12,brassTrim,6,.metal)}
        }
        let red=rgb(0xad2923)
        box(V3(0.051,1.178,0.26),V3(0.336,0.135,0.28),red,.paint)
        cylinder(V3(0.051,1.249,0.24),0.103,0.021,blackwood,14)
        for j in 0..<10 {cylinder(v3(dir(Float(j)*tau/10)*0.076+V2(0.051,0.24),1.263),0.014,0.008,bone,7)}
    }
}

private let winStrokes:[[V2]]=[
    [V2(1.095,0.21),V2(0.921,-0.21),V2(0.702,0.106),V2(0.49,-0.21),V2(0.329,0.21)],
    [V2(0.178,0.21),V2(-0.187,0.21)], [V2(0.0,0.21),V2(0.0,-0.21)],
    [V2(0.178,-0.21),V2(-0.187,-0.21)],
    [V2(-0.41,-0.21),V2(-0.41,0.21),V2(-1.009,-0.21),V2(-1.009,0.21)]
]

extension Mesh {
    func liveArcade(_ g:Game,_ cam:Viewpoint) {
        let was=t,room=PennyBank.basis,time=g.visible.clock,b=g.change
        defer {t=was}
        let d2=distance_squared(xz(cam.eye),PennyBank.centre)
        let close=d2<sq(28)
        t=room
        // The chase follows the letters in reading order.
        var j=0
        for letter in winStrokes {
            for i in 1..<letter.count {
                let a=V3(letter[i-1].x,letter[i-1].y+2.966,3.075)
                let z=V3(letter[i].x,letter[i].y+2.966,3.075)
                beam(a,z,0.096,rgb(0xdb6c29),.paint,0.083)
                if d2<sq(80) {
                    let n=Int(round(distance(a,z)/0.08))
                    for k in 0..<n {
                        let at=lerp(a,z,Float(k)/Float(n))+V3(0,0,0.055)
                        let on=(j-Int(time*14))&7 != 0
                        box(at,V3(0.048,0.048,0.044),on ? bulb:brocade,on ? .lit:.paint)
                        j+=1
                    }
                }
            }
        }
        let height:Float=2.467*(1-(b.front ? b.doorLift:0))
        if height>0.01 {
            let top:Float=2.471
            box(V3(0,top-0.5*height,2.905),V3(2.035,height,0.072),rgb(0x2b5758),.metal)
            if close {
                for i in 0...Int(height/0.103) {
                    box(V3(0,top-height+Float(i)*0.103,2.929),V3(2.036,0.021,0.054),rgb(0x4f7874),.metal)
                }
                box(V3(0,top-height,2.907),V3(2.052,0.052,0.122),brassTrim,.metal)
                if height>1.46 {
                    box(V3(0,top-height+1.207,2.961),V3(1.547,0.239,0.015),bone)
                    label("OPEN BY ARRANGEMENT",V3(0,top-height+1.207,2.978),V2(1.476,0.209),0x60262e,0xead5ad)
                }
            }
        }
        for i in 1...2 where b.shut(i) {
            t=i==1 ? room.moved(V3(3.382,0,0.69),pi/2):room.moved(V3(2.25,0,-2.911),pi)
            box(V3(0,1.147,0),V3(1.548,2.293,0.068),i==1 ? wine:teal,.paint)
            if close {
                for x:Float in [0.681,0,-0.681] {box(V3(x,1.145,0.051),V3(0.089,2.279,0.063),blackwood,.paint)}
                for y:Float in [0.122,0.95,2.193] {box(V3(0,y,0.057),V3(1.469,0.127,0.065),blackwood,.paint)}
                box(V3(-0.559,1.129,0.117),V3(0.142,0.083,0.098),brassTrim,.metal)
                if i==1 {label("CALL NEXT DOOR",V3(0,1.557,0.104),V2(1.108,0.237),0x3a3e33,0xf2e2be)}
                else {label("YARD",V3(0,1.619,-0.041),V2(0.683,0.242),0xffdfa9,0x213f3c,back:true)}
            }
        }
        if !close {return}
        if g.visible.answering<=0.01 {redHandset(.identity,0)}
        moneySafe(g.visible)
        t=room.moved(V3(-1.166,1.348,3.124))
        box(.zero,V3(0.223,0.472,0.121),enamel,.metal)
        box(V3(0,0.176,0.067),V3(0.171,0.092,0.024),brocade,.paint)
        label("MAIN",V3(0,0.176,0.081),V2(0.156,0.074),0x241d1b,0xdeb153)
        let a=V3(0,-0.049,0.072),z=V3(0,b.front ? -0.213:0.099,0.18)
        beam(a,z,0.038,brassTrim,.metal)
        axle(z,0.038,0.169,rgb(0xcc3427),10,.paint)
        if d2>sq(10) || dot(PennyBank.machine.p-cam.eye,cam.forward) < -1.82 {return}
        t=PennyBank.machine
        movingHarbour(b,cam,time)
    }
    private func movingHarbour(_ b:BankRoom,_ cam:Viewpoint,_ time:Float) {
        let cabinet=t,sea=b.bank
        let visible=distance_squared(cam.eye,cabinet.p)<sq(4.85)
        let rear=sea.upperBackZ,lip=sea.upperLipZ
        let dark=rgb(0x18292d),bright=rgb(0xe0b77b)
        box(V3(0,0.835,0.028),V3(0.69,0.05,0.464),blackwood,.metal)
        box(V3(0,0.934,(rear+sea.paddleZ)*0.5),V3(0.687,0.145,sea.paddleZ-rear),teal,.paint)
        box(V3(0,0.998,(rear+lip)*0.5),V3(0.689,0.022,lip-rear),dark,.metal)
        box(V3(0,0.996,lip-0.004),V3(0.688,0.023,0.008),brassTrim,.metal)
        box(V3(0,0.846,0.256),V3(0.688,0.026,0.008),brassTrim,.metal)
        box(V3(0,1.071,rear),V3(0.688,0.124,0.01),dark,.metal)
        box(V3(0,0.909,sea.paddleZ),V3(0.683,0.052,0.003),brassTrim,.metal)
        for s:Float in [-1,1] {box(V3(s*0.35,1.008,0.013),V3(0.014,0.332,0.584),whiteMetal,.metal)}
        box(V3(0,1.548,-0.019),V3(0.686,0.019,0.032),blackwood,.metal)
        let x=sea.aimX
        box(V3(x,1.529,-0.013),V3(0.055,0.062,0.047),teal,.paint)
        for s:Float in [-1,1] {
            box(V3(x+s*0.019,1.421,-0.013),V3(0.0045,0.178,0.011),brassTrim,.metal)
        }
        box(V3(x,1.338,-0.01),V3(0.043,0.008,0.014),bulb,.lit)
        for s:Float in [-1,1] {
            for k in 0..<9 {
                let z:Float=[0.404,0.383,0.374,0.370,0.368,0.372,0.379,0.394,0.417][k]
                let step=(k+Int(time*10))%9
                let hit=sea.lampLit && b.entry != nil
                if hit || step<3 {
                    box(V3(s*0.455,0.889+0.0864*Float(k),z+0.002),V3(0.018,0.018,0.011),hit ? rgb(0x83fff1):bulb,.lit)
                }
            }
        }
        t=cabinet
        let coppers=[0xc66a36,0xd48744,0xad5832,0x994223,0xdf9955,0xb56434,0xe5ad72,0xbd643d].map(rgb)
        harbourPicture(sea,time)
        if !visible {
            box(V3(0,1.012,(lip-0.053)*0.5),V3(0.656,0.009,lip+0.052),rgb(0xb76c43),.metal)
            box(V3(0,0.865,(0.26+sea.paddleZ)*0.5),V3(0.656,0.009,0.26-sea.paddleZ),rgb(0xb76c43),.metal)
        }
        sea.visitTokens { coin in
            let key=coin.isKey
            let copper=coppers[(coin.id*19+coin.id/9)&7]
            t=cabinet.moved(coin.centre,coin.yaw,coin.pitch)
            if !key {
                if visible {self.stampedPenny(copper,coin.place == .chute || coin.place == .transfer || coin.place == .trench)}
                return
            }
            cylinder(.zero,coin.radius,coin.thickness,bright,18,.metal)
            if key {
                cylinder(V3(0,0.0027,0),0.02,0.001,rgb(0x13776a),18,.paint)
                let gem=rgb(0xffdd6c)
                cylinder(V3(-0.008,0.0042,0),0.0068,0.002,gem,10,.lit)
                cylinder(V3(-0.008,0.0055,0),0.0035,0.001,teal,9)
                box(V3(0.005,0.0041,0),V3(0.022,0.002,0.003),gem,.lit)
                for x:Float in [0.008,0.014] {box(V3(x,0.0041,0.003),V3(0.002,0.002,0.007),gem,.lit)}
                cylinder(V3(0,-0.003,0),0.019,0.001,teal,18,.paint)
                if coin.tagRevealed {
                    t=cabinet.moved(coin.centre)
                    cylinder(V3(0,0.0037,0),0.019,0.0007,teal,18,.paint)
                    tinyTag()
                }
            }
        }
        t=cabinet
    }
}

private extension Mesh {
    // A reeded face carries two little signed coordinates in the spare
    // vertex channels. No texture atlas, lookup or animation per coin.
    func stampedPenny(_ copper:V3,_ flying:Bool) {
        let r=HarbourCabinet.coinRadius,half=HarbourCabinet.coinThickness*0.5
        let top=t.p+t.y*half,bottom=t.p-t.y*half,ink=copper*0.46
        let x=t.x*r,z=t.z*r
        let sides=12,ring=ringTables[sides]
        func face(_ p:V3,_ a:V2)->Vertex {
            var pt=Vertex(p,t.y,copper,Paint.penny.rawValue)
            pt.normal.w=Int16(a.x*31999);pt.tint.w=UInt8(clamp(127.5+a.y*127.5,0,255))
            return pt
        }
        var previous=face(top+z,V2(0,1)),last=z
        let centre=face(top,.zero)
        for k in 1...sides {
            let next=x*ring[k].x+z*ring[k].y
            let pt=face(top+next,ring[k])
            v.append(centre);v.append(previous);v.append(pt)
            if flying || dot(next+last,PennyBank.machine.z)>0 {
                quad(bottom+last,bottom+next,top+next,top+last,ink,.metal)
            }
            if flying {tri(bottom,bottom+next,bottom+last,copper*0.72,.metal,normal:-t.y)}
            previous=pt;last=next
        }
    }
    func tinyTag() {
        // The MUM stamp is on the reverse. 13 mm capitals at 1:1.
        let letters=["10101 10001 10101","11111 10001 11111","10101 10001 10101","10001 10001 10001","10001 01110 10001"]
        for (i,line) in letters.enumerated() {
            for (j,c) in line.enumerated() where c=="1" {
                let x=Float(8-j)*0.00187,z=Float(i-2)*0.00212
                box(V3(x,0.00451,z),V3(0.00193,0.00053,0.00214),bulb,.lit)
            }
        }
    }

    func harbourPicture(_ sea:SafeHarbour,_ time:Float) {
        let root=t
        defer {t=root}
        // A cut-paper harbour, in four layers. The blue boat rocks with
        // the crank. The lighthouse sector marks the actual release window.
        let a=sea.phase*tau,lamp=sea.lampLit
        let sky=rgb(0x133454),cream=rgb(0xa59067),rust=rgb(0xa52b29)
        box(V3(0,1.36,-0.298),V3(0.723,0.533,0.008),sky,.paint)
        func disc(_ p:V3,_ r:Float,_ color:V3,_ m:Paint = .matte) {
            let prior=t;t=prior.moved(p,0,-pi/2)
            cylinder(.zero,r,0.003,color,16,m);t=prior
        }
        disc(V3(0.197,1.386,-0.286),0.057,rgb(0xb78054),.paint)
        for (i,s) in [V2(-0.115,1.381),V2(-0.153,1.397),V2(0.136,1.423)].enumerated() {
            let w=Float(i)*0.002+0.012
            for d:Float in [-1,1] {
                beam(V3(s.x,s.y,-0.279),V3(s.x+w*d,s.y+0.005,-0.279),0.003,bone)
            }
        }
        for i in 0..<23 {
            let u=Float(i),x=u*0.032-0.352
            let top=1.204+0.066*sin(u*0.179+2.109)*sin(u*0.079-2.109)
            let y=top+0.012*cos(u*2.75)
            let col=rgb([0x47757a,0x92654a,0x376368,0xce9166][i%4])
            box(V3(x,y-0.088,-0.268),V3(0.033,0.176,0.021),col)
            let z:Float = -0.252
            tri(root.at(V3(x-0.017,y,z)),root.at(V3(x+0.017,y,z)),root.at(V3(x,y+0.021,z)),teal)
            if i%3 != 0 {box(V3(x,y-0.014,-0.253),V3(0.009,0.011,0.006),bulb,.lit)}
        }
        let water=rgb(0x18767c)
        box(V3(0,1.132,-0.239),V3(0.709,0.13,0.017),water,.paint)
        for j in 0...2 {
            for k in 0...16 {
                let x=Float(k-8)*0.041
                let y=1.162+Float(j)*0.019+cos(Float(k)*1.7+a+Float(j))*0.004
                let z:Float = -0.18-Float(j)*0.017
                disc(V3(x,y,z),0.023,j==0 ? sky:j==1 ? rgb(0x449b91):cream,.paint)
            }
        }
        // Granite stack with a banded tower, gallery and lantern room.
        t=root.moved(V3(-0.224,1.19,-0.181))
        cylinder(V3(0,0.017,0),0.079,0.06,teal,8,.matte,top:0.055)
        for i in 0..<5 {
            let r=0.035-Float(i)*0.0033
            cylinder(V3(0,0.061+Float(i)*0.029,0),r,0.029,i%2==1 ? rust:bone,12,.paint,top:r-0.0033)
        }
        cylinder(V3(0,0.194,0),0.037,0.011,brassTrim,12,.metal)
        cylinder(V3(0,0.218,0),0.022,0.038,lamp ? rgb(0xe6fd72):rgb(0x170f0a),12,lamp ? .lit:.metal)
        for j in 0..<5 {cylinder(v3(dir(tau*Float(j)/5)*0.026,0.218),0.0018,0.041,teal,5)}
        cylinder(V3(0,0.253,0),0.032,0.031,rust,12,.paint,top:0.002)
        if lamp {
            for k in 0...11 {
                let u=Float(k)*pi/6
                beam(V3(dir(u)*0.038,0)+V3(0,0.218,0.032),V3(dir(u)*0.062,0)+V3(0,0.218,0.032),0.003,bulb,.lit)
            }
        }
        // The boat sits over the KEY at the start. A string and tiny flag
        // are separate from the mast, like the wind-up toys at a pier.
        t=root.moved(V3(0.051+0.007*sin(a),1.209+0.004*cos(a),-0.165),0,0,0.079*sin(a))
        panel(V3(-0.069,-0.022,0),V3(0.052,-0.022,0),V3(0.093,0.012,0),V3(-0.085,0.012,0),rgb(0x216fba),.paint)
        box(V3(0,0.014,0.003),V3(0.181,0.007,0.011),bone,.paint)
        box(V3(0.021,0.037,0.001),V3(0.061,0.042,0.021),rgb(0x4c9dce),.paint)
        box(V3(0.021,0.058,0.008),V3(0.071,0.007,0.024),bone)
        for i in -1...1 {box(V3(0.021+Float(i)*0.018,0.042,0.015),V3(0.012,0.015,0.005),sky)}
        box(V3(-0.033,0.066,0),V3(0.005,0.108,0.005),brassTrim,.metal)
        beam(V3(-0.033,0.115,0),V3(0.067,0.017,0),0.0021,cream)
        tri(t.at(V3(-0.034,0.118,0)),t.at(V3(-0.063,0.108,0)),t.at(V3(-0.034,0.097,0)),rust,.paint)
        for x:Float in [-0.045,-0.008,0.028] {disc(V3(x,-0.003,0.005),0.0064,blackwood)}
    }
}

extension Mesh {
    func pennyPeople(_ g:Game,_ cam:Viewpoint,_ passengers:BankPassengers) {
        let c=g.catalog,s=g.visible,t0=s.clock,eye=xz(cam.eye)
        let before=t
        defer {t=before}
        func actor(_ name:String,_ p:V2,_ yaw:Float,_ glance:Float=0,_ speed:Float=0,_ stick:Bool=false,_ signal:Float=0,_ book:Bool=false) {
            let d=distance_squared(p,eye),win=name != "keast"
            guard d<sq(67),let m=ArtLibrary.shared?[name,d<sq(19) ? 0:1] else {return}
            let floor=c.contactY(p)+0.009
            let root=Basis(v3(p,floor),yaw)
            let scale:Float=win ? 0.924:0.987
            // The cardigan has a narrow back vent. Use smaller steps and
            // animate from distance across the road so a hold plants both feet.
            let with=speed>0.13 ? (win ? min(0.443,speed*0.66):speed*0.71):0
            let phase:Float
            if win,with>0,let lane=c.keastLane {
                phase=distance(lane.frame.point(KeastCrossing.winVerge),p)*tau/0.637
            } else {phase=t0*5.88}
            let hands:OpeHand?=stick ? .stick(signal,book):nil
            pose(m,root.scaled(V3(repeating:scale)),phase,with,0,ArtPaint(),t0,glance,
                 nil,nil,false,nil,win ? .win:.keast,win ? 17:23,false,nil,1,0,false,nil,hands)
        }
        let job=s.penny
        if distance_squared(eye,PennyBank.centre)<sq(82) {
            let own=s.pennyBook?.paid ?? 0
            if job?.lockedOut != true {
                let indoors=job?.hand != nil && (s.job?.reply==1 || job?.stage != .cabinet)
                let spots=indoors ? PennyBank.point(2.393,-0.597):PennyBank.point(2.881,3.789)
                let facing=PennyBank.yaw+(indoors ? -1.70:-0.368)
                let diff=angle(yawOf(s.pos-spots)-facing)
                let look=clamp(diff,-0.82,0.82)*(1-ease(2,9,distance(s.pos,spots)))
                let noCoat=job?.stage == .keys && job!.waited>2 || own != 0
                actor(noCoat ? "wincardy":"wincopper",spots,facing+look*0.45,look*0.52)
            }
        }
        if case .outside(let win)=passengers.win {
            actor("wincardy",win.p,win.yaw,win.glance,win.speed)
        }
        guard let lane=c.keastLane,distance_squared(lane.footGate,eye)<sq(81) else {return}
        guard let beat=g.keastEndingPose(job) else {return}
        let host=beat.keast
        let closing=job?.stage == .ending
        let money=job?.money==true
        let showing=money && closing && beat.greeting
        actor("keast",host.p,host.yaw,host.glance,host.speed,true,host.signal,showing)
        if case .crossing=passengers.win,let win=beat.win,closing || job?.stage == .delivery {
            actor("wincardy",win.p,win.yaw,win.glance,win.speed)
        }
        if closing {
            let p=lane.frame.point(money ? V2(5.78,0.14):V2(8.29,0.49))
            let yaw=money ? yawOf(host.p-p):yawOf((beat.win?.p ?? host.p)-p)
            let offer=money && !showing
            let m=Basis(v3(p,c.contactY(p)+0.007),yaw)
            human(m.p,yaw,0,0,0,1.02,hero:true,time:t0,glance:0.215*sin(1.75*t0),prop:offer ? .book:nil)
        }
    }
}

// The same two-bone reach used on Jo's steering wheel and the hanging strap
// in the Pennine. Keep props attached to the palm as the shoulders turn.
enum OpeHand {
    case book,stick(Float,Bool),handset(Float),newspaper(SellerLife.Activity)
    var dip:Float {if case .newspaper(let hands)=self {return hands.bend};return 0}
    func draw(_ mesh:Mesh,_ side:Float,_ upper:ArtPart,_ sleeve:ArtPart,_ chest:Basis,
              _ pivot:V3,_ root:Basis,_ paint:ArtPaint,_ time:Float,_ walking:Float)->Bool {
        let old=mesh.t
        defer {mesh.t=old}
        let left=side<0
        let origin=chest.moved(-pivot)
        let pump=sin(5.88*time)*walking
        let hand:V3
        var bend=V3(0.54*side,-1,-0.27)
        switch self {
        case .newspaper(let hands):
            return hands.arm(mesh,side,upper,sleeve,chest,pivot,root,paint)
        case .handset(let level):
            guard !left else {return false}
            hand=lerp(V3(0.15,1.112,0.43),V3(0.196,1.495,0.032),level)
            bend=V3(0.31,-0.775,0.652)
            mesh.redHandset(origin.moved(hand),level)
        case .book:
            guard !left else {return false}
            hand=V3(0.124,1.13+0.017*sin(time*2.1),0.434)
            mesh.redBook(origin.moved(hand+V3(0,0.067,0.064),0.11,0.067))
        case .stick(let signal,let reading):
            if left {
                hand=V3(-0.34,1.076+signal*0.174+0.054*abs(pump),0.204+signal*0.176)
                // Rotate the painted disc towards the length of the lane.
                let lean=0.064+signal*0.106+0.121*pump
                let lift=signal*0.154+0.064*walking
                let stem=root.moved(V3(-0.34,0.026+lift,hand.z+lean),0.15+1.27*signal,0.035+0.09*pump,lean)
                let grip=stem.moved(V3(0,1.05,0))
                var fitted=stem
                fitted.p+=origin.at(hand)-grip.p
                mesh.patrolSign(fitted)
            } else if reading {
                hand=V3(0.122,1.173+0.031*sin(time*2.524),0.321)
                mesh.redBook(origin.moved(hand+V3(0,0.059,0.044),pi,-0.44))
            } else if signal>0.003 {
                let wave=V3(0.55,1.381+sin(time*4.42)*0.072,0.247)
                hand=lerp(V3(0.247,0.793,0.086),wave,signal)
                bend=V3(0.475,-1,-0.63)
            } else {return false}
        }
        let ik=Reach(upper.pivot,hand,bend,length(upper.pivot-sleeve.pivot),0.356,V3(0,0,1))
        mesh.drawPart(upper,origin.applied(to:ik.upper),paint)
        mesh.drawPart(sleeve,origin.applied(to:ik.lower),paint)
        return true
    }
}

private extension Mesh {
    func redBook(_ pos:Basis) {
        t=pos
        box(.zero,V3(0.259,0.028,0.169),wine,.paint)
        box(V3(0.003,0.003,0.002),V3(0.249,0.023,0.169),bone)
        box(V3(0,0.018,0),V3(0.261,0.007,0.17),wine,.paint)
        box(V3(-0.123,0.001,0),V3(0.014,0.044,0.172),rgb(0x9b513a),.paint)
        for x:Float in [-0.094,0.094] {
            box(V3(x,0.022,0),V3(0.002,0.001,0.119),brassTrim,.metal)
        }
        t=t.moved(V3(0,0.023,0),pi,-pi*0.5)
        label("PENNY BANK",.zero,V2(0.157,0.035),0xffdc92,0x702632)
    }
    func patrolSign(_ stem:Basis) {
        guard let model=ArtLibrary.shared?["crossingstick",0] else {return}
        drawModel(model,stem,ArtPaint())
        // Leave the pressed steel backing, clamps and saddle visible.
        t=stem
        box(V3(0,1.728,0.015),V3(0.347,0.049,0.005),blackwood)
        label("STOP",V3(0,1.814,0.018),V2(0.237,0.076),0x30281c,0xf1db72)
        label("CHILDREN",V3(0,1.655,0.018),V2(0.266,0.05),0x30281c,0xf1db72)
    }
    func redHandset(_ at:Basis,_ lift:Float) {
        let red=rgb(0xad2923)
        let cradle=PennyBank.basis.moved(V3(-2.895,0,0.46),pi/2)
        let laidDown=cradle.moved(V3(0.019,1.341,0.192))
        let swing=ease(0,1,lift)
        var curve=lerp(laidDown.p,at.p,swing)
        curve.y+=0.135*sin(pi*swing)
        let startYaw=PennyBank.yaw+pi/2
        let turn=angle(yawOf(xz(at.z))+0.26-startYaw)
        t=Basis(curve,startYaw+turn*swing,0.403*swing,-1.445*swing)
        box(.zero,V3(0.369,0.048,0.065),red,.paint)
        for x:Float in [-0.166,0.166] {
            cylinder(V3(x,-0.042,0),0.061,0.108,red,12,.paint,top:0.039)
            cylinder(V3(x,-0.098,0),0.061,0.016,blackwood,12,.paint)
            cylinder(V3(x,-0.109,0),0.049,0.01,red,12,.paint)
            for k in 0..<7 {cylinder(v3(dir(Float(k)*tau/7)*0.031+V2(x,0),-0.115),0.003,0.005,blackwood,5)}
        }
        let tip=t.at(V3(0.166,-0.034,0)),tail=cradle.at(V3(0.192,1.168,0.274))
        t = .identity
        var last=tail
        let curveMid=cradle.at(V3(0.351,1.16,0.62))
        for j in 1...56 {
            let u=Float(j)/56
            var q=lerp(lerp(tail,curveMid,u),lerp(curveMid,tip,u),u)
            q.y-=sin(u*pi)*swing*0.366
            let phase=u*13*tau
            q+=V3(cos(phase),sin(phase),0)*0.008
            beam(last,q,0.0076,blackwood);last=q
        }
    }
}

extension Run {
    var answering:Float {
        guard let b=penny,b.stage == .safe,b.waited<40,PennyBank.inside(pos) else {return 0}
        return ease(0,0.59,b.waited)*(1-ease(0.21,0.72,distance(pos,PennyBank.phone)))*(1-ease(37,39,b.waited))
    }
}

extension Mesh {
    func moneySafe(_ s:Run) {
        let body=PennyBank.basis.moved(V3(-2.407,0,-2.113))
        let b=s.penny
        let opened=(b?.stage.rawValue ?? 0)>=OpeStage.ledger.rawValue
        let early=b?.stage == .ledger || (b?.stage == .keys && (b?.prior.paid ?? 0)>0)
        let elapsed=opened ? (early ? b?.waited ?? 0:4):0
        let spin=ease(0,0.625,elapsed)*pi*1.436
        let lower=ease(0.58,1.889,elapsed)
        if lower>0 && b?.lockedOut != true {
            // The only things left in the strongroom.
            if b?.stage == .ledger && b?.page==nil {
                redBook(body.moved(V3(-0.107,1.144,-0.17),0.107))
                t=body.moved(V3(-0.107,1.185,-0.135),0.107)
                label("PENNY BANK",.zero,V2(0.225,0.043),0xffdb82,0x722230)
            }
            let nail=body.moved(V3(0.246,1.585,-0.327))
            t=nail
            beam(V3(0,0,-0.123),.zero,0.022,whiteMetal,.metal)
            let swing=sin(s.clock*4.9)*0.049
            t=nail.moved(V3(0,-0.034,-0.028),0.22,swing)
            for i in 0..<13 {
                let a=dir(Float(i)*tau/13)*0.038,b=dir(Float(i+1)*tau/13)*0.038
                beam(V3(a.x,a.y,0),V3(b.x,b.y,0),0.009,brassTrim,.metal)
            }
            let hook=t
            for n:Float in [-1,1] {
                t=hook.moved(V3(n*0.021,-0.063,n*0.004),0,0,0.31*n+swing)
                box(.zero,V3(0.048,0.069,0.012),n<0 ? blackwood:wine,.paint)
                box(V3(0,-0.072,0),V3(0.014,0.093,0.008),whiteMetal,.metal)
                for i in 0..<3 {
                    box(V3(0.007,-0.08-Float(i)*0.014,0),V3(0.018,0.008,0.009),whiteMetal,.metal)
                }
            }
            t=body
            box(V3(0.235,1.692,-0.414),V3(0.324,0.092,0.022),bone,.paint)
            label("CARLAND",V3(0.235,1.692,-0.401),V2(0.268,0.052),0x30261c,0xfde4b0)
        }
        if lower>=1 {return}
        // A steel drop shutter driven into the floor by the weight of the dogs.
        t=body.moved(V3(0,-2.395*lower,0))
        box(V3(0,1.115,0.059),V3(1.244,2.005,0.047),enamel,.paint)
        box(V3(0,1.924,0.089),V3(1.05,0.168,0.016),brassTrim,.metal)
        label("STRONG ROOM",V3(0,1.924,0.103),V2(0.98,0.133),0x312626,0xd5af77)
        let vault=t
        for s:Float in [-1,1] {
            box(V3(0.637,1.114+s*0.6,0.091),V3(0.156,0.258,0.159),whiteMetal,.metal)
        }
        t=vault.moved(V3(0,1.22,0.117),0,-pi/2).moved(.zero,spin)
        cylinder(.zero,0.366,0.102,brassTrim,24,.metal)
        cylinder(V3(0,0.063,0),0.319,0.028,teal,24,.metal)
        cylinder(V3(0,0.092,0),0.085,0.102,whiteMetal,12,.metal)
        for j in 0..<6 {
            let f=dir(Float(j)*tau/6)
            beam(V3(0,0.117,0),v3(f*0.295,0.101),0.041,whiteMetal,.metal)
            cylinder(v3(f*0.294,0.105),0.048,0.073,brassTrim,9,.metal)
        }
        t=vault
        box(V3(-0.432,0.893,0.098),V3(0.151,0.25,0.027),brassTrim,.metal)
        box(V3(-0.432,0.887,0.119),V3(0.036,0.112,0.036),blackwood)
    }
}

/// Exactly one rendering location for Win during the escape. The ordinary
/// pavement and crossing rigs keep ownership before and after the drive.
struct BankPassengers {
    enum Win {
        case outside(KeastCrossing.Actor), car(Pillion), crossing
    }
    let win:Win?
    let cargo:Bool

    init(_ g:Game,_ s:Run) {
        guard let run=s.penny,run.lockedOut else {win=nil;cargo=false;return}
        cargo=true
        win=Self.win(g,s,run)
    }

    var rider:Pillion? {
        if case .car(let rider)=win {return rider}
        return nil
    }

    private static func win(_ g:Game,_ s:Run,_ run:ChangeRun)->Win? {
        func parkedCar()->Parked? {s.parked.first{$0.id==PennyBank.car}}
        if run.stage == .escape || run.stage == .yard {
            guard let parked=parkedCar() else {return nil}
            if let door=nearside(g,s,parked) {
                return .outside(KeastCrossing.Actor(p:door.p,yaw:parked.yaw+0.595))
            }
            // For an overflow bay with its left door against a wall or a
            // parked car, Win is already on board when Jo reaches the yard.
            return .car(Pillion(17,1,win:true))
        }
        guard run.money==false else {return nil}
        if run.stage == .driving,let car=s.car,car.id==PennyBank.car {
            if let board=g.transfer,board.entering,board.car.id==car.id,board.side>0,
               let door=nearside(g,s,board.car) {
                return .car(Pillion(17,board.time,win:true,floor:door.floor))
            }
            return .car(Pillion(17,1,win:true))
        }
        guard let parked=parkedCar(),let lane=g.catalog.keastLane else {return .crossing}
        if run.stage == .ending && run.curtain>=6.2 {return .crossing}
        let since:Float
        if let at=g.change.winAlighted {since=max(0,s.clock-at)}
        else if run.stage == .delivery {since=run.waited}
        else if run.stage == .driving {since=0}
        else {return .crossing}
        if since>5.25 {return .crossing}
        let verge=lane.frame.point(KeastCrossing.winVerge)
        guard let door=nearside(g,s,parked),
              let path=vergePath(g,s,parked,door.p,verge) else {return .crossing}

        let progress=sat(since/1.24)
        if progress<1 {return .car(Pillion(17,1-progress,win:true,floor:door.floor))}
        var travel=max(0,since-1.24)*2.58
        for i in 1..<path.count {
            let a=path[i-1],b=path[i],leg=distance(a,b)
            if travel<leg {
                let p=lerp(a,b,travel/leg)
                let pace=2.58*ease(0,0.33,min(travel,leg-travel))
                return .outside(KeastCrossing.Actor(p:p,yaw:yawOf(b-a),speed:pace))
            }
            travel-=leg
        }
        return .crossing
    }

    private static func nearside(_ g:Game,_ s:Run,_ car:Parked)->(p:V2,floor:Float)? {
        let d=DoorShape(.classic),base=Chassis.frame(g.catalog,car.p,car.yaw,.classic,true)
        let wait=xz(base.at(v3(Pillion.wait(.classic))))
        guard clear(g,s,car,wait) else {return nil}
        for yaw:Float in [0.35,0.71,1.12] {
            let edge=d.leaf(base,-1,yaw).at(V3(-d.x,d.belt,d.back+0.035))
            if !clear(g,s,car,xz(edge)) {return nil}
        }
        let floor=base.localPoint(v3(wait,g.catalog.contactY(wait)+0.009)).y
        return (wait,floor)
    }

    private static func vergePath(_ g:Game,_ s:Run,_ car:Parked,_ start:V2,_ end:V2)->[V2]? {
        let body=car.box,f=dir(car.yaw),r=right(f)
        func valid(_ points:[V2])->Bool {
            for i in 1..<points.count {
                let a=points[i-1],b=points[i],steps=max(1,Int(ceil(distance(a,b)/0.23)))
                for j in 0...steps {
                    let p=lerp(a,b,Float(j)/Float(steps))
                    if body.distanceTo(p)<0.38 || !clear(g,s,car,p) {return false}
                }
            }
            return true
        }
        if valid([start,end]) {return [start,end]}
        let side=body.half.x+0.49
        for direction:Float in [-1,1] {
            let endOfCar=car.p+f*(direction*(body.half.y+0.52))
            let route=[start,endOfCar-r*side,endOfCar+r*side,end]
            if valid(route) {return route}
        }
        return nil
    }

    private static func clear(_ g:Game,_ s:Run,_ car:Parked,_ p:V2)->Bool {
        let r:Float=0.36
        return g.catalog.clearForFoot(p,r) && length_squared(g.catalog.countryCollision(p,r))<0.00001 &&
            !s.parked.contains{$0.id != car.id && distance_squared($0.p,p)<sq(6) && $0.box.distanceTo(p)<r}
    }
}

extension Mesh {
    // Stock panels have a single outer face. With the rear windows open
    // to the camera, fit the ply lining and the bulkhead behind the seats.
    func pennyLining(_ root:Basis,_ detail:Int) {
        let old=t
        defer {t=old}
        t=root
        let board=rgb(0x946949),rib=rgb(0x655444),roof=rgb(0x695e50)
        box(V3(0,1.397,-0.021),V3(1.745,1.737,0.051),roof,.matte)
        for s:Float in [-1,1] {
            box(V3(0.862*s,1.412,-1.299),V3(0.041,1.713,2.536),board,.matte)
        }
        box(V3(0,2.233,-1.277),V3(1.717,0.066,2.54),roof,.matte)
        if detail != 0 {return}
        for n in -3...3 {
            box(V3(0.221*Float(n),1.62,-0.062),V3(0.064,1.158,0.053),rib,.matte)
        }
        for s:Float in [-1,1] {
            for z:Float in [-0.78,-1.424,-2.18] {
                box(V3(0.823*s,1.531,z),V3(0.054,1.344,0.07),rib,.matte)
            }
        }
        box(V3(0,2.172,-1.28),V3(0.34,0.041,0.108),rgb(0xffdf9d),.lamp)
    }
    func pennyCargo(_ root:Basis,_ detail:Int) {
        guard let stack=ArtLibrary.shared?["pennyskip",detail],
              let bag=ArtLibrary.shared?["coinbag",detail] else {return}
        let paint=ArtPaint()
        // The pallets rest on the raised load deck between the arches.
        // A few loose bags sit against the strapped rear stack.
        let old=t
        defer {t=old}
        t=root
        box(V3(0,0.603,-1.159),V3(1.526,0.086,2.25),rgb(0x4b443b),.matte)
        drawModel(stack,root.moved(V3(-0.097,0.646,-1.755),-0.083),paint)
        drawModel(stack,root.moved(V3(0.126,0.646,-0.713),0.17),paint)
        drawModel(bag,root.moved(V3(-0.408,1.244,-1.751),-0.29,0.095).scaled(V3(1.17,1.61,1.19)),paint)
        drawModel(bag,root.moved(V3(0.351,1.257,-1.858),0.31,-0.12).scaled(V3(1.19,1.59,1.13)),paint)
        drawModel(bag,root.moved(V3(-0.031,1.245,-1.509),-0.43,0.225).scaled(V3(1.10,1.28,1.18)),paint)
    }
}
