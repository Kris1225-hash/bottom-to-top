import Foundation
import simd

/// Render state follows the completed link, including after a road-book
/// load. The crane base and its collision footprint are the existing lot.
struct SlipwayScenery {
    static let crane=V2(833,22739)
    static let fitting="slipway-jib"
    static let turned:Float=pi*5/180

    let night:Bool
    let craneLamp:Bool
    let dot:Bool
    let shug:Bool
    let waving:Bool
    let slew:Float
    let voice:String?

    init(_ s:Run) {
        let show=s.story?.slipway
        func heard(_ link:SlipwayLink)->Bool {show?.has(link)==true}
        night=s.hours>=20.5 || s.hours<5.5
        craneLamp=night && !heard(.held) && show?.active != .held
        let homeFromChips=heard(.herring) || show?.active == .herring && (show?.line ?? 0)>=2
        let firstTrip=heard(.two) && !heard(.fork)
        let secondTrip=heard(.stack) && !homeFromChips
        dot = !firstTrip && !secondTrip
        shug=night && heard(.stack) && !secondTrip
        waving=show?.active == .wave && !night
        slew=heard(.wave) || waving ? Self.turned:0
        voice=show?.cue?.voice
    }
}

/// The packs are single-part meshes. Partition the original material
/// batches once without depending on triangle order or changing the pack.
struct SlipwayStock {
    let body:ArtPart
    let detail:ArtPart
    let level:Int
    private init(_ part:ArtPart,_ name:String,_ level:Int,_ contains:(ArtBatch,ArtFace)->Bool) {
        var body=[ArtBatch](),detail=[ArtBatch]()
        for batch in part.pieces {
            let inside=batch.faces.filter{contains(batch,$0)}
            let outside=batch.faces.filter{!contains(batch,$0)}
            if !outside.isEmpty {body.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:outside))}
            if !inside.isEmpty {detail.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:inside))}
        }
        self.body=ArtPart(name:part.name,pivot:part.pivot,pieces:body)
        self.detail=ArtPart(name:name,pivot:part.pivot,pieces:detail)
        self.level=level
    }
    static func crane(_ model:ArtModel,_ level:Int)->Self? {
        guard model.parts.count==1,let part=model.parts.first,part.pivot == .zero else {return nil}
        let split=Self(part,SlipwayScenery.fitting,level) { _,face in
            let lo=simd_min(face.a,simd_min(face.b,face.c))
            let hi=simd_max(face.a,simd_max(face.b,face.c))
            let edge=max(abs(lo.x),abs(hi.x),abs(lo.z),abs(hi.z))
            // The square slewing platform is 5.6 m across at y=39.2.
            // The mast's last braces reach y=39.31 but stay inside 2.2 m.
            let platform=lo.y>=39.18 && edge>2.75 && edge<2.83
            let hangingGear=lo.y>16.7 && edge>2.86
            return lo.y>39.33 || platform || hangingGear
        }
        return split.body.pieces.isEmpty || split.detail.pieces.isEmpty ? nil:split
    }
    static func boat(_ model:ArtModel,_ level:Int)->Self? {
        guard model.parts.count==1,let part=model.parts.first,part.pivot == .zero else {return nil}
        let split=Self(part,"wheelhouse-panes",level) { batch,face in
            guard batch.material == .window else {return false}
            let lo=simd_min(face.a,simd_min(face.b,face.c))
            let hi=simd_max(face.a,simd_max(face.b,face.c))
            // Exclude the engine skylight, portholes and navigation lamps.
            return lo.y>=3.49 && hi.y<=4.34 && lo.z>=(-4.46) && hi.z<=(-2.44) && lo.x>=(-1.11) && hi.x<=1.11
        }
        return split.body.pieces.isEmpty || split.detail.pieces.isEmpty ? nil:split
    }
    static let cranes=(0..<3).map { level in
        ArtLibrary.shared?["dockcrane",level].flatMap{crane($0,level)}
    }
    static let boats=(0..<3).map { level in
        ArtLibrary.shared?["puffer",level].flatMap{boat($0,level)}
    }

    static func recolour(_ part:ArtPart,_ material:Paint,_ tint:V3,windowsOnly:Bool=false)->ArtPart {
        let pieces=part.pieces.map { b in
            if windowsOnly && b.material != .window {return b}
            return ArtBatch(channel:0,material:material,color:tint,faces:b.faces)
        }
        return ArtPart(name:part.name,pivot:part.pivot,pieces:pieces)
    }
}

extension Mesh {
    func slipwayJib(_ fitting:TurningPart,_ scene:SlipwayScenery,_ seconds:Float) {
        // Pivot is the vertical bearing at the top of the original lot.
        // The packs use a single origin on that same vertical axis.
        let base=fitting.base.moved(.zero,scene.slew)
        let colour=scene.craneLamp ? rgb(0xe5a64c):rgb(0x253745)
        let model=SlipwayStock.recolour(fitting.part,scene.craneLamp ? .lit:.matte,colour,windowsOnly:true)
        drawPart(model,base,fitting.paint)
        if scene.craneLamp && !fitting.part.pieces.contains(where:{$0.material == .window}) {
            // The far mesh retains the cab but elides its glazing.
            t=base
            panel(V3(2.97,37.76,2.922),V3(4.84,37.76,2.922),V3(4.84,38.81,2.922),V3(2.97,38.81,2.922),colour,.lit)
            t = .identity
        }
        if scene.waving && fitting.part.pieces.contains(where:{$0.material == .window}) {
            t=base
            // A sleeve comes through the open side; its upper arm remains in the cab.
            let sway=sin(seconds*6.1)*0.20
            beam(V3(3.45,38.17,2.89),V3(3.53,38.48,3.12),0.13,rgb(0x29373b))
            beam(V3(3.53,38.48,3.12),V3(3.44+sway,38.86,3.20),0.12,rgb(0x29373b))
            crown(V3(3.42+sway,38.94,3.21),V3(0.092,0.145,0.07),rgb(0x935f43),6,.matte)
            t = .identity
        }
    }

    func slipwayBoat(_ stock:SlipwayStock,_ bob:Basis,_ eye:V3,_ scene:SlipwayScenery,_ seconds:Float,_ panes:Mesh?) {
        drawPart(stock.body,bob,ArtPaint())
        // Mids and distance use the stock opaque cabin. Its own panes stay
        // visible on all sides without substituting the expensive near mesh.
        if stock.level>0 || !scene.night {
            let glass=scene.night ? SlipwayStock.recolour(stock.detail,.lit,rgb(0xd79548)):stock.detail
            drawPart(glass,bob,ArtPaint())
            return
        }
        if let panes {panes.drawPart(stock.detail,bob,ArtPaint())}

        // In the near mesh the pane apertures are real. Light the interior
        // behind the figures, so heads and shoulders work at a three-quarter
        // angle and can pass in and out of view behind the mullions.
        let displacement=eye-bob.p
        let sx:Float=dot(displacement,bob.x)>=0 ? -1:1
        let sz:Float=dot(displacement,bob.z)+3.45>=0 ? -1:1
        let x=sx*0.891,z:Float=sz<0 ? -4.285:-2.59
        t=bob
        panel(V3(x,3.39,-4.29),V3(x,3.39,-2.58),V3(x,4.38,-2.58),V3(x,4.38,-4.29),rgb(0xd99548),.lit)
        panel(V3(-0.895,3.39,z),V3(0.895,3.39,z),V3(0.895,4.38,z),V3(-0.895,4.38,z),rgb(0xefb56b),.lit)
        box(V3(0,4.41,-3.44),V3(1.80,0.07,1.69),rgb(0x96663d),.lit)
        box(V3(0.02,3.28,-3.07),V3(1.27,0.17,0.25),rgb(0x583821),.matte)
        if scene.dot {wheelhousePerson(bob,V3(-0.40,2.51,-2.94),seconds,scene.voice=="dot",false)}
        if scene.shug {wheelhousePerson(bob,V3(0.44,2.51,-3.29),seconds,scene.voice=="shug",true)}
        t = .identity
    }

    private func wheelhousePerson(_ bob:Basis,_ at:V3,_ seconds:Float,_ speaking:Bool,_ shug:Bool) {
        let lean=sin(seconds*(speaking ? 3.0:1.35)+(shug ? 0.97:0))
        t=bob.moved(at,lean*(speaking ? 0.16:0.065))
        let dark=rgb(shug ? 0x171b1b:0x241710)
        let y:Float=shug ? 1.58:1.49
        let head=V3(lean*0.022,y,0)
        let width:Float=shug ? 0.229:0.195
        crown(V3(0,1.03,0),V3(width,0.35,0.14),dark,7,.matte)
        beam(V3(0,1.11,0),V3(0,1.45,0),0.112,dark)
        crown(head,V3(0.132,0.176,0.119),dark,7,.matte)
        if shug {
            cylinder(head+V3(0,0.118,0.026),0.148,0.052,dark,8,.matte)
        } else {
            crown(head+V3(-0.015,0.073,-0.105),V3(0.105,0.107,0.080),dark,6,.matte)
        }
        beam(V3(width*0.64,1.18,0.01),V3(width*0.78,0.99,0.30+0.029*lean),0.091,dark)
    }
}
