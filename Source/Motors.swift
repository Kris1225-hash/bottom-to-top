import Foundation
import simd

extension Mesh {
    func motor(_ model:Vehicle,_ color:Int,_ root:Basis,detail:Int=0,steer:Float=0,spin:Float=0,stop:Bool=false,lights:Bool=false,time:Float=0,hp:Float=100,number:Int=7,suspension:V2 = .zero,cab:CarTrim?=nil,rim:Int=0,wear:PanelWear?=nil,skipper:Skipper.Pose?=nil) {
        let rig=Chassis(root,suspension,steer,spin*0.35)
        guard let stock=ArtLibrary.shared?[model.asset,detail] else {return}
        let skin=model == .van && skipper != nil ? Skipper.fleet[detail]:nil
        let asset=skin?.model ?? stock
        var trim=cab
        if let front=skipper?.cab==nil ? skin?.front:skin?.cabFront {
            trim?.skin=front
            trim?.skipperCab=skipper?.cab
            if trim?.skipperDriver==true {trim?.driverShell=skin?.mirrorless}
        }
        let finish=skin == nil ? color:skipper?.livery.color ?? color
        let tint=ArtPaint(paint:rgb(finish)*(hp<30 ? 0.78:1),car:true,lights:lights,stop:stop,response:model == .patrol,clock:time)
        if model == .taxi,number==Platers.cabID,let sign=ArtLibrary.shared?["ticketlight",detail] {
            let lamp=rig.shell.moved(V3(0,1.545,0.100))
            drawModel(sign,lamp,ArtPaint())
            if detail<2 {
                let side=V2(0.713,0.18),ink=0x7a1724
                t=lamp
                label("TICKETS",V3(0,0.284,0.268),side,ink)
                label("TICKETS",V3(0,0.284,-0.268),side,ink,back:true)
                for dir:Float in [-1,1] {
                    t=lamp.moved(V3(0.563*dir,0.252,0),pi/2*dir)
                    label("G51",.zero,V2(0.284,0.123),ink)
                }
                t = .identity
            }
        }
        if let wear,wear.worst>0,detail<=1 {
            let shell=BodyRepair.asset(model,asset,wear,detail,marked:number==Vane.clone,
                                       pennyLoad:trim?.pennyLoad==true,customVan:skin != nil,parcelCab:trim?.skipperCab != nil)
            if let cut=shell.cut {
                trim?.skin=cut
                if trim?.skipperDriver==true {trim?.driverShell=Skipper.Cab.splitMirrors(cut.body).body}
            }
            bodywork(model,shell.model,rig,tint,detail,number,trim,rim:rim,customVan:skin != nil)
        } else {
            bodywork(model,asset,rig,tint,detail,number,trim,rim:rim,customVan:skin != nil)
        }
        if let skipper,skin != nil {
            Skipper.draw(self,trim?.glass,rig.shell,skipper,tint,detail:detail,time:time,number:number)
        }
    }
    static func fabrics(_ skin:Int,_ hero:Bool=false)->ArtPaint {
        let tan=rgb([0xa86844,0x844a32,0xe2a276,0xb87d55,0x683727,0xe1b38e][skin%6])
        let hair=rgb([0x211e26,0x3f2b27,0x7a4830,0xc28a4e,0x201e24][skin%5])
        let jacket=hero ? rgb(0xf9a32b):rgb([0x91403e,0x266971,0x456394,0x28384a,0xe6993e,0x735078,0xe4d1a7,0x517b3c,0x424155][skin%9])
        let denim=hero ? rgb(0x203146):rgb([0x303e4b,0x2b3640,0x485979,0x795741][skin%4])
        let accent=hero ? rgb(0x288c85):rgb([0xf8bb44,0x95483e,0x398d8a,0x83bdb8,0xf1d5a8][(skin/4)%5])
        return ArtPaint(skin:tan,hair:hair,coat:jacket,trousers:denim,accent:accent)
    }
    func human(_ p:V3,_ yaw:Float,_ phase:Float,_ pace:Float,_ skin:Int,_ scale:Float=1,hero:Bool=false,jump:Float=0,detail:Bool=true,time:Float=0,deck:Basis?=nil,glance:Float=0,carry:FlowerBox?=nil,helm:Float?=nil,perched:Bool=false,throwing:DartLeg?=nil,isla:Bool=false,seated:Bool=false,busSeat:Int?=nil,sit:Float=1,tap:Float=0,staff:Bool=false,prop:OpeHand?=nil) {
        let asset=hero ? joRig.coat.asset:"walker"+String(skin%4)
        guard let actor=ArtLibrary.shared?[asset,hero || detail ? 0:1] else {return}
        let palette=hero ? joRig.fabric:Self.fabrics(skin,false)
        let origin=(deck ?? Basis(p,yaw)).scaled(V3(repeating:scale))
        let face:Portrait=hero ? .courier:isla ? .isla:Portrait.local(skin)
        pose(actor,origin,phase,pace,jump,palette,time,glance,carry,helm,perched,throwing,face,skin,seated,busSeat,sit,tap,staff,nil,prop)
    }
}
