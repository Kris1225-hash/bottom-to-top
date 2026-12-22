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
        if pipBus != nil {PipBusArt.rearChairs(mesh,shell:shell)}
        else {item("wrenbench",WrenCab.back)}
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

extension CarTrim {
    func rearTaxiSaloon(_ mesh:Mesh,_ shell:Basis,_ leaf:Basis,_ pose:BoxSeat.Pose,_ paint:ArtPaint) {
        let previous=mesh.t
        defer {mesh.t=previous}
        let vinyl=rgb(0x4f604c),edge=rgb(0x354a3b),worn=rgb(0x708167)
        let rubber=rgb(0x242b2c),steel=rgb(0x879495),floor=rgb(0x343331)
        mesh.t=shell
        mesh.box(V3(0,0.310,-1.106),V3(1.512,0.061,1.212),floor,.rubber)
        mesh.box(V3(0,0.395,-1.636),V3(1.428,0.218,0.094),rubber)
        // Faceted wheel housings lift away from the entry side of the floor.
        for side:Float in [-1,1] {
            mesh.box(V3(side*0.717,0.492,-1.490),V3(0.184,0.288,0.367),rubber)
            mesh.box(V3(side*0.648,0.419,-1.442),V3(0.207,0.118,0.412),edge,.trim)
        }
        mesh.box(V3(-0.814,0.299,-0.635),V3(0.132,0.045,0.838),rubber,.rubber)
        mesh.box(V3(-0.821,0.326,-0.616),V3(0.079,0.013,0.646),steel,.metal)
        mesh.box(V3(-0.798,0.740,-1.047),V3(0.049,0.090,0.024),steel,.metal)
        mesh.cylinder(BoxSeat.hinge,0.019,0.109,steel,8,.metal,cap:false)
        mesh.t=shell.moved(V3(0,0.873,-1.542),0,-0.169)
        mesh.box(V3(0,0,-0.019),V3(1.391,0.588,0.121),edge)
        for side:Float in [-1,1] {
            let x=side*0.347
            mesh.panel(V3(x-0.331,-0.258,0.056),V3(x+0.331,-0.258,0.056),
                       V3(x+0.331,0.258,0.056),V3(x-0.331,0.258,0.056),vinyl,.trim)
            mesh.panel(V3(x-0.292,0.166,0.063),V3(x+0.292,0.166,0.063),
                       V3(x+0.292,0.183,0.063),V3(x-0.292,0.183,0.063),worn,.trim)
        }
        mesh.t=shell
        for x:Float in [-0.499,0.499] {
            mesh.beam(V3(x-0.074,BoxSeat.benchHinge.y,BoxSeat.benchHinge.z),
                      V3(x+0.074,BoxSeat.benchHinge.y,BoxSeat.benchHinge.z),0.032,steel,.metal)
        }
        // The bench hinges on the back edge. Bevels on the woolcloth and
        // a less saturated sitting patch describe its use in a close view.
        mesh.t=BoxSeat.cushionFrame(shell,pose.seat)
        mesh.cabSeatPad(V3(0,0.609,-1.099),vinyl,edge,worn)
        for x:Float in [-0.312,0.302] {
            mesh.beam(V3(x,0.676,-1.296),V3(x,0.676,-0.930),0.008,worn,.trim)
        }
        mesh.box(V3(-0.530,0.539,-0.942),V3(0.106,0.011,0.176),steel,.metal)
        mesh.t=shell
        mesh.cabTicketBook(BoxSeat.paper)
        let dome=BoxSeat.courtesy+up*0.091
        // The flat gasket sits flush on the underside of the roof.
        mesh.panel(dome+V3(-0.064,0,-0.096),dome+V3(0.064,0,-0.096),
                   dome+V3(0.064,0,0.096),dome+V3(-0.064,0,0.096),rubber,.rubber)
        mesh.box(dome-up*0.011,V3(0.11,0.021,0.162),rgb(0xffdeae)*(0.28+pose.lamp),pose.lamp>0.1 ? .lit:.trim)

        mesh.t=leaf
        let door=rgb(0x4c6052),leather=rgb(0x273b36),chrome=rgb(0x9ba9a2)
        let a=V3(-0.857,0.390,-0.987),b=V3(-0.852,0.391,-0.243)
        let c=V3(-0.841,0.943,-0.242),d=V3(-0.851,0.943,-1.061)
        mesh.panel(d,c,b,a,door,.trim)
        mesh.beam(a,d,0.034,rubber,.rubber)
        mesh.beam(b,c,0.034,rubber,.rubber)
        mesh.beam(c,d,0.039,leather,.trim)
        let handle=V3(-0.787,0.740,-0.692)
        mesh.box(handle,V3(0.100,0.097,0.327),leather,.trim)
        mesh.beam(handle+V3(0.055,0.057,-0.120),handle+V3(0.055,0.057,0.097),0.030,chrome,.metal)
        mesh.box(V3(-0.823,0.491,-0.669),V3(0.044,0.082,0.374),leather,.trim)
        mesh.box(V3(-0.831,0.810,-1.056),V3(0.051,0.040,0.021),chrome,.metal)
        let topFront=V3(-0.746,1.445,-0.232),topRear=V3(-0.740,1.431,-1.079)
        mesh.beam(c,topFront,0.029,rubber,.rubber)
        mesh.beam(topFront,topRear,0.027,rubber,.rubber)
        mesh.beam(topRear,d,0.030,rubber,.rubber)
    }
}

extension Mesh {
    fileprivate func cabSeatPad(_ p:V3,_ face:V3,_ hem:V3,_ piping:V3) {
        func loop(_ x:Float,_ y:Float,_ z:Float,_ corner:Float)->[V3] {
            [V3(-x+corner,y,-z),V3(x-corner,y,-z),V3(x,y,-z+corner),V3(x,y,z-corner),
             V3(x-corner,y,z),V3(-x+corner,y,z),V3(-x,y,z-corner),V3(-x,y,-z+corner)].map{p+$0}
        }
        let base=loop(0.626,-0.061,0.284,0.041)
        let middle=loop(0.666,-0.030,0.319,0.053)
        let topEdge=loop(0.666,0.027,0.319,0.055)
        let top=loop(0.632,0.065,0.284,0.037)
        for i in 0..<8 {
            let j=(i+1)%8
            panel(base[i],middle[i],middle[j],base[j],hem,.trim)
            panel(middle[i],topEdge[i],topEdge[j],middle[j],face,.trim)
            panel(topEdge[i],top[i],top[j],topEdge[j],piping*0.83,.trim)
            tri(t.at(p-V3(0,0.061,0)),t.at(base[i]),t.at(base[j]),hem,.trim)
            tri(t.at(p+V3(0,0.065,0)),t.at(top[j]),t.at(top[i]),face,.trim)
        }
    }

    fileprivate func cabTicketBook(_ p:V3) {
        let root=t
        defer {t=root}
        t=root.moved(p,0.197)
        let cover=rgb(0x534543),paper=rgb(0xd5bd92),tear=rgb(0xe9d8b0)
        box(V3(0,0.001,0),V3(0.306,0.012,0.198),cover)
        box(V3(0,0.010,0),V3(0.281,0.014,0.182),paper)
        box(V3(0,0.012,0),V3(0.013,0.023,0.189),rgb(0x735343))
        let torn=[
            V3(0.008,0.024,-0.087),V3(0.134,0.021,-0.086),V3(0.137,0.028,0.043),
            V3(0.116,0.045,0.082),V3(0.089,0.031,0.067),V3(0.053,0.024,0.087),
            V3(0.007,0.027,0.086)
        ]
        for i in 1..<(torn.count-1) {
            tri(t.at(torn[0]),t.at(torn[i+1]),t.at(torn[i]),tear)
        }
        let print=rgb(0x847866),stamp=rgb(0x884842)
        func ink(_ x:Float,_ z:Float,_ w:Float,_ d:Float,_ color:V3,_ y:Float=0.020) {
            panel(V3(x-w/2,y,z-d/2),V3(x-w/2,y,z+d/2),V3(x+w/2,y,z+d/2),V3(x+w/2,y,z-d/2),color)
        }
        for i in 0..<4 {
            ink(-0.076,Float(i)*0.026-0.035,0.081-0.006*Float(i),0.004,print)
        }
        ink(-0.090,-0.066,0.054,0.010,stamp)
        t=root.moved(p+V3(0.111,-0.004,0.141),-0.271)
        box(.zero,V3(0.108,0.005,0.049),rgb(0x9eaaa1))
        ink(0.021,0,0.008,0.041,print,0.004)
    }
}
