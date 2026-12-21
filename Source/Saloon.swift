import Foundation
import simd

extension CarTrim {
    func saloon(_ mesh:Mesh,_ shell:Basis,_ paint:ArtPaint) {
        guard let art=ArtLibrary.shared else {return}
        func item(_ model:String,_ p:V3,_ reflected:Bool=false) {
            guard let shape=art[model,0] else {return}
            let b=shell.moved(p)
            mesh.drawModel(shape,reflected ? b.scaled(V3(-1,1,1)):b,paint)
        }
        for seat in WrenCab.chairs {item("wrenchair",seat,seat.x>0)}
        item("wrenbench",WrenCab.back)
        item("wrenstow",WrenCab.shelf)
        item("wrenfare",WrenCab.reader)
        mesh.t=shell
        let control=rgb(0x22323a)
        for edge:Float in [-1,1] {
            for z:Float in [-1.865,0,1.843] {
                let lamp=V3(edge*0.433,2.478,z)
                mesh.box(lamp,V3(0.142,0.024,1.418),control)
                mesh.box(lamp-up*0.014,V3(0.087,0.01,1.366),rgb(0xfff2d5),running ? .lit:.trim)
            }
        }
    }
}

extension Mesh {
    // The bus uses the same animated steering and instrument mount as
    // the car fleet. The desk finishes at the partition, leaving the
    // glass entrance visible over the driver's left shoulder.
    func driverPod(_ s:Run,_ palette:ArtPaint) {
        let trim=rgb(0x163642),skirt=rgb(0x1e2932),seal=rgb(0x10151b),amber=rgb(0xffbf42)
        t = .identity
        box(V3(-0.04,-1.265,0.012),V3(1.04,0.064,1.28),skirt,.rubber)
        box(V3(-0.026,-0.79,0.814),V3(1.074,0.866,0.322),skirt)
        box(V3(-0.539,-0.461,0.098),V3(0.076,0.14,1.214),trim)
        box(V3(-0.547,-0.385,0.043),V3(0.081,0.025,1.067),amber)
        box(V3(-0.552,-1.001,1.07),V3(2.142,0.894,0.218),skirt)
        box(V3(-0.557,-0.535,1.033),V3(2.163,0.081,0.357),trim)
        for x:Float in [-1.58,0.527] {
            let base=V3(x,-0.553,1.084),top=V3(x,0.535,0.899)
            segment(base,top,0.078,trim,.matte,0.095)
            segment(base+V3(0,0,-0.051),top+V3(0,0,-0.051),0.046,seal,.rubber,0.029)
            box(V3(x,0.536,0.182),V3(0.105,0.108,1.514),seal,.rubber)
        }
        box(V3(-0.507,0.626,0.297),V3(2.217,0.168,1.413),trim)
        box(V3(-0.517,0.518,0.872),V3(2.153,0.119,0.173),seal)
        box(V3(-0.364,0.414,0.476),V3(0.021,0.288,0.032),seal)
        box(V3(0.542,-0.917,0.026),V3(0.11,0.615,1.656),trim)
        box(V3(0.531,-0.617,0),V3(0.164,0.043,1.55),skirt)
        box(V3(0.563,-0.116,0.613),V3(0.052,1.376,0.045),seal)
        // Same rigid door leaves and validator positions as the exterior.
        let shift=Basis(-Vehicle.wren.eye)
        if let body=ArtLibrary.shared?["wren",0] {
            for fore in [false,true] {
                let part=body[joint:fore ? "entryFore":"entryAft"]
                let offset=part.pivot+WrenDoor.offset(fore,s.shift?.opening ?? 0)
                let solid=ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.filter{$0.material != .window})
                drawPart(solid,shift.moved(offset),palette)
            }
        }
        if let box=ArtLibrary.shared?["wrenfare",0] {drawModel(box,shift.moved(WrenCab.reader),palette)}
        t=shift
        self.box(V3(-0.54,0.296,2.59),V3(1.15,0.064,1.54),skirt,.rubber)
        self.box(V3(-1.124,0.331,2.597),V3(0.059,0.009,1.112),amber)
        self.box(V3(-1.124,1.33,3.19),V3(0.089,2.063,0.069),seal)
        self.box(V3(-1.121,1.33,2.001),V3(0.088,2.063,0.077),seal)
        beam(V3(-0.52,0.329,1.95),V3(-0.52,2.3,1.95),0.033,amber,.paint,0.033)
        t = .identity
        label(s.shift?.label ?? "24  STEEL END",V3(-0.392,-0.157,0.638),V2(0.243,0.039),0xffbb45,back:true)
    }
}
