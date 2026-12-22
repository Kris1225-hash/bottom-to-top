import Foundation
import simd

extension PaperPlace {
    var edition:Wrapper.Edition {Wrapper.byArea[area] ?? Wrapper.editions[0]}
    var pressRoot:Basis {Basis(v3(p,h),yaw)}
    var newsPaint:ArtPaint {
        var ink=ArtPaint()
        ink.door=rgb(edition.ink)
        return ink
    }
}

/// The enamel, the stock and the painted boards stream with the street.
/// A dispenser hinge and bill text stay live, even when the tile is cached.
extension TileBuilder {
    func newsStands() {
        let old=mesh.t
        defer {mesh.t=old}
        for place in atlas.paperPlaces where tile==Tile(place.p) {
            let ink=place.newsPaint
            let rack=place.pressRoot
            mesh.t=rack
            switch place.kind {
            case .box:
                guard let box=ArtLibrary.shared?["paperbox",min(2,lod)] else {continue}
                mesh.drawPart(box[joint:"body"],rack,ink)
                if lod<2 {
                    mesh.label("THE WRAPPER",V3(0,1.196,0.295),V2(0.629,0.126),0xbb251d,0)
                    mesh.label(String(place.id),V3(0,0.775,-0.256),V2(0.136,0.057),0x252830,0,back:true)
                }
            case .kiosk:
                if let building=ArtLibrary.shared?["vintagepress",min(lod,2)] {
                    mesh.drawModel(building,rack,ink)
                }
                mesh.label("THE WRAPPER",V3(0,2.185,0.929),V2(1.99,0.239),0xb6221c,0)
                if lod<2,let bundle=ArtLibrary.shared?["foldedcopy",min(lod,1)] {
                    let rest=rack.moved(V3(-0.58,1.071,0.335))
                    mesh.drawModel(bundle,rest,ink)
                    mesh.t=rest.moved(.zero,0,pi/2)
                    mesh.label("THE WRAPPER",V3(0,0.12,0.0142),V2(0.334,0.036),0xf5edce,0)
                }
            }
            if let p=place.board,let h=place.boardHeight,let board=ArtLibrary.shared?["crier",min(lod,2)] {
                mesh.drawModel(board,Basis(v3(p,h),place.yaw),ink)
            }
        }
    }
}

extension Scoop {
    /// Break a real headline into the fewest short lines that fit a bill.
    /// Lines are balanced from the end so the last word gets some space.
    func placard(_ columns:Int)->[String] {
        var words=head.split(separator:" ").map(String.init)
        var lines=[String]()
        let width=max(columns,(head.count+4)/5)
        while var line=words.popLast() {
            while let word=words.last,line.count+word.count+1<=width {
                line=word+" "+line
                words.removeLast()
            }
            lines.append(line)
        }
        return lines.reversed()
    }
}

extension Mesh {
    func paperPrint(_ g:Game,_ cam:Viewpoint,_ nearby:[PaperPlace]) {
        guard !nearby.isEmpty else {return}
        let was=t
        defer {t=was}
        let eye=xz(cam.eye),s=g.visible
        for site in nearby {
            let d=distance_squared(eye,site.p)
            if dot(site.p-eye,xz(cam.forward)) < -4 {continue}
            let rack=site.pressRoot
            let reading=g.reader?.source==site.id ? g.reader:nil
            let open=reading?.flap ?? 0
            if site.kind == .box,let cabinet=ArtLibrary.shared?["paperbox",d<sq(14) ? 0:1] {
                let door=cabinet[joint:"flap"]
                drawPart(door,rack.moved(door.pivot,0,open*(0.494*pi)),site.newsPaint)
            }
            guard d<sq(25) else {continue}
            let issue=reading?.issue ?? (s.papers ?? PaperFile()).issue(site.area,clock:s.clock)
            guard let lead=Wrapper.articles[issue.lead] else {continue}
            if site.kind == .box && d<sq(12) {
                t=rack
                let z:Float=0.246
                box(V3(0,1.024,z),V3(0.308,0.049,0.0018),rgb(0xbe271f),.matte)
                label("THE WRAPPER",V3(0,1.024,z+0.001),V2(0.29,0.041),0xfff3d9,0)
                label(site.edition.name,V3(0,0.975,z),V2(0.294,0.025),site.edition.ink,0)
                let rows=lead.placard(14)
                let gap=0.219/Float(max(3,rows.count))
                for (i,line) in rows.enumerated() {
                    let y:Float=0.852+gap*(Float(rows.count-1)*0.5-Float(i))
                    label(line,V3(0,y,z),V2(0.302,gap*0.94),0x181d21,0)
                }
                for i in 0..<5 {
                    let a=Float(i)
                    box(V3(0,0.724-a*0.012,z),V3(i==4 ? 0.214:0.291,0.004,0.0013),rgb(0x776c5c))
                }
            }
            if let p=site.board,let h=site.boardHeight {
                t=Basis(v3(p,h),site.yaw)
                label("THE WRAPPER",V3(0,0.857,0.195),V2(0.439,0.064),0xb4271c,0)
                label(site.edition.name,V3(0,0.784,0.195),V2(0.462,0.042),site.edition.ink,0)
                let rows=lead.placard(11)
                let gap=0.512/Float(max(3,rows.count))
                for (i,line) in rows.enumerated() {
                    let y:Float=0.491+gap*(Float(rows.count-1)*0.5-Float(i))
                    label(line,V3(0,y,0.195),V2(0.457,0.978*gap),0x182023,0)
                }
            }
            if let paper=reading,paper.opening,let folded=ArtLibrary.shared?["foldedcopy",0] {
                let u=site.kind == .box ? ease(0.226,0.526,paper.age):ease(0.032,0.354,paper.age)
                let start=site.kind == .box ? V3(0,0.713,0.222):V3(-0.58,1.093,0.335)
                let finish=V3(0,1.29,site.kind.readerDistance-0.27)
                // Slide below the door before the wrist turns upward.
                let point:V3
                if site.kind == .box {
                    let reach=ease(0,0.63,u),raise=ease(0.59,1,u)
                    point=V3(0,mix(start.y,finish.y,raise),mix(start.z,finish.z,reach))
                } else {point=lerp(start,finish,u)+V3(0,sin(pi*u)*0.083,0)}
                let angle:Float=site.kind == .box ? -0.5*pi*(1-ease(0,0.52,u)):0
                if u>0.01 {
                    let root=rack.moved(point,0.087*u,angle-u*0.256,0.043*sin(pi*u))
                    drawModel(folded,root,site.newsPaint)
                    t=root.moved(.zero,0,pi/2)
                    label("THE WRAPPER",V3(0,0.12,0.0142),V2(0.334,0.036),0xfff2de,0)
                }
            }
        }
    }
}
