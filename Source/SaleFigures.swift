import Foundation
import simd

extension Basis {
    @inline(__always) func attached(_ frame:Basis)->Basis {
        Basis(p:at(frame.p),x:rotate(frame.x),y:rotate(frame.y),z:rotate(frame.z))
    }
}

extension Mesh {
    // The cold store and ring share one shot list. The fixed-camera takes
    // use the same joint transforms, stencils and liveries as a live visit.
    func penrynSale(_ g:Game,_ eye:V3) {
        guard abs(eye.z-993.5)<128 && abs(eye.x-431)<128,let book=ArtLibrary.shared else {return}
        let old=t
        defer {t=old}
        let live=g.visible.sale
        let rehearsal=g.quayProof ?? live?.presentation
        if let hold=live?.ling {lingScene(hold)}
        let walk=xz(eye)
        let clock=rehearsal?.time ?? Float(g.visible.clock)
        let stock=rehearsal?.fork ?? SaleRoom.openingStock
        if distance_squared(walk,SaleRoom.podium)<sq(46) {
            let ticket=rehearsal?.lot ?? RingPoses.Lot(ticket:47)
            let price=rehearsal?.remaining ?? 300
            auctionFace(ticket,price,clock,live?.card ?? true)
            if rehearsal?.audience==true || live?.stage == .yard || live?.stage == .holding {
                callingAtTheRail(book,clock,eye)
            }
            if distance_squared(walk,SaleRoom.seat(6))<sq(31) {
                let active=rehearsal?.audience==true
                let buyer=rehearsal?.ring==true
                for k in 1...12 {
                    let there=active && (k != 9 || buyer)
                    bidder(k,there,book,ticket,clock,walk)
                }
            }
        }
        let close=distance_squared(walk,FishQuay.bays[1])
        if rehearsal?.van != false && g.visible.lotBook==nil && close<sq(111) {
            let pose=Skipper.Pose(livery:rehearsal?.rival==true ? .halfBoard:.dace,
                                   left:rehearsal?.leaves ?? 0,right:rehearsal?.leaves ?? 0,
                                   pull:rehearsal?.pull ?? 0,
                                   paper:Skipper.Paper(removed:rehearsal?.papers ?? 0,tear:rehearsal?.turn ?? 0))
            let lod=rehearsal?.quality ?? (close<sq(23) ? 0:close<sq(54) ? 1:2)
            let body=Skipper.parked
            motor(.van,pose.livery.color,body,detail:lod,time:clock,number:47,skipper:pose)
            if rehearsal?.loaded==true || stock.delivered != nil {
                let root=Skipper.tubFrame(body,pull:pose.pull)
                markedTub(book,root,lod,clock,47,strap:true,bung:true,open:rehearsal?.lid ?? 0,sealing:rehearsal?.inside)
                if let shot=rehearsal?.inside {drainScene(book,root,shot)}
            }
            if let flock=rehearsal?.birds {lotGulls(flock,shell:body,eye:eye)}
        }
        if distance_squared(walk,stock.p)<sq(56) && rehearsal?.inside==nil {
            let root=Basis(v3(stock.p,SaleRoom.level+stock.truckY),stock.yaw,stock.pitch)
            let lod=rehearsal?.quality ?? (distance_squared(walk,stock.p)<sq(18) ? 0:1)
            liftEngine(stock,root,min(lod,1),clock,book)
            if rehearsal?.driver==true || live?.stage == .strapping && (live?.age ?? 10)<3.58 {
                gentlyDriver(stock,root:root,lod:min(lod,1),clock:clock,lookingBack:stock.speed < -0.15,
                              lifting:live?.lifting ?? 0,step:live.map{$0.stage == .strapping ? 1-ease(2.71,3.58,$0.age):ease(0,0.65,$0.age)} ?? 1)
            }
        }
        if distance_squared(walk,V2(444,993.5))<sq(54) {
            for tub in stock.tubs where tub.support != .parcel {
                let d=distance_squared(tub.p,walk)
                let lod=rehearsal?.quality ?? (d<sq(5.85) || (tub.id==stock.carried && d<sq(21)) ? 0:d<sq(19) ? 1:2)
                let root=Basis(v3(tub.p,SaleRoom.level+tub.elevation),tub.yaw,tub.pitch)
                markedTub(book,root,lod,clock,nil,strap:false,bung:false,damage:tub.scuff)
            }
        }
        if distance_squared(walk,SaleRoom.cake)<sq(37),live?.stage != .darkness,rehearsal?.inside==nil {
            let course=rehearsal?.course ?? PartyCourse.live(g.visible)
            penrynTable(book,course,distance(walk,SaleRoom.cake),clock)
        }
        if rehearsal?.actors==true || live?.stage == .holding || rehearsal?.audience==true {
            let spot=SaleRoom.table+V2(-0.735,0.126)
            let distance=distance_squared(walk,spot)
            if distance<sq(26),let man=book["nance",distance<sq(10) ? 0:1] {
                let hand=Basis(v3(spot,SaleRoom.level),pi*0.5+0.12)
                let tap=0.3+0.12*sin(clock*2.7)
                let seek=0.19+0.07*sin(clock*1.37)
                pose(man,hand,0,0,0,ArtPaint(),clock,seek,nil,nil,false,nil,.nance,42,
                     false,nil,1,tap,palms:(nil,hand.at(V3(0.164,1.014,0.442))))
            }
        }
        if rehearsal?.actors != false && distance_squared(walk,SaleRoom.cake)<sq(45) {
            for (i,person) in ["dace","hedley"].enumerated() {
                if i==1 && rehearsal?.faces != true {continue}
                let whereAt=i==0 ? V2(422.75,978.96):V2(424.51,978.96)
                let level=distance_squared(whereAt,walk)<sq(16) ? 0:1
                guard let model=book[person,level] else {continue}
                let actor=Basis(v3(whereAt,SaleRoom.level),i==0 ? pi-0.312:pi+0.294)
                let h:Float=i==0 ? 0.952:1.0
                pose(model,actor.scaled(V3(repeating:h)),0,0,0,ArtPaint(),clock,
                     0.09*sin(clock*2.3+Float(i)),nil,nil,false,nil,i==0 ? .dace:.hedley,i+24)
            }
        }
    }

    func liftEngine(_ lift:Gently,_ root:Basis,_ lod:Int,_ clock:Float,_ library:ArtLibrary) {
        guard let model=library["fisherlift",lod] else {return}
        let gold=ArtPaint(paint:rgb(0xf2ab20))
        for part in model.parts {
            let base=root.moved(part.pivot)
            let driver=lift.wheels
            let socket:Basis
            switch part.name {
            case "wheelR":socket=base.moved(.zero,0,driver.right)
            case "wheelL":socket=base.moved(.zero,0,driver.left)
            case "wheelT":socket=base.moved(.zero,driver.steer,driver.tail)
            case "forks":socket=base.moved(up*lift.lift)
            case "steer":
                socket=GentlySeat.wheelFrame(root,handwheel:driver.handwheel)
            default:socket=base
            }
            drawPart(part,socket,gold)
        }
        if lod==0 {
            t=root
            label("GENTLY",V3(0,0.779,-1.076),V2(0.691,0.152),0x2c342a,0,back:true)
            if abs(lift.speed)>0.19 || lift.lift>0.05 {
                let a=clock*8.7
                t=root.moved(V3(0.285,2.074,-0.545),a)
                box(V3(0,0,0.041),V3(0.062,0.072,0.035),rgb(0xff7817),.beacon)
            }
        }
        t = .identity
    }

    func markedTub(_ lib:ArtLibrary,_ base:Basis,_ lod:Int,_ clock:Float,_ number:Int?,
                   strap:Bool,bung:Bool,open:Float=0,damage:Float=0,sealing:Float?=nil) {
        guard let tub=lib["lotbin",lod] else {return}
        let ink=ArtPaint()
        for part in tub.parts {
            var socket=base.moved(part.pivot)
            switch part.name {
            case "strap":if !strap || open>0.011 {continue}
            case "lid":socket=socket.moved(.zero,0,open*1.88)
            case "bung" where sealing != nil:
                socket=DrainShot.plug(base,sealing ?? 0)
            case "bung" where !bung:
                socket=base.moved(V3(-0.335,0.145,0.5165),0,0,pi/2+sin(clock*2.4)*0.067)
            default:break
            }
            drawPart(part,socket,ink)
        }
        guard lod<2 else {return}
        t=base
        let z:Float=lod==0 ? 0.494:0.512
        label("SEA THRIFT",V3(0,0.71,z),V2(0.613,0.067),0xe6eee4,0)
        if let number {label(String(number),V3(-0.003,0.50,z+0.009),V2(0.24,0.12),0x222337,0)}
        if damage>0.08 {
            beam(V3(0.475,0.606,0.495),V3(0.415,0.41,0.495),0.011,rgb(0x93a4a1),.rubber)
            if damage>0.43 {
                beam(V3(0.415,0.41,0.495),V3(0.535,0.282,0.495),0.022,rgb(0x172d33),.rubber)
            }
        }
        t = .identity
    }

    func auctionFace(_ lot:RingPoses.Lot,_ price:Float,_ time:Float,_ card:Bool=true) {
        let face=SaleRoom.dial
        let bell=lot.bell(time).map{time-$0} ?? 12
        let live=lot.called != nil && bell>=10 && lot.stage(time) != .passed
        let swing=bell<0.82 ? 0.79*sin(bell*47)*exp(-bell*4):0
        let needle=face.moved(V3(0,0,0.113),0,0,-SaleRoom.angle(at:price))
        t=needle
        let blue=rgb(0x222932),gold=rgb(0xad6c28),red=rgb(0xb73525)
        box(V3(0,0.311,0),V3(0.052,1.22,0.031),blue,.metal)
        box(V3(0,0.307,0.021),V3(0.026,1.21,0.019),gold,.metal)
        box(V3(0,0.873,0.041),V3(0.041,0.226,0.018),red,.paint)
        t=needle.moved(V3(0,0,0.029),0,-pi/2)
        cylinder(.zero,0.097,0.074,gold,15,.metal)
        cylinder(up*0.047,0.028,0.021,blue,8,.metal)
        t=face.moved(V3(1.431,0.534,0.021),0,0,swing)
        beam(.zero,V3(0,-0.157,0),0.023,blue,.metal)
        cylinder(V3(0,-0.178,0),0.058,0.072,gold,10,.metal)
        t=face.moved(V3(-1.405,0.68,-0.04),0,-pi/2)
        cylinder(.zero,0.199,0.14,blue,16,.metal)
        cylinder(up*0.106,0.146,0.09,live ? rgb(0x703e2b):red,14,bell<1 ? .glow:.paint)
        t=face.moved(V3(-1.383,-0.245,0.078))
        box(.zero,V3(0.51,0.684,0.118),rgb(0xefe0b5),.paint)
        label("LOT",V3(0,0.183,0.064),V2(0.316,0.113),0x233943,0)
        label(String(lot.ticket),V3(0,-0.07,0.064),V2(0.399,0.245),0x1f3838,0)
        if lot.ticket==48 && card {
            t=face.moved(V3(0,-1.34,0.236),0,0,0.048)
            box(.zero,V3(2.65,0.533,0.054),rgb(0xb89665),.matte)
            label("THOUSANDS",V3(0,0,0.03),V2(2.28,0.303),0x2a3535,0)
        }
        t = .identity
    }

    func callingAtTheRail(_ library:ArtLibrary,_ clock:Float,_ eye:V3) {
        let p=Basis(v3(SaleRoom.hood,SaleRoom.level+0.96),pi/2)
        guard let man=library["jory",distance_squared(p.p,eye)<sq(17) ? 0:1] else {return}
        let phase=clock.truncatingRemainder(dividingBy:8.2)
        let atEar=phase>4.31 && phase<6.23
        let lean=0.23+0.17*sin(clock*1.54)
        let body=p.moved(V3(0.0,0,0.379))
        let phone=body.at(V3(0.139,1.55,0.094))
        pose(man,body,0,0,0,ArtPaint(),clock,0.28*sin(clock*0.83),nil,nil,false,nil,.jory,38,
             false,nil,1,lean,palms:(nil,atEar ? phone:nil))
    }
    func bidder(_ k:Int,_ active:Bool,_ lib:ArtLibrary,_ lot:RingPoses.Lot,_ clock:Float,_ eye:V2) {
        let p=SaleRoom.seat(k)
        let person=active ? RingPoses.pose(k,lot,clock):nil
        let base=Basis(v3(p,SaleRoom.level),-pi/2)
        t=base
        let hand=RingPoses.button-up*((person?.button ?? 0)+0.012)
        cylinder(hand,0.055,0.024,k==9 ? rgb(0xe55b31):rgb(0xe5c07c),10,.paint)
        t = .identity
        guard let keyframe=person else {return}
        let near=distance_squared(p,eye)<sq(9.6)
        let lead=k==9
        let dancer=lead && lot.lead == .dace
        let player=lead && !dancer
        let outfits=[0x344f67,0xbc6c30,0x223735,0x77807f,0xba4140,0x4b6b3e,0x162b43,0x4e5866,0x29343b,0xb45528,0x87453e,0x405067]
        let challenger=k==RingPoses.treve
        var paint=player ? joRig.fabric:ArtPaint(skin:rgb([0xbd785c,0xd29c75,0x8b5139,0xae7150][k%4]),hair:rgb(k%3==0 ? 0xc2b599:0x352720),
                                              coat:rgb(outfits[k-1]),trousers:rgb(0x303d44),accent:rgb(0xe2aa4c))
        if challenger {
            let off=lot.bare(clock)
            paint.accent=rgb(off ? 0xc88a67:0x2a9d96)
            paint.door=rgb(off ? 0xd9d3c1:0x23857f)
        }
        let id=player ? joRig.coat.asset:dancer ? "dace":challenger ? "treve":"walker"+String((k-1)%4)
        let face:Portrait=player ? .courier:dancer ? .dace:challenger ? .treve:Portrait.local(k-1)
        guard let model=lib[id,near || player ? 0:1] else {return}
        for part in model.parts {
            guard let frame=keyframe[part.name] else {continue}
            let root=base.attached(frame)
            if part.name=="head" {drawHead(part,root,paint,face,k,clock)}
            else {drawPart(part,root,paint)}
        }
    }
}
