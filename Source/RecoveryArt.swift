import Foundation
import simd

// Coordinates in the lorry's deck frame. Solve both axles as the Midge
// rolls over the two changes of gradient instead of pitching it at a time
// threshold. The final handoff uses the parked car's real contact frame.
struct CarrierMotion {
    static let hinge:Float = -3.55
    static let height:Float = 1.12
    static let reach:Float = 4.4
    static let front:Float = 1.22, rear:Float = -1.20
    let pitch:Float
    let rollOut:Float
    let car:Basis
    let attach:V3

    init(_ root:Basis,_ tail:Tail,_ c:Catalog) {
        let drop=c.haul.release
        let land=Chassis.frame(c,drop,yawOf(c.haul.f),.hatch,true)
        let toe=root.at(V3(0,0,Self.hinge-4.26))
        let adjustment=clamp(c.contactY(xz(toe))+0.008-toe.y,-0.32,0.32)
        let slope=asin((Self.height-adjustment)/Self.reach)
        pitch=slope
        let z=mix(-1.39,-10.32,tail.travel)
        rollOut = -1.39-z
        func surface(_ at:Float)->Float {
            clamp(Self.height+(at-Self.hinge)*tan(slope),adjustment,Self.height)
        }
        let front=surface(z+Self.front),rear=surface(z+Self.rear)
        let tilt=atan2(front-rear,Self.front-Self.rear)
        let y=mix(rear,front,-Self.rear/(Self.front-Self.rear))
        let rig=root.moved(V3(0,y,z),0,tilt)
        let h=ease(8.92,10.32,-z)
        let centre=lerp(rig.p,land.p+(land.z * (10.32+z)),h)
        let f=unit(lerp(rig.z,land.z,h))
        let r=unit(cross(lerp(rig.y,land.y,h),f))
        car=Basis(p:centre,x:r,y:cross(f,r),z:f)
        attach=car.at(V3(-0.21,0.41,1.98))
    }
}
extension Mesh {
    func recoveryVehicle(_ g:Game,_ eye:V2,_ dark:Bool,_ glass:Mesh?) {
        let s=g.visible
        guard let tail=s.tow,tail.step != .findRoad else {return}
        let path=g.catalog.haul
        let rig=path.pose(g.world,tail.metres)
        let d=distance(eye,rig.p)
        guard d<258 else {return}
        let lod=d<39 ? 0:d<126 ? 1:2
        guard let model=ArtLibrary.shared?["recovery",lod] else {return}
        let saved=t
        defer {t=saved}
        let root=Chassis.frame(g.catalog,rig.p,rig.yaw,.truck,d<54)
        let front=path.pose(g.world,tail.metres+2.20)
        let back=path.pose(g.world,tail.metres-2.20)
        let steer=clamp(angle(front.yaw-back.yaw)*2.34,-1,1)
        let wheels=Chassis(root,.zero,steer,tail.metres)
        let tint=ArtPaint(paint:rgb(0xe4d7b6),car:true,lights:dark,stop:tail.speed<1,clock:s.clock)
        let motion=CarrierMotion(root,tail,g.catalog)
        for part in model.parts {
            switch part.name {
            case "frontL","frontR","rearL","rearR":
                drawPart(part,wheels.wheel(part.pivot,front:part.name.hasPrefix("front")),tint)
            case "ramp":
                // The rigid 4.4 m pair slides out of the drawer before
                // the heel rises and the tips pitch down to the tarmac.
                let open=ease(0.0,0.76,tail.ramp)
                let seat=ease(0.68,0.84,tail.ramp)
                let at=part.pivot+V3(0,-0.065*(1-seat),CarrierMotion.reach*(1-open))
                drawPart(part,root.moved(at,0,motion.pitch*ease(0.79,1,tail.ramp)),tint)
            case "body" where lod==0 && glass != nil:
                let shell=part.pieces.filter{$0.material != .window}
                let panes=part.pieces.filter{$0.material == .window}
                drawPart(ArtPart(name:"body",pivot:part.pivot,pieces:shell),root.moved(part.pivot),tint)
                if let glass {
                    glass.drawPart(ArtPart(name:"glass",pivot:part.pivot,pieces:panes),root.moved(part.pivot),tint)
                    recoveryInterior(root,s,glass,tail.step == .follow)
                }
            default:drawPart(part,root.moved(part.pivot),tint)
            }
        }
        t=root
        if lod<2 {
            for side:Float in [-1,1] {
                let phase=(s.clock*1.72+(side<0 ? 0.5:0)).truncatingRemainder(dividingBy:1)
                if phase<0.16 || (phase>0.25 && phase<0.38) {
                    cylinder(V3(side*0.92,2.988,0.785),0.062,0.114,rgb(0xffaf35),8,.glow)
                    box(V3(side*0.77,2.765,2.889),V3(0.287,0.153,0.019),rgb(0xffb02e),.glow)
                }
                if dark && tail.step != .follow {
                    box(V3(side*0.39,2.65,0.716),V3(0.152,0.074,0.014),rgb(0xffecd4),.glow)
                }
            }
        }
        if lod==0 {
            label("VN 57 TOW",V3(0,0.60,3.604),V2(0.485,0.105),0x141919,0)
            label("VN 57 TOW",V3(0,0.525,-3.579),V2(0.485,0.105),0x141919,0,back:true)
            label("VANE",V3(0,2.765,2.901),V2(0.98,0.128),0xfff3d5,0)
            label("VANE RECOVERY",V3(0,2.81,0.705),V2(1.28,0.129),0x722f29,0,back:true)
            for side:Float in [-1,1] {
                t=root.moved(V3(side*1.152,0.70,-0.48),side*pi*0.5)
                label("RECOVERY",.zero,V2(1.41,0.211),0xffedcf,0)
            }
            t=root.moved(V3(-1.109,1.42,1.13),-pi*0.5)
            label("COPY 02",V3(0,0.079,0),V2(0.144,0.036),0x732b23,0)
            label("BT 06 TOP",V3(0,0.024,0),V2(0.165,0.027),0x172433,0)
            t=root
        }
        guard !tail.unloaded else {return}
        if lod==0 {
            let drum=root.at(V3(0,1.30,0.735))
            let fairlead=root.at(V3(-0.12,1.156,-3.53))
            let weight=ease(6.04,6.98,tail.payout)
            let pick=lerp(motion.attach,drum,weight)
            if tail.payout<6.98 {
                if pick.y<fairlead.y && tail.payout<6.27 {
                    segment(drum,fairlead,0.024,rgb(0x393736),.metal)
                    segment(fairlead,pick,0.024,rgb(0x393736),.metal)
                } else {segment(drum,pick,0.024,rgb(0x393736),.metal)}
            }
        }
        motor(.hatch,Vehicle.hatch.paint,motion.car,detail:lod,spin: -motion.rollOut/0.35,number:Vane.clone,wear:Vane.dent)
    }
}

extension Camera {
    func carbonView(_ g:Game,_ page:Int)->Viewpoint {
        let bay=g.catalog.haul
        let b=Chassis.frame(g.catalog,bay.yard,yawOf(bay.f),.truck,true)
        // Read the passenger's side of the car. The depot slip is laid over
        // the cab on the left in the wide shot and folds away for the dent.
        if page==1 || page==2 {
            return Viewpoint(eye:b.at(V3(-2.59,2.26,-3.68)),target:b.at(V3(-0.89,1.79,-2.63)),fov:page==1 ? 0.689:0.526)
        }
        if page==3 {
            return Viewpoint(eye:b.at(V3(-4.96,2.62,-7.34)),target:b.at(V3(0,1.56,-1.79)),fov:0.68)
        }
        return Viewpoint(eye:b.at(V3(-7.73,2.91,-6.49)),target:b.at(V3(0,1.15,0.94)),fov:0.73)
    }
}

extension TileBuilder {
    func compound(_ yard:RecoveryLot) {
        let saved=mesh.t
        defer {mesh.t=saved}
        let root=Basis(v3(yard.mid,yard.floor),yard.yaw)
        let bright=rgb(0xe6b655),chalk=rgb(0xe6dfcf),black=rgb(0x252e35)
        let slate=rgb(0x2b3a46)
        func paint(_ x0:Float,_ z0:Float,_ x1:Float,_ z1:Float,_ w:Float,_ colour:V3) {
            let start=V3(x0,0.013,z0),end=V3(x1,0.013,z1)
            let side=unit(cross(up,end-start))*(w*0.5)
            mesh.panel(start-side,end-side,end+side,start+side,colour,.mark)
        }
        mesh.t=root
        if yard.depot {
            for side:Float in [-1,1] {
                paint(1.93*side,4.29,1.93*side,-13.67,0.095,bright)
                paint(1.93*side,4.29,0.08*side,4.29,0.111,bright)
                paint(1.93*side,-13.67,0.95*side,-13.67,0.11,bright)
            }
            paint(-3.24,-13.67,-3.24,4.29,0.089,chalk)
            paint(-6.09,-13.67,-6.09,4.29,0.089,chalk)
            for j in 0...13 {
                let z=Float(j)*1.27-13.58
                paint(-5.96,z,-3.37,z+1.13,0.14,bright)
            }
            // Sawn joints in the slab. Keep them below the paint.
            if detail {
                for j in 1...5 {
                    let z=yard.back+Float(j)*4.21
                    mesh.box(V3(-2.38,0.003,z),V3(18.0,0.005,0.032),black,.rubber)
                }
                for x:Float in [-5.4,0.7,4.3] {
                    mesh.box(V3(x,0.003,-6.12),V3(0.038,0.005,24.45),black,.rubber)
                }
                for z:Float in [-14.63,3.33] {
                    mesh.box(V3(4.41,0.014,z),V3(0.54,0.018,1.03),black,.metal)
                    for i in 0..<11 {mesh.box(V3(4.41,0.028,z-0.445+Float(i)*0.089),V3(0.5,0.013,0.022),rgb(0x727678),.metal)}
                }
            }
        } else {
            for i in 0...2 {
                let x=Float(i)*3.34-4.62
                paint(x,-5.95,x,3.13,0.092,chalk)
                paint(x,3.13,x+0.32,3.13,0.089,chalk)
            }
            paint(-4.6,3.13,2.13,3.13,0.09,chalk)
        }
        for item in yard.stock {
            let p=V3(item.p.x,0,item.p.y)
            let b=root.moved(p,item.yaw)
            mesh.t=b
            switch item.kind {
            case .post:
                mesh.box(V3(0,2.33,0),V3(0.148,4.66,0.148),slate,.metal)
                mesh.box(V3(0,0.57,0),V3(0.336,1.14,0.336),bright,.paint)
                for h:Float in [0.41,0.76] {mesh.box(V3(0,h,0),V3(0.344,0.15,0.344),black,.rubber)}
                mesh.t=b.moved(V3(0,4.5,0.12),0,-0.79)
                mesh.box(.zero,V3(0.67,0.41,0.11),slate,.metal)
                mesh.box(V3(0,0,0.062),V3(0.57,0.307,0.024),rgb(0xffe3bc),.lamp)
                mesh.lamps.append(mesh.t.at(V3(0,0,0.20)))
            case .rail:
                let n=Int(ceil(item.size.x/2.7)),h=item.size.y
                let steel=rgb(0x65777a)
                let step=item.size.x/Float(n)
                for i in 0...n {
                    let x=Float(i)*step-item.size.x*0.5
                    mesh.box(V3(x,h*0.5,0),V3(0.093,h,0.12),steel,.metal)
                    if detail && i<n {
                        // The uprights are crossed at regular intervals,
                        // leaving the view of the road open from the yard.
                        let spans=10
                        for j in 1..<spans {
                            let at=x+Float(j)*(step/Float(spans))
                            mesh.box(V3(at,h*0.51,0),V3(0.04,h*0.86,0.04),slate,.metal)
                        }
                    }
                }
                for y in [0.16,h-0.14] {mesh.box(V3(0,y,0),V3(item.size.x,0.067,0.071),steel,.metal)}
                if p.z>5 {
                    let width:Float=yard.depot ? 4.33:3.71
                    let back=yard.depot ? 0x722f29:0x174547
                    mesh.box(V3(0,h-0.32,0.115),V3(width+0.12,0.824,0.092),chalk,.metal)
                    mesh.box(V3(0,h-0.32,0.168),V3(width,0.718,0.038),rgb(back),.paint)
                    mesh.label(yard.depot ? "VANE    /    RECOVERY":"BLACKBIRD   /   COLLECTIONS",V3(0,h-0.32,0.20),V2(width-0.29,0.33),0xffedc9,0)
                }
            case .dayoffice,.yardstock,.skip,.pallet:
                let tint=ArtPaint(paint:rgb(item.colour),wall:rgb(0xd8ceb0),door:rgb(yard.depot ? 0x278287:0xa5412d),
                                  trim:rgb(0xffcc59),accent:rgb(yard.depot ? 0x204866:0xdc8b27))
                if let model=ArtLibrary.shared?[item.kind.rawValue,detail ? 0:1] {
                    mesh.drawModel(model,b,tint)
                }
                if item.kind == .dayoffice {
                    mesh.label("VANE   RECOVERY",V3(-0.8,3.07,1.001),V2(2.88,0.275),0xffedc9,0)
                    mesh.lamps.append(b.at(V3(1.47,2.42,1.04)))
                    if detail {
                        for (i,name) in ["OFFICE","08–17","CLOSED"].enumerated() {
                            let y=1.697-Float(i)*0.121
                            mesh.label(name,V3(0.7,y,0.925),V2(0.293,0.082),i==2 ? 0x852c28:0x112434,0)
                        }
                    }
                }
            }
        }
    }
}

extension Mesh {
    func recoveryInterior(_ root:Basis,_ s:Run,_ glass:Mesh,_ running:Bool) {
        let saved=t
        defer {t=saved}
        t=root
        let black=rgb(0x19242a),cloth=rgb(0x344656),pipe=rgb(0x455860)
        box(V3(0,1.021,2.43),V3(1.977,0.124,1.86),black,.rubber)
        box(V3(0,1.762,1.565),V3(1.952,1.42,0.071),cloth)
        box(V3(0,1.407,3.121),V3(1.835,0.396,0.364),black)
        box(V3(0.55,1.627,3.017),V3(0.449,0.159,0.338),pipe)
        for x:Float in [-0.48,0.55] {
            box(V3(x,1.421,2.397),V3(0.564,0.153,0.516),cloth)
            box(V3(x,1.724,2.051),V3(0.535,0.638,0.122),cloth)
            box(V3(x,2.115,2.028),V3(0.323,0.239,0.1),black)
        }
        let centre=V3(0.55,1.869,2.654)
        beam(centre,centre+V3(0,-0.29,0.37),0.069,black)
        func rim(_ i:Int)->V3 {
            let a=Float(i)*tau/12
            return centre+V3(cos(a)*0.157,sin(a)*0.146,sin(a)*0.04)
        }
        for i in 0..<12 {
            beam(rim(i),rim(i+1),0.023,black)
            if i%4==1 {beam(rim(i),centre,0.032,pipe)}
        }
        if running,let body=BodySkin.fleet[Vehicle.truck.rawValue] {
            CarTrim(body,glass,s,nil,false,true,503).recoveryDriver(self,root)
        }
    }
}
