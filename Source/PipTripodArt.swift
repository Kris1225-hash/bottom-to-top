import Foundation
import simd

extension PipTripod {
    struct Stock {
        let photographer:PipLadder.Stock
        let camera:ArtModel
        init?(_ art:ArtLibrary,_ detail:Int) {
            guard let person=PipLadder.Stock(art,detail),
                  let camera=art["portraitkit",detail] else {return nil}
            photographer=person;self.camera=camera
        }
        static let levels:[Stock?]=ArtLibrary.shared.map {art in
            [Stock(art,0),Stock(art,1)]
        } ?? [nil,nil]
    }

    static func inspect(_ s:Sample,back:Bool=false)->Viewpoint? {
        guard let second=s.papers.last else {return nil}
        let face=back ? second.back:second.face
        let left=s.papers.first?.face.p ?? face.p
        let point=back ? face.p:(left+face.p)*0.5
        let camera=back ? face.at(V3(0.042,0.119,0.241)):face.at(V3(0.058,-0.021,0.376))
        return Viewpoint(eye:camera,target:point,fov:back ? 0.52:0.872)
    }
}

extension Mesh {
    /// Layer the title set once per moving pass. Keep the same sampled can
    /// and camera if Loveday is hidden for a shot or has become a walker.
    func pipTripod(_ shot:PipTripod.Sample,detail:Int=0,character:Bool=true,
                   camera:Bool=true,showCan:Bool=true,heldLadder:Bool=false,
                   image:((Mesh,PipTripod.Paper)->Void)?=nil) {
        let lod=clamp(detail,0,1)
        guard let stock=PipTripod.Stock.levels[lod] else {return}
        let keep=t
        defer {t=keep}
        if camera {pipPortraitKit(shot.camera,stock.camera,shot.f,lod)}
        if showCan,let vessel=stock.photographer.can {
            drawModel(vessel,shot.can,ArtPaint())
        }
        if character {
            let rig=PipLadder.Sample(clock:shot.f,ladder:.identity,can:shot.can,actor:shot.actor,
                                     flow:0,tapIndex:0,footfalls:shot.footfalls,shake:0,handoff:false,elapsed:nil)
            for part in PipLadder.pose(rig,stock.photographer,useInsert:false,comb:true,radio:false) {
                drawPart(part.part,part.frame,part.paint)
            }
        }
        for paper in shot.papers where character || paper.number==0 && shot.f<14.40 {
            pipPrint(paper,detail:lod,heldLadder:heldLadder,image:image)
        }
        if character,let pencil=shot.pencil {
            t=pencil
            beam(V3(0,0,-0.102),V3.zero,0.0054,rgb(0xb67944),.matte,0.0054)
            beam(V3(0,0,-0.011),V3.zero,0.0031,rgb(0xd5aa81),.matte,0.0031)
            beam(V3(0,0,-0.004),V3.zero,0.0015,rgb(0x433b3e),.matte,0.0015)
            box(V3(0,0,-0.107),V3(0.0051,0.0051,0.010),rgb(0x78525b),.rubber)
        }
    }

    private func pipPortraitKit(_ rig:PipTripod.Camera,_ model:ArtModel,_ f:Float,_ detail:Int) {
        let paint=ArtPaint()
        let scale=rig.reduced
        for part in model.parts {
            switch part.name {
            case "print":continue
            case "stand":
                let folded=rig.stand.scaled(V3(1-0.26*scale,1-0.296/0.975*scale,1-0.26*scale))
                drawPart(part,folded.moved(part.pivot),paint)
            default:drawPart(part,rig.head.moved(part.pivot),paint)
            }
        }
        let blink = cos(f*(f < -3 ? 5.2:15.2))>0.23
        if blink,rig.lit>0.08 {
            t=rig.head
            let r:Float=detail==0 ? 0.0075:0.006
            crown(V3(0,1.0475,0.057),V3(r,r,0.0037),rgb(0xc83a28)*rig.lit,7,.glow)
        }
    }

    /// The artwork callback owns the 79 mm square inside the paper. The
    /// paper borders and reverse are shared with the physical film pack.
    func pipPrint(_ paper:PipTripod.Paper,detail:Int=0,heldLadder:Bool=false,
                  image:((Mesh,PipTripod.Paper)->Void)?=nil) {
        let keep=t
        defer {t=keep}
        t=paper.face
        box(.zero,V3(0.088,0.107,0.0012),rgb(0xeee5da),.matte)
        if let image {image(self,paper)}
        else {pipLatentPicture(paper,detail:detail)}
        if paper.writing>0,detail==0 {
            t=paper.back
            let ink=rgb(0x56545b)
            // The pencil comes to the real back of the page. Finish each
            // stroke in order and leave the stationery lettering very small.
            let word="FEBRUARY"
            let strokes=Int(ceil(Float(word.count)*sat(paper.writing)))
            if strokes>0 {
                let partial=String(word.prefix(strokes))
                let width=0.0067*Float(strokes)
                label(partial,V3(-0.0268+width/2,-0.013,0.0008),V2(width,0.0069),0x56545b,0)
                if heldLadder,paper.writing>0.92 {
                    label("HELD THE LADDER",V3(-0.003,-0.025,0.0008),V2(0.059,0.0047),0x56545b,0)
                }
                beam(V3(-0.025,-0.019,0.0008),V3(-0.017+0.044*paper.writing,-0.0194,0.0008),0.00031,ink)
            }
        }
    }

    private func pipLatentPicture(_ paper:PipTripod.Paper,detail:Int) {
        let w:Float=0.0395,shift:Float=0.0085,z:Float=0.00086
        let fade=sat(paper.exposed)
        func grade(_ c:Int)->V3 {lerp(rgb(0x2d2934),rgb(c),fade)}
        func flat(_ p:V2,_ q:V2,_ c:Int) {
            panel(V3(p.x,p.y+shift,z),V3(q.x,p.y+shift,z),V3(q.x,q.y+shift,z),V3(p.x,q.y+shift,z),grade(c))
        }
        flat(V2(-w,-w),V2(w,w),0x9caba6)
        if detail>0 || fade<0.14 {return}
        let sky:Float=paper.number==1 ? 0.014:0.034
        let low:Float=paper.number==1 ? -0.027:-0.020
        let depth=z+0.00005
        panel(V3(-w,-w+shift,depth),V3(w,-w+shift,depth),V3(w,sky+shift,depth),
              V3(-w,sky-0.006+shift,depth),grade(0x7a827c))
        panel(V3(-0.038,-0.019+shift,depth+0.00004),V3(0.019,-0.027+shift,depth+0.00004),
              V3(0.032,sky+0.009+shift,depth+0.00004),V3(-0.023,sky+0.002+shift,depth+0.00004),grade(0x455857))
        let line=depth+0.0001
        panel(V3(-0.031,low+shift,line),V3(0.032,low+shift,line),V3(0.024,0.005+shift,line),
              V3(-0.023,0.007+shift,line),grade(0x373c39))
        panel(V3(-0.019,0.006+shift,line),V3(0.020,0.006+shift,line),V3(0.014,0.020+shift,line),
              V3(-0.013,0.021+shift,line),grade(0x738982))
        if paper.number==1 {
            beam(V3(0.017,0.020+shift,line+0.00007),V3(0.030,-0.018+shift,line+0.00007),0.0023,grade(0xaa8d69))
            beam(V3(0.018,0.027+shift,line+0.00007),V3(0.018,0.013+shift,line+0.00007),0.0039,grade(0xb09983))
        }
        var rng=RNG(resuming:UInt64(82913+paper.number))
        for _ in 0..<18 {
            let x=rng.range(-0.037,0.037),y=rng.range(-0.037,0.037)+shift
            tri(t.at(V3(x,y,line+0.00019)),t.at(V3(x+0.0014,y,line+0.00019)),
                t.at(V3(x+0.0005,y+0.001,line+0.00019)),grade(rng.f()>0.46 ? 0xa1a8a1:0x65736c))
        }
    }
}
