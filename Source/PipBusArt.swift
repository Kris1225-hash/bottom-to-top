import Foundation
import simd

enum PipBusArt {
    struct Appearance {
        let service="HELSTON"
        let operatorName="LIZARD COAST"
        let registration="LZ 97 TDE"
        let door,steer:Float
    }

    /// Two inward-aisle chairs face the actual rear pane on the
    /// introductory Helston bus. Ordinary Wren saloons retain the bench.
    static let rearSeats=[Basis(V3(-0.630,0.829,-2.839),pi),Basis(V3(0.675,0.829,-2.839),pi)]
    static let rearPanel=Basis(V3(0,0.379,-3.546))
    static let rearSill:Float=1.45
    static let rearHeader:Float=2.34
    static let rearPaneZ:Float = -3.650

    static func rearView(_ shell:Basis,following:Float=0)->Viewpoint {
        let s=following.isFinite ? sat(following):0
        let eye=shell.at(V3(mix(-0.13,-0.34,s),mix(2.23,2.29,s),mix(-6.15,-8.65,s)))
        let target=shell.at(V3(0,1.947,-3.46))
        return Viewpoint(eye:eye,target:target,fov:mix(0.63,0.45,s))
    }

    static func rearChairs(_ mesh:Mesh,shell:Basis) {
        let saved=mesh.t
        defer {mesh.t=saved}
        for seat in rearSeats {
            mesh.t=shell.applied(to:seat)
            mesh.box(V3(0,0.303,0.103),V3(0.406,0.045,0.389),rgb(0x404947))
            mesh.box(V3(0,0.336,0.101),V3(0.413,0.026,0.385),rgb(0x314d55))
            mesh.box(V3(0,0.592,-0.255),V3(0.426,0.516,0.079),rgb(0x405353))
            mesh.box(V3(0,0.632,-0.206),V3(0.399,0.417,0.031),rgb(0x314d55))
            for x:Float in [-0.147,0.147] {
                mesh.box(V3(x,0.14,-0.160),V3(0.045,0.362,0.232),rgb(0x4f544f),.metal)
                mesh.box(V3(x,-0.035,-0.155),V3(0.080,0.029,0.23),rgb(0x4f544f),.metal)
                for y:Float in [0.56,0.71] {
                    mesh.box(V3(x*0.69,y,-0.189),V3(0.128,0.010,0.003),rgb(0x8c8762))
                }
            }
        }
    }

    struct Frame {
        let rig:Chassis
        let threshold:V3
        let outside:V3
        let fare:V3
        let boarding:PipBus.Boarding?
    }

    /// Add to the ordinary traffic lamp list while the bus is visible.
    static func lamps(_ bus:PipBus,_ frame:Frame,eye:V3,power:Float)->TrafficPool? {
        let shell=frame.rig.shell,d=distance(eye,shell.p)
        guard d<58,power>0.015 || bus.brakeLights,
              let spec=LampRig.fleet[Vehicle.wren.rawValue] else {return nil}
        let (left,right,rear)=spec.emitters(shell,Vehicle.wren.length)
        let red:Float=bus.brakeLights ? 0.38+0.62*power:0.27*power
        return TrafficPool(front:(left+right)*0.5,rear:rear,forward:shell.z,power:power,red:red,distance:d)
    }

    static func frame(_ bus:PipBus,on route:PipBus.Route,catalog:Catalog)->Frame {
        let pose=bus.pose(on:route)
        let road=Chassis.frame(catalog,pose.p,pose.yaw,.wren,true)
        let rig=Chassis(road,V2(pose.pitch,pose.roll),pose.steer,pose.travel)
        let shell=rig.shell
        let boarding=bus.boarding.map{s in
            PipBus.Boarding(loveday:shell.applied(to:s.loveday),
                            lady:s.lady.map{shell.applied(to:$0)},
                            board:shell.applied(to:s.board),driver:shell.applied(to:s.driver),
                            sit:s.sit,carry:s.carry,metres:s.metres,pace:s.pace,behindGlass:s.behindGlass)
        }
        let step=shell.at(PipBus.stepOutside)
        let outside=v3(xz(step),catalog.contactY(xz(step)))
        return Frame(rig:rig,threshold:shell.at(PipBus.threshold),outside:outside,
                     fare:shell.at(WrenCab.reader+V3(0,1.12,0)),boarding:boarding)
    }
}

extension Mesh {
    /// Draw the stock running gear and saloon plus the Helston blind.
    /// The returned frames belong to the scene's passenger and board rigs.
    @discardableResult
    func pipBus(_ bus:PipBus,on route:PipBus.Route,catalog:Catalog,
                run:Run,eye:V3,glass:Mesh)->PipBusArt.Frame? {
        guard bus.exists else {return nil}
        let frame=PipBusArt.frame(bus,on:route,catalog:catalog)
        let distance=distance_squared(eye,frame.rig.road.p)
        let detail=distance<sq(57) ? 0:distance<sq(135) ? 1:2
        guard let model=ArtLibrary.shared?["wren",detail] else {return frame}
        let appearance=PipBusArt.Appearance(door:bus.opening,steer:frame.rig.steer)
        var cab:CarTrim?
        let number=97415
        if detail==0,let skin=BodySkin.fleet[Vehicle.wren.rawValue] {
            var fitted=CarTrim(skin,glass,run,nil,false,true,number,74)
            fitted.pipBus=appearance
            cab=fitted
        }
        let enamel=ArtPaint(paint:rgb(0x843e48),car:true,lights:true,stop:bus.brakeLights,clock:run.clock)
        bodywork(.wren,model,frame.rig,enamel,detail,number,cab,pipBus:appearance)
        return frame
    }
}
