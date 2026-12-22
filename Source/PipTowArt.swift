import simd

/// The spare stern uses the original netter's hull and sawn edges. It
/// has a different paint job, a lowered fit and its own open accommodation.
enum PipTowArt {
    static let number=9778
    static let driver=5146
    static let cargoScale=V3(0.555,0.632,0.655)
    static let cargoLocal=V3(0,1.432,-1.945)
    static let bunk=V3(-0.615,1.320,-1.220)
    static let kettle=V3(0.575,1.402,-1.510)

    struct Frame {
        let road,van,trailer,load,boat,cut:Basis
        let ball:V3
        var bunk:V3 {load.at(PipTowArt.bunk)}
        var kettle:V3 {load.at(PipTowArt.kettle)}
    }

    struct Cargo {
        let solid,panes:ArtPart

        init(_ stern:ArtPart) {
            var shell=[ArtBatch](),glass=[ArtBatch]()
            // The netter goes under a bridge with its masts on deck.
            // Keep the wheelhouse and clip the narrow upright top hamper.
            let ceiling=[V4(0,-1,0,2.705)]
            for group in stern.pieces {
                var kept=[ArtFace](),waste=[ArtFace]()
                for f in group.faces {
                    if min(f.a.y,f.b.y,f.c.y)>2.705 {continue}
                    if max(f.a.y,f.b.y,f.c.y)<=2.705 {kept.append(f)}
                    else {
                        BodySkin.trim(f,ceiling,&kept,&waste)
                        waste.removeAll(keepingCapacity:true)
                    }
                }
                guard !kept.isEmpty else {continue}
                let part=ArtBatch(channel:group.channel,material:group.material,color:Self.paint(group.color),faces:kept)
                if group.material == .window {glass.append(part)} else {shell.append(part)}
            }
            solid=ArtPart(name:"Pip tow hull",pivot:stern.pivot,pieces:shell)
            panes=ArtPart(name:"Pip tow wheelhouse glass",pivot:stern.pivot,pieces:glass)
        }

        static func paint(_ color:V3)->V3 {
            let tones=[(0xf29bb5,0x456774),(0xe98ba8,0x385763),(0xf6adc3,0x587987),(0xe7a3b4,0x497281),
                       (0x6e3b49,0x463c39)]
            if let match=tones.first(where:{length_squared(rgb($0.0)-color)<0.00015}) {return rgb(match.1)}
            return color
        }
    }

    static let cargo:[Cargo?]=(0...2).map{lod in
        (ArtLibrary.shared?["seathrift",lod]).map{Cargo($0[joint:"stern"])}
    }

    static func frame(_ p:PipTow.Pose,_ catalog:Catalog)->Frame {
        let stock=Chassis.frame(catalog,p.p,p.yaw,PipTow.van,true)
        let van=Chassis(stock,V2(p.pitch,p.roll),p.turn,p.travel).shell
        let ball=van.at(V3(0,PipTow.ballHeight,PipTow.vanBall))
        let right=dir(p.trailerYaw+pi/2)
        let leftY=catalog.contactY(p.axle-right*PipTow.track/2)
        let rightY=catalog.contactY(p.axle+right*PipTow.track/2)
        let y=(leftY+rightY)/2
        let tilt=clamp(atan2(ball.y-y-PipTow.ballHeight,PipTow.axleFromHitch),-0.16,0.16)
        let bank=clamp(atan2(rightY-leftY,PipTow.track),-0.18,0.18)
        let base=Basis(v3(p.axle,y+0.004),p.trailerYaw,tilt,bank)
        let sprung=base.moved(V3(0,0.48,0),0,0,p.loadRoll*0.48).moved(V3(0,-0.48,0))
        let cut=sprung.moved(cargoLocal,pi)
        return Frame(road:stock,van:van,trailer:base,load:sprung,boat:cut.scaled(cargoScale),cut:cut,ball:ball)
    }

    static func lamps(_ p:PipTow.Pose,_ f:Frame,_ eye:V3,_ power:Float)->TrafficPool? {
        let d=distance(eye,f.van.p)
        guard d<58,p.brakes || power>0.015,let lamps=LampRig.fleet[PipTow.van.rawValue] else {return nil}
        let (a,b,_)=lamps.emitters(f.van,PipTow.van.length)
        let rear=f.trailer.at(V3(0,0.55,-2.15))
        return TrafficPool(front:(a+b)*0.5,rear:rear,forward:f.van.z,
                           power:power,red:p.brakes ? 0.38+0.62*power:0.27*power,distance:d)
    }
}

extension Mesh {
    /// Draw the van and both physical bodies from one committed state.
    /// The returned frames let the caller point Jo and Loveday at the cut.
    func pipTow(_ tow:PipTow,on route:PipTow.Route,catalog:Catalog,run:Run,
                eye:V3,glass:Mesh?=nil,lampPower:Float=0)->PipTowArt.Frame? {
        guard tow.exists else {return nil}
        let p=tow.pose(on:route)
        let d=min(distance_squared(xz(eye),p.p),distance_squared(xz(eye),p.axle))
        guard d<sq(191) else {return nil}
        let frame=PipTowArt.frame(p,catalog)
        let level=d<sq(28) ? 0:d<sq(73) ? 1:2
        let model=PipTow.van,number=PipTowArt.number
        var cab:CarTrim?
        if level==0,let glass,let skin=BodySkin.fleet[model.rawValue] {
            cab=CarTrim(skin,glass,run,nil,false,true,number,PipTowArt.driver,detail:d<sq(20) ? 0:1)
        }
        motor(model,Skipper.Livery.halfBoard.color,frame.road,detail:level,steer:p.turn,spin:p.travel/0.35,
              stop:p.brakes,lights:lampPower>0.015,time:run.clock,number:number,
              suspension:V2(p.pitch,p.roll),cab:cab,skipper:.rival)
        let former=t
        defer {t=former}
        towRunningGear(p,frame,level,lampPower)
        if let cargo=PipTowArt.cargo[level] {
            drawPart(cargo.solid,frame.boat.moved(cargo.solid.pivot),ArtPaint())
            let target=(level<=1 ? glass:nil) ?? self
            target.drawPart(cargo.panes,frame.boat.moved(cargo.panes.pivot),ArtPaint())
        } else {towLowHull(frame,level)}
        if level<2 {towBunk(frame,level)}
        return frame
    }

    private func towRunningGear(_ p:PipTow.Pose,_ frame:PipTowArt.Frame,_ lod:Int,_ light:Float) {
        let dock=frame.trailer,steel=rgb(0x717a7c),zinc=rgb(0x939594),dark=rgb(0x383d3e)
        let slate=rgb(0x48413f),wood=rgb(0x76513e)
        let old=t;defer {t=old}
        t=dock
        box(V3(0,0.450,-0.041),V3(1.915,0.106,3.99),wood,.matte)
        for side:Float in [-1,1] {
            box(V3(side*0.892,0.375,-0.042),V3(0.099,0.121,4.100),steel,.metal)
            box(V3(side*0.949,0.432,-0.038),V3(0.043,0.126,4.16),zinc,.metal)
        }
        for z:Float in [-1.948,-0.73,0.05,1.17,1.938] {
            box(V3(0,0.364,z),V3(1.84,0.102,0.102),steel,.metal)
        }
        if lod<2 {
            let blocks:[(z:Float,keel:Float,bilge:Float,rail:Float)]=[(-1.22,0.729,0.932,2.169),(0.76,0.977,1.236,2.271)]
            for (z,keel,bilge,rail) in blocks {
                box(V3(0,0.557,z),V3(1.57,0.112,0.24),wood)
                box(V3(0,(0.578+keel)*0.5,z),V3(0.318,keel-0.578,0.22),wood)
                let strap=rgb(0x957940)
                func tied(_ side:Float)->V3 {dock.localPoint(frame.load.at(V3(side*0.882,rail,z+0.04)))}
                for side:Float in [-1,1] {
                    beam(V3(side*0.80,0.556,z),V3(side*0.48,bilge-0.024,z),0.13,wood,.matte,0.20)
                    beam(V3(side*0.972,0.473,z-0.29),tied(side),0.030,strap,.trim,0.028)
                }
                beam(tied(-1),tied(1),0.028,strap,.trim,0.021)
            }
        }

        let x=PipTow.track*0.5,r=PipTow.wheelRadius
        let rings=lod==0 ? 15:10
        for side:Float in [-1,1] {
            let centre=V3(side*x,r,0)
            t=dock.moved(centre,0,0,-side*pi/2)
            cylinder(V3(0,-0.085,0),r*0.975,0.183,rgb(0x272628),rings,.rubber,cap:true)
            cylinder(V3(0,-0.072,0),r,0.122,rgb(0x202124),rings,.rubber,cap:true)
            cylinder(V3(0,-0.007,0),0.227,0.037,slate,rings,.metal)
            cylinder(V3(0,0.030,0),0.166,0.024,zinc,rings,.metal)
            cylinder(V3(0,0.051,0),0.066,0.049,dark,10,.metal)
            if lod<2 {
                let rotation=p.trailerTravel/r*side
                for n in 0..<5 {
                    let a=Float(n)*tau/5+rotation
                    let q=V3(sin(a)*0.111,0.059,cos(a)*0.111)
                    cylinder(q,0.014,0.013,dark,5,.metal)
                }
                t=dock
                let nx=side*0.840,ex=side*1.105
                let n=lod==0 ? 10:6
                for i in 0..<n {
                    let a=Float(i)*pi/Float(n),b=Float(i+1)*pi/Float(n)
                    func at(_ x:Float,_ v:Float)->V3 {V3(x,r+0.393*sin(v),0.386*cos(v))}
                    panel(at(nx,a),at(ex,a),at(ex,b),at(nx,b),zinc,.metal)
                    panel(at(ex,a),at(ex,a)-up*0.054,at(ex,b)-up*0.054,at(ex,b),steel,.metal)
                }
                box(V3(side*0.959,0.285,-0.395),V3(0.225,0.235,0.047),dark,.rubber)
            }
        }
        t=dock
        box(V3(0,0.528,-2.026),V3(2.085,0.166,0.093),dark,.metal)
        for side:Float in [-1,1] {
            let x=side*0.865
            box(V3(x,0.563,-2.085),V3(0.225,0.101,0.035),
                rgb(p.brakes ? 0xef4e24:0xa52b20),p.brakes || light>0.015 ? .glow:.paint)
            box(V3(x-side*0.175,0.560,-2.084),V3(0.089,0.082,0.032),rgb(0xb4792e),.paint)
            let end=V3(x*0.81,0.423,1.735)
            beam(end,dock.localPoint(frame.ball),0.104,steel,.metal,0.084)
        }
        if lod<2 {
            label(PipTow.van.plate(PipTowArt.number),V3(0,0.532,-2.084),V2(0.480,0.104),0x171b1d,0xd9b64f,back:true)
            for side:Float in [-1,1] {
                let x=side*0.434
                tri(t.at(V3(x-0.066,0.589,-2.088)),t.at(V3(x+0.066,0.589,-2.088)),
                    t.at(V3(x,0.464,-2.088)),rgb(0xc13d26),.paint,normal:-t.z)
            }
        }

        // Ball, coupling and compressed overrun gaiter deliberately use
        // the van's real sprung hitch rather than an approximation.
        let end=dock.at(V3(0,0.417,2.51))
        t = .identity
        beam(frame.van.at(V3(0,0.412,-2.53)),frame.ball,0.099,dark,.metal,0.084)
        beam(end,frame.ball,0.131,steel,.metal,0.116)
        cylinder(frame.ball-up*0.032,0.073,0.107,zinc,lod<2 ? 10:6,.metal,top:0.066)
        if lod<2 {
            let mid=lerp(end,frame.ball,0.52)-up*0.123-dock.x*0.074
            beam(end,mid,0.021,dark,.rubber)
            beam(mid,frame.ball+dock.x*0.14,0.021,dark,.rubber)
        }
    }

    private func towBunk(_ frame:PipTowArt.Frame,_ lod:Int) {
        let old=t;defer {t=old}
        t=frame.load
        let p=PipTowArt.bunk,k=PipTowArt.kettle
        let board=rgb(0x947c55),blanket=rgb(0x496a68),stone=rgb(0xd4c6a5),iron=rgb(0x282d30)
        box(p-up*0.124,V3(0.50,0.121,1.34),board)
        box(p-up*0.050,V3(0.497,0.057,1.29),stone)
        box(p+up*0.009+V3(0,0,-0.080),V3(0.533,0.041,1.096),blanket)
        box(p+V3(0,0.045,-0.208),V3(0.557,0.037,0.619),blanket*0.77)
        box(p+V3(0,0.040,-0.636),V3(0.338,0.057,0.174),rgb(0xe6dac0))
        if lod==0 {
            for j in 0..<7 {
                let z=Float(j)*0.083-0.457
                box(p+V3(0,0.065,z),V3(0.552,0.005,0.016),blanket*(j%2==0 ? 1.37:0.49))
            }
            beam(p+V3(-0.256,-0.031,-0.621),p+V3(-0.256,-0.031,0.63),0.037,board)
        }
        box(k+V3(0,-0.112,0.012),V3(0.525,0.166,0.635),rgb(0x605b48))
        box(k+V3(0,-0.021,0.012),V3(0.554,0.041,0.651),board)
        cylinder(k+V3(0,0.023,0),0.098,0.046,iron,9,.metal)
        cylinder(k+V3(0,0.043,0),0.092,0.077,rgb(0xd6c8a3),12,.paint,top:0.082)
        cylinder(k+V3(0,0.104,0),0.081,0.046,rgb(0xefdfb7),12,.paint,top:0.053)
        cylinder(k+V3(0,0.144,0),0.051,0.013,iron,9,.metal)
        cylinder(k+V3(0,0.159,0),0.021,0.022,iron,8,.matte)
        beam(k+V3(-0.056,0.067,-0.053),k+V3(-0.131,0.118,-0.153),0.035,rgb(0xd6c8a3),.paint)
        beam(k+V3(-0.131,0.118,-0.153),k+V3(-0.145,0.154,-0.173),0.030,iron,.metal)
        for side:Float in [-1,1] {
            beam(k+V3(side*0.070,0.102,0.023),k+V3(side*0.047,0.222,0.031),0.014,iron,.metal)
        }
        beam(k+V3(-0.048,0.224,0.028),k+V3(0.048,0.224,0.028),0.027,iron)
        if lod==0 {
            cylinder(k+V3(-0.145,0.066,0.180),0.042,0.111,rgb(0x984c36),8,.paint,top:0.049)
            box(k+V3(-0.178,-0.006,-0.203),V3(0.048,0.028,0.14),board)
        }
    }

    private func towLowHull(_ frame:PipTowArt.Frame,_ lod:Int) {
        let old=t;defer {t=old}
        t=frame.boat
        let stripe=rgb(0x486979),raw=rgb(0xc69f72)
        let sections:[(Float,Float)]=[(0,1.80),(-1.1,1.77),(-2.5,1.65),(-4.05,1.35),(-5.46,0.97)]
        for sign:Float in [-1,1] {
            func row(_ i:Int,_ s:Float,_ y:Float)->V3 {V3(sections[i].1*s*sign,y,sections[i].0)}
            for i in 1..<sections.count {
                let a=row(i-1,1,1.06),b=row(i,1,1.12)
                panel(a,b,row(i,0.89,0.24),row(i-1,0.89,0.13),stripe,.paint)
                panel(row(i-1,0.89,0.13),row(i,0.89,0.24),row(i,0.29,-0.82),row(i-1,0.29,-0.98),stripe*0.65,.matte)
            }
            panel(row(0,1,1.06),row(0,0.89,0.13),row(0,0.84,0.13),row(0,0.96,1.06),raw)
        }
        panel(V3(-0.97,0.28,-5.46),V3(0.97,0.28,-5.46),V3(0.97,1.12,-5.46),V3(-0.97,1.12,-5.46),stripe,.paint)
        box(V3(0,1.64,-2.44),V3(1.42,1.21,1.83),rgb(0xd5c9a8))
        box(V3(0,2.32,-2.44),V3(1.68,0.12,2.0),rgb(0x485b5e))
    }
}
