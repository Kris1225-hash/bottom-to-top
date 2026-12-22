import Foundation
import simd

/// Parcel 83's sprung body coordinates. Positive Z is the nose.
enum Skipper {
    static let bay=V2(459.73,998.30)
    static let bayHeight:Float=4.55
    static let bayYaw:Float=pi/2
    static var parked:Basis {Basis(v3(bay,bayHeight),bayYaw)}

    static let floor:Float=0.640
    static let sill:Float = -2.640
    static let apertureHalfWidth:Float=0.854
    static let apertureTop:Float=2.280
    static let rackTravel:Float=1.140
    static let rackFlatEdge:Float = -2.150
    static let rackNoseDepth:Float=0.070
    static let tubRest=V3(0,floor,-1.530)
    static let maxDoor:Float=106*pi/180

    enum Livery {
        case dace,halfBoard
        var color:Int {self == .dace ? 0x244c3c:0xe6e0d2}
    }

    /// Strips are numbered in release order, across both sides. The final
    /// strip on the passenger side stays until its own authored cue.
    struct Paper {
        static let count=12
        var removed:Int=0
        var tear:Float=0
        static let bare=Paper(removed:count)
        private static let peelMarks:[Float]=[42,91,136,184,232,288,345,410,506,628,745]
        var left:Int {Self.count-clamp(removed,0,Self.count)}

        /// An optional distance-driven cue for the road scene. It always
        /// saves the passenger-side strip for the final authored reveal.
        static func driving(_ metres:Float)->Paper {
            guard metres.isFinite && metres>0 else {return Paper()}
            guard let next=peelMarks.firstIndex(where:{$0>metres}) else {
                return Paper(removed:count-1)
            }
            return Paper(removed:next,tear:ease(peelMarks[next]-8,peelMarks[next],metres))
        }
    }

    /// Doors and rack are independent travel fractions. To load, open the
    /// leaves first, then extend the rack. Stow it before closing the leaves.
    struct Pose {
        var livery:Livery = .dace
        var left:Float=0
        var right:Float=0
        var pull:Float=0
        var paper=Paper()
        var speed:Float=0
        var thumbprint=false
        var cab:Cab?
        static let rival=Pose(livery:.halfBoard,paper:.bare)
    }

    static func fraction(_ a:Float)->Float {a.isFinite ? sat(a):0}
    static func hinge(_ side:Float)->V3 {V3(side*0.856,1.422,-2.655)}
    static func rearDoor(_ body:Basis,side:Float,open:Float)->Basis {
        let a=hinge(side)
        return body.moved(a,-side*maxDoor*fraction(open)).moved(-a)
    }
    static func rearHandle(_ side:Float)->V3 {V3(side*0.092,1.372,-2.693)}

    /// The frame origin is the usable aft edge of the flat deck.
    static func deckFrame(_ body:Basis,pull:Float)->Basis {
        body.moved(V3(0,floor,rackFlatEdge-rackTravel*fraction(pull)))
    }

    /// The tub asset's drain is at its positive-Z end. Rotate it aft.
    static func tubFrame(_ body:Basis,pull:Float)->Basis {
        body.moved(tubRest-V3(0,0,rackTravel*fraction(pull)),pi)
    }

    static func thumbFrame(_ body:Basis,side:Float = -1)->Basis {
        body.moved(surface(thumbMark,side,0,0.0055),side*pi/2)
    }

    struct Skin {
        let model:ArtModel
        let front:BodySkin?
        let cabFront:BodySkin?
        let mirrorless:ArtPart?
        let mirrorFaces:[ArtFace]
        let originalArea,keptArea:Float

        init(_ stock:ArtModel,level:Int) {
            let shell=stock[joint:"body"]
            // The stock shell is capped at waist height all the way to
            // the cab. Clear the hold up to the bulkhead too, otherwise a
            // green shelf slices through the tub as the rack slides home.
            // Keep the two tail-light towers, the structural header and the bumper.
            let opening=[V4(1,0,0,0.874),V4(-1,0,0,0.874),V4(0,1,0,-0.535),
                         V4(0,-1,0,apertureTop),V4(0,0,-1,-0.146)]
            var all:Float=0,kept:Float=0
            let parts=shell.pieces.compactMap {group -> ArtBatch? in
                var keep=[ArtFace](),cut=[ArtFace]()
                let oldInk=group.channel==0 && group.material == .paint &&
                    (group.color==rgb(0xf4a12c) || group.color==rgb(0xf4efe2))
                for face in group.faces {
                    all+=BodySkin.area(face)
                    if oldInk && abs(face.n.x)>0.95 &&
                        [face.a,face.b,face.c].allSatisfy({abs($0.x)>0.91 &&
                            (1.49...2.06).contains($0.y) && (-1.31...0.23).contains($0.z)}) {continue}
                    BodySkin.trim(face,opening,&cut,&keep)
                    cut.removeAll(keepingCapacity:true)
                }
                guard !keep.isEmpty else {return nil}
                for face in keep {kept+=BodySkin.area(face)}
                return ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:keep)
            }
            let body=ArtPart(name:shell.name,pivot:shell.pivot,pieces:parts)
            let controls=stock.parts.map{$0.name=="body" ? body:$0}
            let triangles=controls.reduce(0){$0+$1.pieces.reduce(0){$0+$1.faces.count}}
            model=ArtModel(parts:controls,triangles:triangles)
            front=level==0 ? BodySkin(.van,body):nil
            let cab=level<2 ? BodySkin(.van,body,parcelCab:true):nil
            cabFront=cab
            if let cab,level==0 {
                let mirror=Cab.splitMirrors(cab.body)
                mirrorless=mirror.body;mirrorFaces=mirror.faces
            } else {
                mirrorless=nil;mirrorFaces=[]
            }
            originalArea=all;keptArea=kept
        }
    }

    static let fleet:[Skin?]=(0...2).map {i in
        ArtLibrary.shared?[Vehicle.van.asset,i].map{Skin($0,level:i)}
    }

    static func draw(_ mesh:Mesh,_ panes:Mesh?,_ body:Basis,_ pose:Pose,
                     _ paint:ArtPaint,detail:Int,time:Float,number:Int) {
        let old=mesh.t
        defer {mesh.t=old}
        let left=rearDoor(body,side:-1,open:pose.left)
        let right=rearDoor(body,side:1,open:pose.right)
        mesh.t=body
        frame(mesh,paint.paint,detail)
        if detail<2 || fraction(pose.left)+fraction(pose.right)+fraction(pose.pull)>0.002 {
            hold(mesh,detail,pose.cab?.action == .listen)
            rack(mesh,body,pose.pull,detail)
        } else {
            mesh.box(V3(0,0.594,-2.226),V3(1.70,0.093,0.77),rgb(0x393a2f),.rubber)
        }
        door(mesh,panes,left,side:-1,paint,detail,number)
        door(mesh,panes,right,side:1,paint,detail,number)
        signs(mesh,body,pose,detail,time)
    }

    private static func frame(_ m:Mesh,_ enamel:V3,_ lod:Int) {
        let seal=rgb(0x262b27),alloy=rgb(0x7b8179)
        m.box(V3(0,0.487,-2.607),V3(1.75,0.047,0.134),enamel,.auto,base:false)
        m.box(V3(0,0.548,-2.645),V3(1.18,0.016,0.091),alloy,.metal,base:false)
        m.box(V3(0,2.312,-2.613),V3(1.749,0.064,0.095),enamel,.auto,base:false)
        for s:Float in [-1,1] {
            m.box(V3(s*0.875,1.461,-2.601),V3(0.050,1.615,0.113),enamel,.auto,base:false)
            m.box(V3(s*0.853,1.446,-2.664),V3(0.023,1.594,0.019),seal,.rubber,base:false)
            if lod==0 {
                for y:Float in [0.805,1.426,2.079] {
                    m.box(V3(s*0.886,y,-2.649),V3(0.058,0.081,0.027),enamel*0.81,.auto,base:false)
                    m.cylinder(V3(s*0.856,y,-2.655),0.017,0.085,alloy,6,.metal)
                }
            }
        }
    }

    private static func hold(_ m:Mesh,_ lod:Int,_ portOpen:Bool) {
        let plywood=rgb(0x8a775e),roof=rgb(0x777a6e),metal=rgb(0x515b54),bed=rgb(0x3a3d35)
        m.box(V3(0,0.484,-1.346),V3(1.721,0.060,2.51),bed,.rubber,base:false)
        Cab.bulkhead(m,m.t,portOpen,lod)
        m.box(V3(0,2.268,-1.371),V3(1.692,0.039,2.47),roof,.matte,base:false)
        for s:Float in [-1,1] {
            m.box(V3(s*0.845,1.382,-1.360),V3(0.039,1.732,2.432),plywood,.matte,base:false)
            m.box(V3(s*0.790,0.608,-1.367),V3(0.145,0.064,2.457),plywood*0.80,.matte,base:false)
            m.box(V3(s*0.777,0.721,-1.555),V3(0.147,0.169,1.047),metal,.rubber,base:false)
            m.box(V3(s*0.725,0.564,-1.452),V3(0.032,0.073,2.32),metal,.metal,base:false)
            if lod==0 {
                for z:Float in [-0.585,-1.17,-2.223] {
                    m.box(V3(s*0.817,1.312,z),V3(0.030,1.331,0.047),metal,.matte,base:false)
                    m.box(V3(s*0.824,1.178,z+0.039),V3(0.029,0.029,0.018),rgb(0xa19b88),.metal,base:false)
                }
                m.box(V3(s*0.828,1.085,-1.363),V3(0.024,0.086,2.385),plywood*0.71,.matte,base:false)
            }
        }
        if lod==0 {
            for z:Float in [-0.62,-1.46,-2.16] {
                m.box(V3(0,2.239,z),V3(1.648,0.030,0.057),metal,.matte,base:false)
            }
            m.box(V3(0,2.218,-1.853),V3(0.278,0.029,0.073),rgb(0xcbb799),.trim,base:false)
            m.box(V3(0,0.914,-0.137),V3(1.577,0.194,0.021),plywood*0.89,.matte,base:false)
        }
    }

    private static func rack(_ m:Mesh,_ body:Basis,_ pull:Float,_ lod:Int) {
        m.t=deckFrame(body,pull:pull)
        let deck=rgb(0x665a43),rail=rgb(0x585e55),bright=rgb(0x858a7b),rubber=rgb(0x282c27)
        m.box(V3(0,-0.023,0.936),V3(1.391,0.046,1.876),deck,.matte)
        m.box(V3(0,-0.031,-0.035),V3(1.411,0.055,rackNoseDepth),bright,.metal)
        m.box(V3(0,-0.050,-0.065),V3(1.409,0.036,0.010),rail,.metal,base:false)
        for s:Float in [-1,1] {
            m.box(V3(s*0.682,-0.085,0.916),V3(0.049,0.070,1.787),rail,.metal,base:false)
            if lod==0 {
                for z:Float in [0.185,0.604,1.353,1.730] {
                    m.box(V3(s*0.668,0.0004,z),V3(0.027,0.003,0.027),bright,.metal,base:false)
                }
            }
        }
        m.box(V3(0,-0.063,0.006),V3(0.192,0.024,0.046),rubber,.rubber,base:false)
        if lod==0 {
            for x:Float in [-0.516,-0.251,0,0.251,0.516] {
                m.box(V3(x,0.0006,0.931),V3(0.004,0.001,1.837),deck*0.84,.matte,base:false)
            }
        }
    }

    private static func door(_ m:Mesh,_ panes:Mesh?,_ leaf:Basis,side:Float,_ paint:ArtPaint,_ lod:Int,_ number:Int) {
        m.t=leaf
        let enamel=paint.paint,gasket=rgb(0x1d2622),zinc=rgb(0x7c857c),liner=rgb(0x8e8267)
        let paneLow:Float=1.676,paneHigh:Float=2.062
        func rail(_ left:Float,_ right:Float,_ bottom:Float,_ top:Float,_ color:V3,_ material:Paint = .auto) {
            let w=abs(right-left)
            m.box(V3(side*(left+right)*0.5,(bottom+top)*0.5,-2.635),
                  V3(w,top-bottom,0.060),color,material)
        }
        rail(0.012,0.842,0.552,paneLow,enamel)
        rail(0.012,0.842,paneHigh,2.272,enamel)
        rail(0.012,0.165,paneLow,paneHigh,enamel)
        rail(0.709,0.842,paneLow,paneHigh,enamel)
        if lod<2 {
            for y in [paneLow,paneHigh] {
                m.box(V3(side*0.436,y,-2.667),V3(0.558,0.031,0.016),gasket,.rubber,base:false)
            }
            for x:Float in [0.166,0.708] {
                m.box(V3(side*x,1.869,-2.666),V3(0.029,0.390,0.018),gasket,.rubber,base:false)
            }
            m.box(V3(side*0.426,1.165,-2.666),V3(0.698,0.855,0.009),enamel*0.91,.auto,base:false)
            m.box(V3(side*0.421,1.145,-2.597),V3(0.727,0.857,0.019),liner,.matte,base:false)
            m.box(V3(side*0.070,1.431,-2.600),V3(0.060,1.473,0.021),zinc,.metal,base:false)
            m.box(V3(side*0.089,1.369,-2.586),V3(0.095,0.082,0.025),gasket,.rubber,base:false)
            m.box(rearHandle(side),V3(0.116,0.054,0.034),zinc,.metal,base:false)
            if lod==0 {
                for y:Float in [0.737,1.552] {
                    for x:Float in [0.174,0.665] {
                        m.box(V3(x*side,y,-2.581),V3(0.020,0.020,0.005),zinc,.metal,base:false)
                    }
                }
            }
        }
        // Keep the window on its own leaf in the shared car-pane pass.
        let glass=panes ?? m
        let a=leaf.at(V3(side*0.157,1.666,-2.658)),b=leaf.at(V3(side*0.157,2.071,-2.658))
        let c=leaf.at(V3(side*0.717,2.071,-2.658)),d=leaf.at(V3(side*0.717,1.666,-2.658))
        let glaze=rgb(0x6c9196)
        if side>0 {glass.quad(a,b,c,d,glaze,.windscreen,normal:-leaf.z)}
        else {glass.quad(d,c,b,a,glaze,.windscreen,normal:-leaf.z)}
        if side<0 && lod<2 {
            m.box(V3(-0.440,0.841,-2.674),V3(0.433,0.097,0.016),rgb(0xbb9f49),.mark,base:false)
            if lod==0 {
                m.label(Vehicle.van.plate(number),V3(-0.440,0.841,-2.685),V2(0.404,0.088),0x1a211c,0,back:true)
            }
        }
    }
}

// The lettering and painted illustrations are authored in the plane of
// the Parcel's recessed side panel. Neither flank mirrors the lettering.
private extension Skipper {
    static let panelCentre:Float = -1.048
    static let panelBottom:Float=1.411
    static let panelTop:Float=2.134
    static let signature="D. KRASTA, SKIPPER"
    static let signatureOrigin=V2(-0.577,1.535)
    static let signatureSize=V2(1.704,0.142)
    static let cream=rgb(0xeee1b6)
    static let ink=rgb(0x213a37)
    static let navy=rgb(0x263f57)
    static let pink=rgb(0xc97881)

    static func surface(_ p:V2,_ side:Float,_ lod:Int,_ air:Float=0)->V3 {
        // The inset panel is planar at near and medium LOD. The far
        // stock mesh omits that 15 mm sheet and retains the crease.
        let x:Float=lod==2 ? 0.9328-0.0260*(p.y-1.35):0.94512-0.03308*(p.y-1.40)
        return V3(side*(x+air),p.y,panelCentre+side*p.x)
    }

    struct InkFace {
        let a,b,c:V2
        let color:V3
        let layer:Float
    }

    struct Canvas {
        var faces=[InkFace]()
        var layer:Float=0
        mutating func fill(_ outline:[V2],_ color:V3) {
            // Each of these little sign-writer shapes is convex.
            guard outline.count>=3 else {return}
            for i in 2..<outline.count {
                faces.append(InkFace(a:outline[0],b:outline[i-1],c:outline[i],color:color,layer:layer))
            }
        }
        mutating func rail(_ path:[V2],_ weight:Float,_ color:V3,quill:Bool=false) {
            guard path.count>1 else {return}
            func nib(_ i:Int)->V2 {
                let a=path[i]-path[max(0,i-1)],b=path[min(i+1,path.count-1)]-path[i]
                let tangent=unit(unit(a)+unit(b))
                let along=length_squared(tangent)>0.5 ? tangent:unit(a+b)
                let turn=V2(-along.y,along.x)
                let thickness=quill ? mix(0.68,1.15,abs(along.y)):1
                return turn*(weight*thickness*0.5)
            }
            var last=nib(0)
            for i in 1..<path.count {
                let corner=nib(i)
                fill([path[i-1]-last,path[i]-corner,path[i]+corner,path[i-1]+last],color)
                last=corner
            }
        }
    }

    struct Glyph {
        let width:Float
        let paths:[[V2]]
        init(_ width:Float,_ paths:[[V2]]) {self.width=width;self.paths=paths}
    }

    /// Uprights carry the broad brush. Loops taper and the lower bars
    /// stay open so the letters still read from the other kerb.
    static let glyphs:[Character:Glyph]=[
        "A":Glyph(0.76,[[V2(0.05,0.04),V2(0.36,0.95),V2(0.69,0.04)],
                        [V2(0.20,0.39),V2(0.56,0.40)]]),
        "B":Glyph(0.73,[[V2(0.07,0.06),V2(0.07,0.95),V2(0.47,0.95),V2(0.62,0.85),V2(0.64,0.67),V2(0.47,0.53),V2(0.07,0.53)],
                        [V2(0.07,0.53),V2(0.47,0.53),V2(0.65,0.42),V2(0.67,0.22),V2(0.54,0.07),V2(0.07,0.06)]]),
        "D":Glyph(0.77,[[V2(0.07,0.05),V2(0.06,0.94),V2(0.42,0.94),V2(0.60,0.85),V2(0.69,0.64),
                         V2(0.69,0.35),V2(0.59,0.16),V2(0.39,0.06),V2(0.07,0.05)]]),
        "E":Glyph(0.62,[[V2(0.55,0.95),V2(0.07,0.95),V2(0.07,0.06),V2(0.56,0.06)],
                        [V2(0.08,0.56),V2(0.46,0.57)]]),
        "F":Glyph(0.64,[[V2(0.07,0.04),V2(0.07,0.95),V2(0.55,0.95)],
                        [V2(0.09,0.54),V2(0.49,0.55)]]),
        "H":Glyph(0.72,[[V2(0.07,0.04),V2(0.07,0.95)],[V2(0.64,0.05),V2(0.65,0.95)],
                        [V2(0.07,0.54),V2(0.65,0.55)]]),
        "I":Glyph(0.36,[[V2(0.17,0.06),V2(0.18,0.94)],[V2(0.05,0.94),V2(0.30,0.94)],
                        [V2(0.05,0.06),V2(0.29,0.07)]]),
        "K":Glyph(0.71,[[V2(0.07,0.04),V2(0.08,0.95)],[V2(0.63,0.94),V2(0.09,0.47),V2(0.66,0.05)]]),
        "L":Glyph(0.57,[[V2(0.07,0.95),V2(0.07,0.06),V2(0.51,0.06)]]),
        "N":Glyph(0.76,[[V2(0.075,0.05),V2(0.075,0.94),V2(0.67,0.06),V2(0.67,0.94)]]),
        "O":Glyph(0.77,[[V2(0.48,0.95),V2(0.26,0.95),V2(0.11,0.81),V2(0.065,0.55),V2(0.095,0.27),
                         V2(0.21,0.09),V2(0.46,0.055),V2(0.63,0.16),V2(0.69,0.39),V2(0.67,0.69),V2(0.59,0.88),V2(0.48,0.95)]]),
        "P":Glyph(0.72,[[V2(0.075,0.04),V2(0.072,0.945),V2(0.47,0.94),V2(0.63,0.83),
                         V2(0.63,0.66),V2(0.47,0.54),V2(0.11,0.54)]]),
        "R":Glyph(0.76,[[V2(0.076,0.04),V2(0.074,0.945),V2(0.47,0.94),V2(0.64,0.83),
                         V2(0.64,0.68),V2(0.48,0.55),V2(0.13,0.54)],
                        [V2(0.38,0.54),V2(0.69,0.06)]]),
        "S":Glyph(0.70,[[V2(0.59,0.86),V2(0.48,0.95),V2(0.21,0.93),V2(0.08,0.83),V2(0.08,0.68),
                         V2(0.19,0.56),V2(0.49,0.49),V2(0.62,0.39),V2(0.64,0.24),V2(0.53,0.09),
                         V2(0.26,0.06),V2(0.09,0.13),V2(0.05,0.21)]]),
        "T":Glyph(0.72,[[V2(0.05,0.94),V2(0.66,0.96)],[V2(0.355,0.95),V2(0.34,0.06)]]),
        ".":Glyph(0.27,[[V2(0.10,0.078),V2(0.151,0.077)]]),
        ",":Glyph(0.27,[[V2(0.160,0.14),V2(0.10,0.015),V2(0.061,-0.045)]]),
    ]

    struct TypeRun {
        let slots:[(letter:Glyph,start:Float)]
        let step:Float
        init(_ text:String,_ width:Float) {
            var at:Float=0,items=[(Glyph,Float)]()
            for char in text {
                if let glyph=glyphs[char] {items.append((glyph,at));at+=glyph.width+0.107}
                else {at+=0.387}
            }
            slots=items
            step=width/max(at-0.107,0.1)
        }

        func point(_ origin:V2,_ size:V2,_ index:Int,_ p:V2)->V2 {
            let shift=Float(index%5)-2
            return origin+V2((slots[index].start+p.x+(p.y-0.2)*0.074)*step,
                              size.y*p.y+shift*size.y*0.005)
        }

        func draw(_ canvas:inout Canvas,_ origin:V2,_ size:V2,_ color:V3,shadow:V3?=nil) {
            let layer=canvas.layer
            for i in slots.indices {
                for track in slots[i].letter.paths {
                    let points=track.map{point(origin,size,i,$0)}
                    let weight=size.y*0.101
                    if let shadow {
                        canvas.layer=layer
                        canvas.rail(points.map{$0+V2(0.006,-0.009)},weight*1.15,shadow,quill:true)
                    }
                    canvas.layer=layer+0.0016
                    canvas.rail(points,weight,color,quill:true)
                }
            }
            canvas.layer=layer
        }
    }

    static let subtitle=TypeRun(signature,signatureSize.x)
    static let thumbMark=subtitle.point(signatureOrigin,signatureSize,subtitle.slots.count-1,V2(0.43,0.49))

    static let inkArt:[[[InkFace]]]=[Livery.dace,.halfBoard].map {livery in
        (0...2).map {lod in
            var d=Canvas()
            let hero=livery == .dace
            if hero {
                boat(&d,half:false,lod)
                if lod<2 {
                    let title=V2(1.71,0.227)
                    TypeRun("SEA THRIFT FISH",title.x).draw(&d,V2(-0.584,1.828),title,cream,shadow:lod==0 ? ink:nil)
                    subtitle.draw(&d,signatureOrigin,signatureSize,cream,shadow:lod==0 ? ink:nil)
                    d.rail([V2(-0.564,1.763),V2(1.095,1.763)],0.009,cream*0.81)
                } else {
                    let title=V2(1.71,0.219)
                    TypeRun("SEA THRIFT FISH",title.x).draw(&d,V2(-0.58,1.789),title,cream)
                }
            } else {
                let title=V2(1.65,0.257)
                boat(&d,half:true,lod)
                TypeRun("HALF BOARD",title.x).draw(&d,V2(-0.581,1.803),title,navy)
                if lod<2 {
                    let sub=V2(1.52,0.153)
                    TypeRun("SLEEP IN A BOAT",sub.x).draw(&d,V2(-0.575,1.532),sub,navy*1.11)
                    d.rail([V2(-0.576,1.754),V2(1.065,1.754)],0.014,navy*0.94)
                }
            }
            return d.faces
        }
    }

    static func boat(_ d:inout Canvas,half:Bool,_ lod:Int) {
        let hull=half ? rgb(0x6c8099):pink
        defer {d.layer=0}
        if half {
            d.fill([V2(-1.160,1.750),V2(-0.678,1.750),V2(-0.747,1.666),V2(-0.942,1.626),V2(-1.160,1.626)],hull)
            d.layer=0.0007
            d.fill([V2(-1.158,1.760),V2(-0.842,1.760),V2(-0.901,1.895),V2(-1.158,1.894)],navy)
            d.rail([V2(-1.160,1.628),V2(-1.160,1.936)],0.018,navy)
            d.rail([V2(-1.177,1.729),V2(-0.761,1.729)],0.012,rgb(0xc7b594))
            if lod<2 {
                d.layer=0.0017
                d.rail([V2(-1.124,1.835),V2(-0.971,1.835)],0.061,rgb(0xe5dac1))
                d.rail([V2(-1.184,1.601),V2(-1.007,1.601),V2(-0.826,1.624)],0.010,navy*1.2)
            }
            return
        }
        d.fill([V2(-1.208,1.770),V2(-0.705,1.786),V2(-0.654,1.826),V2(-0.724,1.705),
                V2(-0.826,1.663),V2(-1.153,1.662)],hull)
        d.layer=0.0007
        d.fill([V2(-1.055,1.777),V2(-0.814,1.780),V2(-0.854,1.925),V2(-1.027,1.926)],cream)
        d.layer=0.0016
        d.rail([V2(-1.197,1.735),V2(-0.884,1.741),V2(-0.744,1.758)],0.012,cream)
        if lod<2 {
            d.rail([V2(-1.047,1.926),V2(-0.844,1.926)],0.021,ink)
            d.fill([V2(-0.991,1.828),V2(-0.876,1.828),V2(-0.890,1.887),V2(-0.987,1.886)],ink)
            d.rail([V2(-0.935,1.929),V2(-0.974,2.075)],0.015,cream*0.93)
            d.rail([V2(-1.114,1.776),V2(-1.114,1.870),V2(-1.145,1.904)],0.012,cream*0.94)
            d.rail([V2(-1.213,1.632),V2(-1.040,1.618),V2(-0.867,1.619),V2(-0.719,1.651)],0.011,cream*0.81)
        }
        if lod==0 {
            for i in 0..<3 {
                let x=(-1.104)+Float(i)*0.112
                let y:Float=i==1 ? 1.599:1.567
                let p=V2(x,y)
                d.rail([V2(x+0.039,1.484),V2(x+0.010,y-0.018),p],0.009,rgb(0xb2b88c))
                d.fill([V2(x+0.019,1.508),V2(x+0.085,1.539),V2(x+0.047,1.498)],rgb(0x9ca488))
                for j in 0..<5 {
                    let a=Float(j)*tau/5,f=V2(cos(a),sin(a))
                    let r=V2(-f.y,f.x)
                    d.fill([p+r*0.010,p+f*0.023+r*0.010,p+f*0.033,p+f*0.023-r*0.010,p-r*0.010],
                           pink*(j%2==0 ? 1.17:0.96))
                }
            }
        }
    }

    static func signs(_ m:Mesh,_ body:Basis,_ pose:Pose,_ lod:Int,_ time:Float) {
        let level=clamp(lod,0,2)
        let design=inkArt[pose.livery == .dace ? 0:1][level]
        let count=clamp(pose.paper.removed,0,Paper.count)
        for s:Float in [-1,1] {
            let normal=body.rotate(unit(V3(s,0.0331,0)))
            // Before the first tear, the entire painted panel is hidden.
            if pose.livery == .halfBoard || count>0 || fraction(pose.paper.tear)>0 {
                for f in design {
                    let lift=0.0017+f.layer
                    m.tri(body.at(surface(f.a,s,level,lift)),body.at(surface(f.b,s,level,lift)),
                          body.at(surface(f.c,s,level,lift)),f.color,.paint,normal:normal)
                }
            }
            if pose.livery == .dace && pose.thumbprint && count==Paper.count && lod==0 && s<0 {
                thumb(m,body,s,normal)
            }
            if pose.livery == .dace && count<Paper.count {
                paper(m,body,s,pose,level,time)
            }
        }
    }

    static func thumb(_ m:Mesh,_ body:Basis,_ side:Float,_ normal:V3) {
        var mark=Canvas()
        for j in 0..<4 {
            let r=0.021-Float(j)*0.004
            let path=(0...4).map {i -> V2 in
                let a=Float(i)*0.87+0.37
                let q=V2(cos(a)*r*0.72,sin(a)*r)
                return thumbMark+V2(q.x+q.y*0.31,q.y)
            }
            mark.rail(path,0.0015,rgb(0x8a8c62))
        }
        for f in mark.faces {
            m.tri(body.at(surface(f.a,side,0,0.0051)),body.at(surface(f.b,side,0,0.0051)),
                  body.at(surface(f.c,side,0,0.0051)),f.color,.paint,normal:normal)
        }
    }
}

private extension Skipper {
    static let passengerStrips=[1,3,4,6,8,11]
    static let driverStrips=[0,2,5,7,9,10]

    static func paper(_ m:Mesh,_ body:Basis,_ side:Float,_ pose:Pose,_ lod:Int,_ time:Float) {
        let order=side<0 ? passengerStrips:driverStrips
        let removed=clamp(pose.paper.removed,0,Paper.count)
        let speed=pose.speed.isFinite ? min(55,abs(pose.speed)):0
        let clock=time.isFinite ? time:0
        let wind=ease(1.1,28,speed)
        let pitch=lod==0 ? 6:lod==1 ? 4:2
        let kraft=rgb(0xa37e55)
        let tape=rgb(0xc5a778)
        let unroll=panelTop-panelBottom

        for column in order.indices {
            let rank=order[column]
            if rank<removed {continue}
            let peel=rank==removed ? fraction(pose.paper.tear):0
            if peel>=0.9995 {continue}
            let airborne=ease(0.55,0.995,peel)
            let curl=ease(0,0.79,peel)
            let seed=Float(rank)*1.83
            func edge(_ k:Int,_ v:Float)->Float {
                let u=Float(k)*(2.472/6)-1.236
                let worn:Float=k==0 || k==6 ? 0.005:0.016
                let rag=sin(Float(k)*2.24+v*43)
                let fibre=sin(v*101+Float(k))
                return u+worn*(0.66*rag+0.34*fibre)
            }
            func point(_ u:Float,_ v:Float,_ extra:Float=0)->V3 {
                let line=mix(edge(column,v),edge(column+1,v),u)
                let tip=sq(1-v)
                let taper=1-0.54*airborne
                let mean=(edge(column,0.5)+edge(column+1,0.5))*0.5
                let shake=sin(clock*(5.7+11.1*wind)+v*8.5+line*5.7)
                let shiver=sin(clock*(10.7+8*wind)+u*5.3+seed)
                let lift=(0.005+wind*0.024)*tip*(1.15+shake*0.74) +
                    curl*(0.006+0.31*tip)*(1+0.18*shiver)+airborne*0.65
                let sweep=tip*curl*0.31+airborne*(1.15+0.97*wind)
                let y=panelBottom+unroll*(0.49+(v-0.49)*taper) +
                    curl*tip*0.16+airborne*(0.12+0.09*shiver)
                let q=V2(mean+(line-mean)*taper-side*sweep,y)
                return body.at(surface(q,side,lod,0.009+lift+extra))
            }
            func sheet(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ shade:V3) {
                m.quad(d,c,b,a,shade,.matte)
            }
            let tone=1+0.034*sin(seed*2.4)
            for j in 0..<pitch {
                let a=Float(j)/Float(pitch),b=Float(j+1)/Float(pitch)
                let wash=mix(0.862,1.052,b)*tone
                if lod==0 {
                    let crease:Float=0.47
                    sheet(point(0,a),point(crease,a),point(crease,b),point(0,b),kraft*(wash-0.035))
                    sheet(point(crease,a),point(1,a),point(1,b),point(crease,b),kraft*wash)
                } else {
                    sheet(point(0,a),point(1,a),point(1,b),point(0,b),kraft*wash)
                }
            }
            if lod<2 && peel<0.40 {
                let a:Float=column%2==0 ? 0.07:0.64
                sheet(point(a,0.890,0.0019),point(a+0.27,0.907,0.0019),
                      point(a+0.23,0.991,0.0019),point(a-0.016,1,0.0019),tape*tone)
                if lod==0 && column%2==0 {
                    sheet(point(0.14,0.052,0.0017),point(0.48,0.038,0.0017),
                          point(0.51,0.106,0.0017),point(0.14,0.126,0.0017),tape*0.87)
                }
            }
        }
    }
}
