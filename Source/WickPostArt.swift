import Foundation
import simd

extension WickPost {
    /// The 4:3 negative is cropped to its central square on the hand print.
    /// Convert from camera NDC to the actual plane used by pipCombPrint.
    static func exposureAnchor(_ catalog:Catalog)->V2 {
        let old=PipStage.ground(Morning.board,catalog).at(V3(0,1,0.017))
        let negative=PipStage.exposure(catalog,second:true)
        guard let p=negative.project(old,4/3),abs(p.x)<0.77,abs(p.y)<1 else {return imageLetters}
        return V2(-p.x*(4/3)*0.0395,0.008+p.y*0.0395)
    }
}

extension Mesh {
    /// The genuine boundary sign. Use this in the normal scenery batch so
    /// its white mounting film and white/red reflectors catch headlights.
    func wickPost(_ l:WickPost.Layout,detail:Int=0,wet:Float=0) {
        let keep=t
        defer {t=keep}
        t=l.face
        let lod=clamp(detail,0,2),water=wet.isFinite ? sat(wet):0
        let panel=rgb(0xe0dfd0)*mix(1,0.91,water)
        let border=rgb(0x182423),rim=rgb(0xa6afaa),zinc=rgb(0x7c8b89)
        box(V3(0,1,-0.010),V3(1.90,0.80,0.032),rim,.metal)
        wickPlate(V2(0.926,0.377),rim:0.024,z:0.011,colour:border,finish:.sign)
        wickPlate(V2(0.906,0.357),rim:0.019,z:0.023,colour:panel,finish:.sign)
        for (i,x) in ([-0.694,0.694] as [Float]).enumerated() {
            let foot=l.footHeights[i]
            if lod==0 {box(V3(x,0.026+foot,-0.108),V3(0.220,0.059,0.229),rgb(0x767b73),.stone)}
            cylinder(V3(x,0.694+foot*0.5,-0.108),0.042,1.389-foot,zinc,lod==0 ? 12:6,.metal)
            if lod<2 {
                cylinder(V3(x,1.392,-0.108),0.047,0.028,rim,8,.metal)
                box(V3(x,0.711,-0.103),V3(0.123,0.048,0.109),rim,.metal)
                box(V3(x,1.276,-0.103),V3(0.123,0.048,0.109),rim,.metal)
                let white=rgb(0xd9d8c7)*mix(0.89,1,water)
                box(V3(x,0.298,-0.061),V3(0.075,0.132,0.009),rgb(0x3c4a43),.rubber)
                box(V3(x,0.298,-0.054),V3(0.053,0.108,0.006),white,.mark)
                box(V3(x,0.299,-0.155),V3(0.049,0.096,0.006),rgb(0x753634),.mark)
            }
        }
        if lod<2 {
            for h:Float in [0.711,1.276] {
                beam(V3(-0.814,h,-0.041),V3(0.814,h,-0.041),0.028,zinc,.metal,0.030)
            }
            // Spring under the rear channel that keeps the letter in place.
            beam(V3(-0.557,1.044,-0.048),V3(-0.557,1.014,-0.101),0.016,zinc,.metal,0.012)
            beam(V3(-0.557,1.014,-0.101),V3(-0.557,0.965,-0.101),0.016,zinc,.metal,0.012)
            if lod==0 {
                for h:Float in [0.682,1.316] {for x:Float in [-0.735,0.735] {
                    crown(V3(x,h,0.024),V3(0.0095,0.0095,0.0049),rgb(0x9caaa4),7,.metal)
                }}
                // Bare alloy gets a little water trapped in the bottom seam.
                let edge=lerp(rgb(0xb7bbae),rgb(0x9da79a),water)
                beam(V3(-0.817,0.634,0.0138),V3(0.81,0.634,0.0138),0.0035,edge,.metal,0.0019)
            }
        }
        t=l.lettering
        label("WICK",.zero,WickPost.letters,0x152126,0)
    }

    private func wickPlate(_ extent:V2,rim:Float,z:Float,colour:V3,finish:Paint) {
        let half=V2(extent.x,extent.y)
        let outline=[V2(-half.x,-half.y+rim),V2(-half.x+rim,-half.y),V2(half.x-rim,-half.y),
                     V2(half.x,-half.y+rim),V2(half.x,half.y-rim),V2(half.x-rim,half.y),
                     V2(-half.x+rim,half.y),V2(-half.x,half.y-rim)]
        let c=t.at(V3(0,1,z))
        for i in outline.indices {
            let a=outline[i],b=outline[(i+1)%outline.count]
            tri(c,t.at(V3(a.x,1+a.y,z)),t.at(V3(b.x,1+b.y,z)),colour,finish,normal:t.z)
        }
    }

    /// The single physical mailed copy slips outward from its spring as it
    /// opens. The fixed envelope address is on the town-facing side.
    func wickEnvelope(_ scene:WickPost.Shot,detail:Int=0) {
        let keep=t
        defer {t=keep}
        let root=scene.envelope,open=scene.flap
        t=root
        let paper=rgb(0xd8d1b5),seam=rgb(0xc0b89c),dark=rgb(0xb4a991)
        let w=WickPost.envelopeSize.x*0.5,h=WickPost.envelopeSize.y*0.5
        let bend:Float=0.004
        box(V3(0,-0.001,0),V3(2*w,2*h-0.001,0.0040),paper,.matte)
        panel(V3(-w,h,0.0023),V3(w,h,0.0023),V3(w-bend,h+bend,0.0032),
              V3(-w+bend,h+bend,0.0032),paper*1.02)
        panel(V3(-w,-h,-0.0024),V3(-w,h,-0.0024),V3(0,-0.008,-0.0037),
              V3(0,-h+bend,-0.0030),seam)
        panel(V3(0,-h+bend,-0.0030),V3(0,-0.008,-0.0037),V3(w,h,-0.0024),
              V3(w,-h,-0.0024),paper*0.97)
        t=root.moved(V3(0,h+0.001,-0.0032),0,-1.93*open)
        tri(t.at(V3(-w+0.0014,0,0)),t.at(V3(w-0.0014,0,0)),t.at(V3(0.002,-0.035,-0.0011)),paper,.matte)
        tri(t.at(V3(w-0.0014,0,-0.0004)),t.at(V3(-w+0.0014,0,-0.0004)),
            t.at(V3(0.002,-0.035,-0.0015)),seam,.matte)
        if open>0.12 {
            t=root
            let card=rgb(0xded8c2)
            panel(V3(-w+0.013,h-0.010,-0.001),V3(w-0.014,h-0.010,-0.001),
                  V3(w-0.014,h+0.018*open,0),V3(-w+0.013,h+0.019*open,0),card)
        }
        guard detail==0 else {return}
        t=root
        // A small gummed stamp and the broken cancellation are part of the
        // paper, so they stay put when the flap is raised.
        box(V3(0.059,0.034,0.0029),V3(0.025,0.026,0.0006),rgb(0xdbccb4))
        box(V3(0.059,0.034,0.0034),V3(0.019,0.020,0.0004),rgb(0x826d7c))
        crown(V3(0.061,0.034,0.0037),V3(0.0041,0.0062,0.0006),rgb(0xb399a0),8,.matte)
        for j in 0..<3 {
            let y=0.026+Float(j)*0.0045
            beam(V3(0.026,y,0.0042),V3(0.074,y+0.0023,0.0042),0.00048,dark*0.59,.matte,0.00035)
        }
        wickAddress("FEBRUARY",at:V2(-0.047,0.006),size:0.0118)
        wickAddress("WICK",at:V2(-0.038,-0.015),size:0.0104)
    }

    private static let wickInk:[Character:[[V2]]]=[
        "F":[[V2(0,0),V2(0.07,0.98),V2(0.72,0.98)],[V2(0.05,0.54),V2(0.65,0.58)]],
        "E":[[V2(0.74,1),V2(0.06,0.97),V2(0,0.03),V2(0.78,0.06)],[V2(0.04,0.52),V2(0.6,0.56)]],
        "B":[[V2(0,0.02),V2(0.05,1),V2(0.46,0.99),V2(0.72,0.79),V2(0.49,0.56),V2(0.06,0.53),V2(0.56,0.54),V2(0.78,0.28),V2(0.60,0.08),V2(0,0.02)]],
        "R":[[V2(0,0),V2(0.04,0.98),V2(0.45,0.96),V2(0.70,0.79),V2(0.53,0.56),V2(0.07,0.52)],[V2(0.29,0.54),V2(0.79,0.01)]],
        "U":[[V2(0.05,0.96),V2(0.02,0.28),V2(0.20,0.04),V2(0.56,0.05),V2(0.77,0.32),V2(0.79,0.98)]],
        "A":[[V2(0,0),V2(0.43,0.99),V2(0.85,0.03)],[V2(0.15,0.37),V2(0.66,0.39)]],
        "Y":[[V2(0.02,0.97),V2(0.42,0.53),V2(0.85,0.96)],[V2(0.42,0.53),V2(0.41,0.01)]],
        "W":[[V2(0,0.98),V2(0.19,0.01),V2(0.44,0.65),V2(0.67,0.05),V2(0.93,0.98)]],
        "I":[[V2(0.15,0.98),V2(0.60,0.94)],[V2(0.38,0.96),V2(0.33,0.04)],[V2(0.12,0.04),V2(0.56,0.04)]],
        "C":[[V2(0.79,0.84),V2(0.58,0.97),V2(0.24,0.86),V2(0.06,0.61),V2(0.05,0.29),V2(0.19,0.09),V2(0.52,0.02),V2(0.77,0.16)]],
        "K":[[V2(0.03,1),V2(0,0)],[V2(0.76,0.97),V2(0.06,0.43),V2(0.82,0.02)]]
    ]
    private func wickAddress(_ word:String,at p:V2,size:Float) {
        let c=rgb(0x32434f)
        for (i,glyph) in word.enumerated() {
            let origin=p+V2(Float(i)*size*1.012,0.00032*sin(Float(i)*2.28))
            for stroke in Self.wickInk[glyph] ?? [] {
                for (a,b) in zip(stroke,stroke.dropFirst()) {
                    let u=origin+(a+V2(a.y*0.093,0))*size,v=origin+(b+V2(b.y*0.093,0))*size
                    let width=unit(right(v-u))*0.00032
                    panel(v3(u-width,0.004),v3(v-width,0.004),v3(v+width,0.004),v3(u+width,0.004),c)
                }
            }
        }
    }

    /// Only the second physical exposure, with Jo’s original pencil back.
    func wickPhoto(_ shot:WickPost.Shot,heldLadder:Bool=false,fingers:Bool=true,
                   skin:V3=rgb(0xc99d83),sleeves:V3=rgb(0x283d47)) {
        let keep=t
        defer {t=keep}
        pipCombPrint(shot.print,heldLadder:heldLadder) { mesh,square in mesh.wetPrints.append((square,1,1)) }
        if fingers {
            for take in shot.fingers {wickFingers(take,printFrame:shot.print,skin:skin,sleeve:sleeves)}
        }
    }

    private func wickFingers(_ pose:WickPost.Finger,printFrame:Basis,skin:V3,sleeve:V3) {
        let s:Float=pose.left ? 1:-1
        let frame=pose.palm
        let outer=pose.grip+frame.rotate(V3(s*0.023,-0.023,-0.006))
        let cuff=lerp(outer,pose.wrist,0.69)
        let elbows=pose.wrist-frame.y*0.11+frame.z*0.072
        wickKnuckle(elbows,cuff,0.040,0.031,sleeve,detail:7)
        wickKnuckle(cuff,outer,0.022,0.014,skin,detail:8)
        for i in 0..<3 {
            let offset=Float(i)*0.008
            let start=outer+frame.rotate(V3(s*(-0.018+0.003*Float(i)),-0.013+offset, -0.006))
            let bend=pose.grip+frame.rotate(V3(-s*0.003,-0.012+offset,-0.0093))
            let tip=bend+frame.rotate(V3(-s*0.008,0.012,-0.0002))
            wickKnuckle(start,bend,0.0068,0.0057,skin*0.97,detail:7)
            wickKnuckle(bend,tip,0.0057,0.0043,skin,detail:6)
        }
        wickKnuckle(outer+frame.z*0.013,pose.joint,0.0103,0.0088,skin,detail:8)
        wickKnuckle(pose.joint,pose.tip,0.0089,0.0062,skin*1.03,detail:7)
        let pin=lerp(pose.joint,pose.tip,0.73)+frame.z*0.0059
        t=Basis(p:pin,x:frame.x,y:frame.y,z:frame.z)
        crown(.zero,V3(0.0043,0.0051,0.0015),skin*V3(1.16,1.11,1.11),7,.matte)
    }

    private func wickKnuckle(_ start:V3,_ end:V3,_ a:Float,_ b:Float,_ colour:V3,detail:Int) {
        let basis=unit(end-start)
        let u=unit(cross(abs(basis.y)>0.84 ? V3(0,0,1):up,basis)),v=cross(basis,u)
        let ring=ringTables[detail]
        for i in ring.indices {
            let normal=u*ring[i].x+v*ring[i].y
            let next=ring[(i+1)%detail],normalNext=u*next.x+v*next.y
            let tone=colour*(0.91+0.09*Float(i%3))
            quad(start+normal*a,start+normalNext*a,end+normalNext*b,end+normal*b,tone,.matte)
            tri(end,end+normal*b,end+normalNext*b,tone,.matte)
        }
    }
}

extension WickPost {
    struct Finger {
        let grip,joint,tip,wrist:V3
        let left:Bool
        let palm:Basis
    }
    struct Shot {
        let clock:Float
        let view:Viewpoint
        let print:Basis
        let envelope:Basis
        let flap,turn:Float
        let fingers:[Finger]
        let steady:Bool
    }

    static func sample(_ l:Layout,clock:Float,opened:Float=0,compare amount:Float=1,
                       turned:Float=0,anchor:V2=imageLetters,fingers:Bool=true,origin:V3 = .zero)->Shot {
        let t=clock.isFinite ? clamp(clock,0,7200):0
        let show=amount.isFinite ? sat(amount):0
        let flap=opened.isFinite ? sat(opened):0
        let turn=turned.isFinite ? sat(turned):0
        let eye=l.compare.at(V3(-0.023,1.579,0.028))-origin
        let target=(l.lettering.p-origin)+l.face.x*0.77+up*0.031
        let view=Viewpoint(eye:eye,target:target,fov:0.711)
        let n=view.project(l.lettering.p-origin)?.y ?? 0
        let x=view.horizontal,y=view.vertical,z=view.forward
        let alignment=ease(0.16,0.91,show)
        let small=1-alignment
        let depth=mix(0.276,0.328,alignment)+0.0012*sin(t*2.20)
        let span=depth*tan(view.fov*0.5)
        let atY=mix(-0.82,n,alignment)*span+0.0008*cos(t*2.71)*(0.5+small)
        let atX=mix(-0.80,-0.44,alignment)*span*(16/9)+0.0009*sin(t*1.87)
        let original=Basis(p:eye+z*depth+x*atX+y*atY,x:-x,y:y,z:-z)
        let lean=mix(0.27,0.039,alignment)
        let angle=pi*ease(0.08,0.93,turn)
        let rotated=original.moved(.zero,angle,0.079*sin(angle)+lean,0.12*small-0.025)
        let photo=Basis(p:original.p-rotated.rotate(V3(mix(anchor.x,0,turn),mix(anchor.y,0,turn),0)),
                        x:rotated.x,y:rotated.y,z:rotated.z)
        let hands=fingers ? [-1 as Float,1].map { side -> Finger in
            // Ease one hand under the centre, free the opposite corner,
            // then pinch the new lower edge. Neither wrist trades places.
            let stage=ease(0,0.39,turn)*(1-ease(0.61,1,turn))
            let open=ease(0.03,0.32,turn)*(1-ease(0.71,0.97,turn))
            let palm=Basis(p:photo.p,x:-x,y:y,z:-z).moved(.zero,0,lean*0.75,0.12*small-0.025)
            let lift:Float=side<0 ? open:0
            let corner=V3(side*mix(0.0439,side>0 ? 0.003:0.063,stage),
                          mix(side>0 ? -0.042:-0.047,side>0 ? -0.056:-0.070,stage),-0.002+lift*0.019)
            let grip=palm.at(corner)
            let joint=palm.at(corner+V3(side*0.010,-0.011,0.012))
            let tip=palm.at(corner+V3(-side*0.006,0.004,0.0108))
            let wrist=eye+z*(depth-0.092)-x*(side*0.135)+y*(-0.183+0.007*side)
            return Finger(grip:grip,joint:joint,tip:tip,wrist:wrist,left:side>0,palm:palm)
        } : []
        var clip=l.clip;clip.p-=origin
        return Shot(clock:t,view:view,print:photo,envelope:clip.moved(V3(0,-0.018*flap,0.171*flap)),flap:flap,turn:turn,
                    fingers:hands,steady:show>0.985)
    }

    static func mailView(_ l:Layout)->Viewpoint {
        Viewpoint(eye:l.mail.at(V3(-0.013,1.51,0.018)),target:l.clip.p,fov:0.672)
    }
}

extension WickPost.Layout {
    func plate(_ visit:WickVisit,_ c:Catalog)->WickPost.Shot {
        WickPost.sample(self,clock:visit.age,opened:ease(0.2,1.72,visit.age),
                        compare:visit.rise,turned:visit.turn,anchor:WickPost.exposureAnchor(c))
    }
    func lady(_ c:Catalog)->Basis {
        let p=xz(face.at(V3(1.29,0,0.72)))
        return Basis(v3(p,c.contactY(p)),yawOf(xz(face.z))-0.19)
    }
    func view(_ visit:WickVisit,_ c:Catalog)->Viewpoint {
        switch visit.kind {
        case .compare:return plate(visit,c).view
        case .mail:return WickPost.mailView(self)
        case .home:
            let foot=lady(c)
            return Viewpoint(eye:face.at(V3(2.11,1.135,4.31)),target:foot.at(V3(-0.604,0.93,0.10)),fov:0.688)
        }
    }
}

extension Mesh {
    func wickDetails(_ s:Run,_ post:WickPost.Layout,_ c:Catalog,_ cam:Viewpoint,_ panes:Mesh?) {
        guard let roll=s.february else {return}
        let dist=distance_squared(cam.eye,post.face.p)
        guard dist<sq(74) else {return}
        let visit=roll.visit
        if roll.home==true {
            let base=post.lady(c),level=dist<sq(24) ? 0:1
            pipLadyBase(base,detail:level)
            pipLady(PipLady.upright(base.moved(V3(0,0.047,0))),shell:.identity,panes:panes,detail:level)
        }
        guard dist<sq(20) else {return}
        if roll.delivery == .post || (!cam.streetInsert && visit?.kind == .mail) {
            let sample=WickPost.sample(post,clock:s.clock,opened:visit.map{ease(0.17,1.93,$0.age)} ?? 0,fingers:false)
            wickEnvelope(sample,detail:dist<sq(5) ? 0:1)
        }
    }
}
