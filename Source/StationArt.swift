import Foundation
import simd

extension BranchTrain {
    func frame(_ lead:Bool)->Basis {
        Basis(v3(centre(lead),SteelEnd.rail),lead ? -pi/2:pi/2)
    }
    func joint(_ part:ArtPart,_ lead:Bool)->V3 {
        let p=part.pivot
        // Only the nearside leaves move. Turning the second driving car
        // reverses the train-local sign of X and the order of the doors.
        guard part.name != "body",lead ? p.x<0:p.x>0 else {return p}
        let toFront=part.name.last=="f"
        let out=ease(0,0.25,opening)
        let run=ease(0.18,1,opening)
        return p+V3(sign(p.x)*0.092*out,0,(toFront ? 0.652:-0.652)*run)
    }
}
extension Mesh {
    func branchTrain(_ s:Run,_ eye:V2) {
        let train=BranchTrain(s.railAge)
        if distance_squared(eye,SteelEnd.staffBox)<sq(58) {dispatchPanel(s,train)}
        guard train.here,let library=ArtLibrary.shared else {return}
        for lead in [true,false] {
            let origin=train.frame(lead)
            let d=distance(eye,xz(origin.p))
            guard d<305,origin.p.x>SteelEnd.mouth-35 else {continue}
            let level=d<50 ? 0:d<132 ? 1:2
            guard let body=library["pennine",level] else {continue}
            let first=lead != train.returning
            let paint=ArtPaint(car:true,lights:first,stop:!first,trainHead:first)
            for part in body.parts {
                drawPart(part,origin.moved(train.joint(part,lead)),paint)
            }
            guard level<2 else {continue}
            let destination=train.returning ? "STEEL END":"MOOR GATE"
            t=origin
            label(first ? destination:"PENNINE",V3(0,2.91,8.697),V2(1.34,0.185),0xffbc4c)
            for side:Float in [-1,1] {
                t=origin.moved(V3(side*1.367,2.9,0),side*pi/2)
                label(destination,.zero,V2(1.34,0.186),0xffc052)
                t=origin.moved(V3(side*1.368,1.301,0),side*pi/2)
                label("PENNINE   RAIL",.zero,V2(2.73,0.193),0xfce6c0)
                t=origin.moved(V3(side*1.368,1.163,7.62),side*pi/2)
                label(lead ? "73204":"73254",.zero,V2(0.76,0.091),0xffe7ce)
            }
        }
        t = .identity
    }
}

extension TileBuilder {
    func steelEnd() {
        typealias R=SteelEnd
        let from=mesh.v.count
        let ash=rgb(0x655951),rail=rgb(0x8c8272),rust=rgb(0x704635)
        let centre=V2((R.buffers+R.mouth)/2,R.track)
        if Tile(V2(R.mouth,R.track))==tile {moorGate()}
        if medium && Tile(centre)==tile {
            let span=R.buffers-R.mouth+1.6
            mesh.t=Basis(v3(centre,R.rail))
            mesh.box(V3(0,-0.407,0),V3(span,0.312,4.076),ash,.gravel)
            for z:Float in [-0.748,0.748] {
                mesh.box(V3(0,-0.126,z),V3(span,0.183,0.062),rust,.metal)
                mesh.box(V3(0,-0.029,z),V3(span,0.058,0.074),rail,.metal)
                mesh.box(V3(0,-0.195,z),V3(span,0.033,0.152),rust,.metal)
            }
            if detail {
                for i in -88...88 {
                    let x=Float(i)*0.679
                    mesh.box(V3(x,-0.254,0),V3(0.243,0.098,2.612),i%3==1 ? ash*0.59:ash*0.68,.roof)
                    for z:Float in [-0.748,0.748] {
                        mesh.box(V3(x,-0.198,z),V3(0.16,0.08,0.29),rust*0.72,.metal)
                    }
                }
            }
        }
        if Tile(V2(R.buffers,R.track))==tile && medium {
            mesh.t=Basis(V3(R.buffers,R.rail,R.track))
            let ink=rgb(0x243037),crimson=rgb(0xae3927)
            for z:Float in [-0.748,0.748] {
                mesh.beam(V3(0,0,z),V3(-0.19,1,z),0.14,ink,.metal)
                mesh.beam(V3(0.77,0,z),V3(-0.17,0.92,z),0.13,ink,.metal)
                mesh.axle(V3(-0.29,1.04,z),0.16,0.22,ink,10,.rubber)
            }
            mesh.box(V3(-0.16,1.04,0),V3(0.18,0.34,2.476),crimson,.paint)
            mesh.box(V3(-0.16,1.303,0),V3(0.14,0.217,0.29),ink,.metal)
            mesh.box(V3(-0.241,1.31,0),V3(0.04,0.117,0.16),rgb(0xff291b),.lit)
        }
        if Tile(V2(R.east-20,R.platform))==tile {
            if medium {platformRails();haltFurniture()}
            mesh.t=Basis(V3(R.west,R.deck,R.platform))
            let width=R.east-R.west
            let coping=rgb(0xddd1b6),edge=rgb(0xf5c331)
            mesh.box(V3(width/2,-0.59,-0.22),V3(width,1.182,0.434),rgb(0x704637),.stone)
            mesh.box(V3(width/2,-0.055,-0.202),V3(width,0.148,0.47),coping,.paving)
            mesh.box(V3(width/2,0.013,-0.94),V3(width-0.21,0.015,0.133),edge,.mark)
            if detail {
                for i in 0..<79 {
                    let x=Float(i)*0.61+0.254
                    mesh.box(V3(x,0.012,-0.626),V3(0.594,0.024,0.37),rgb(0xb88562),.stone)
                    if i%2==0 {mesh.box(V3(x,0.023,-0.201),V3(0.014,0.005,0.435),ash,.stone)}
                }
            }
        }
        // Hand-built stonework uses the same threshold-relative height
        // and eaves as the imported walls, in both raster and RT paths.
        for i in from..<mesh.v.count {
            let mat=mesh.v[i].mat
            guard mat==Paint.redBrick.rawValue || mat==Paint.gritstone.rawValue else {continue}
            let p=mesh.v[i].pos
            mesh.v[i].normal.w=Int16(clamp((p.y-R.rail+2)*512,0,32000))
            mesh.v[i].tint.w=p.x<R.mouth+8 ? 94:15
        }
        mesh.t = .identity
    }
}

// The voussoirs and vertical lining share a spring line. Keeping the
// arch open right through the hill lets a carriage enter before fading.
extension TileBuilder {
    private func moorGate() {
        typealias R=SteelEnd
        let root=Basis(V3(R.mouth,R.rail,R.track),pi/2)
        mesh.t=root
        let brick=rgb(0x824536),pale=rgb(0xbaa17b),wet=rgb(0x423d39),soot=rgb(0x29252a)
        let spring:Float=2.59,inner:Float=2.64,outer:Float=3.14
        for sign:Float in [-1,1] {
            mesh.box(V3(sign*(8+inner)/2,3.12,-1.92),V3(8-inner,9.08,4.84),brick,.redBrick)
            mesh.box(V3(sign*(inner+0.25),1.09,0.514),V3(0.51,3.0,0.27),wet,.gritstone)
            mesh.box(V3(sign*6.72,3.83,0.528),V3(1.07,8.5,0.65),brick*0.89,.redBrick)
            mesh.box(V3(sign*6.72,8.06,0.525),V3(1.26,0.31,0.88),pale,.gritstone)
            mesh.box(V3(sign*5.16,2.51,0.547),V3(5.02,0.196,0.21),pale,.gritstone)
            mesh.box(V3(sign*2.782,1.07,-8.4),V3(0.29,3.06,17.77),soot,.stone)
        }
        mesh.box(V3(0,6.96,-1.937),V3(5.297,1.41,4.867),brick,.redBrick)
        mesh.box(V3(0,7.609,-1.93),V3(16.32,0.214,5.08),wet,.gritstone)
        mesh.box(V3(0,7.49,0.344),V3(16.38,0.454,0.61),pale,.gritstone)
        mesh.box(V3(0,7.873,0.232),V3(16.14,0.58,0.453),brick,.redBrick)
        mesh.box(V3(0,8.201,0.23),V3(16.28,0.133,0.611),wet,.gritstone)
        let n=detail ? 23:15
        func stone(_ theta:Float,_ radius:Float,_ z:Float)->V3 {
            V3(sin(theta)*radius,spring+cos(theta)*radius,z)
        }
        for k in 0..<n {
            let a=pi*(Float(k)/Float(n)-0.5),b=pi*(Float(k+1)/Float(n)-0.5)
            let depth:Float=k==n/2 ? 0.823:0.667
            let r:Float=k==n/2 ? outer+0.322:outer
            let tint=k==n/2 ? pale:pale*(0.73+Float((k*13)%5)*0.045)
            let p=stone(a,inner,0.51),q=stone(b,inner,0.51)
            mesh.panel(p,q,V3(q.x,6.33,0.51),V3(p.x,6.33,0.51),brick,.redBrick)
            mesh.panel(p,stone(a,inner,-17),stone(b,inner,-17),q,soot,.stone)
            mesh.panel(stone(a,inner,depth),stone(b,inner,depth),stone(b,r,depth),stone(a,r,depth),tint,.stone)
            mesh.panel(p,q,stone(b,inner,depth),stone(a,inner,depth),wet,.stone)
            mesh.panel(stone(a,r,depth),stone(b,r,depth),stone(b,r,0.506),stone(a,r,0.506),tint*0.7,.stone)
            if k==n/2 {
                for theta in [a,b] {
                    mesh.panel(stone(theta,inner,depth),stone(theta,r,depth),stone(theta,r,0.51),stone(theta,inner,0.51),pale*0.65,.stone)
                }
            }
        }
        mesh.box(V3(0,2.41,-16.54),V3(5.549,6.09,0.08),rgb(0x020304),.matte)
        mesh.box(V3(0,-0.492,-8.85),V3(5.313,0.36,18),soot,.gravel)
        for x:Float in [-0.748,0.748] {mesh.box(V3(x,-0.137,-8.48),V3(0.075,0.274,17.01),wet,.metal)}
        mesh.box(V3(0,6.62,0.55),V3(3.25,0.68,0.254),wet,.gritstone)
        mesh.label("MOOR   GATE",V3(0,6.61,0.685),V2(2.86,0.296),0xecd8b1)
        mesh.t = .identity
    }
}

extension TileBuilder {
    private func platformRails() {
        typealias R=SteelEnd
        mesh.t = .identity
        let steel=rgb(0x23424b),sand=rgb(0xe6d6aa),gold=rgb(0xf9bb47)
        func railing(_ a:V3,_ b:V3,_ base:Bool) {
            if base {
                mesh.segment(a-up*0.91,b-up*0.91,0.297,rgb(0x8a4837),.redBrick,2.19)
                mesh.segment(a+up*0.205,b+up*0.205,0.33,sand,.gritstone,0.076)
            }
            let n=Int(ceil(distance(a,b)/1.924))
            let count=n*(detail ? 9:1)
            for i in 0...count {
                let p=lerp(a,b,Float(i)/Float(count))
                let post=i%(detail ? 9:1)==0
                let high:Float=post ? 1.191:1.074
                mesh.segment(p+up*(base ? 0.221:0),p+up*high,post ? 0.075:0.027,steel,.metal)
                if post {mesh.box(p+up*1.178,V3(0.089,0.059,0.089),sand,.metal)}
            }
            for h:Float in [0.385,1.072] {
                mesh.segment(a+up*h,b+up*h,0.062,base ? steel:gold,.paint)
            }
        }
        railing(V3(R.west,R.deck,R.back+0.12),V3(R.east,R.deck,R.back+0.12),true)
        railing(V3(R.west+0.13,R.deck,R.back),V3(R.west+0.13,R.deck,R.platform-0.024),true)
        railing(V3(R.east-0.11,R.deck,13960.21),V3(R.east-0.11,R.deck,R.platform-0.09),false)
        for z:Float in [13955.17,13960.123] {
            railing(V3(R.east,R.deck,z),V3(R.railEnd,R.rampY(R.railEnd),z),false)
        }
        // A brick return supports the southern flank of the sloping ramp.
        mesh.segment(V3(R.east,R.deck-0.73,13955.13),V3(R.landing,R.lower-0.73,13955.13),0.128,rgb(0x864837),.redBrick,1.44)
        for x in R.lights {
            let p=V3(x,R.deck,13959.4)
            mesh.t=Basis(p)
            mesh.cylinder(V3(0,1.989,0),0.09,4.137,steel,8,.metal,top:0.046)
            mesh.cylinder(V3(0,0.354,0),0.134,0.702,steel,8,.metal)
            mesh.cylinder(V3(0,0.673,0),0.143,0.068,gold,8,.paint)
            mesh.box(V3(0,4.063,0.656),V3(0.107,0.101,1.436),steel,.metal)
            mesh.beam(V3(0,3.532,0),V3(0,4.041,0.796),0.058,steel,.metal)
            mesh.box(V3(0,4.044,1.302),V3(1.32,0.157,0.511),steel,.metal)
            mesh.box(V3(0,3.96,1.302),V3(1.218,0.049,0.415),rgb(0xffe4b2),.lamp)
            mesh.lamps.append(p+V3(0,3.91,1.302))
            if abs(R.staffBox.x-x)<1 {
                // The staff box is behind the standard lantern. An angled
                // second bracket throws light onto its near vertical face.
                let arm=V3(1.94,3.656,2.064)
                mesh.beam(V3(0,3.719,0),arm,0.083,steel,.metal)
                mesh.beam(V3(0,2.931,0),arm*V3(0.55,1,0.55),0.054,steel,.metal)
                mesh.cylinder(arm-up*0.061,0.23,0.156,steel,10,.metal,top:0.112)
                mesh.cylinder(arm-up*0.156,0.204,0.052,rgb(0xffdeb2),10,.lamp)
                mesh.lamps.append(p+arm-up*0.214)
            }
        }
        mesh.t = .identity
    }
}

extension TileBuilder {
    private func haltFurniture() {
        typealias R=SteelEnd
        guard let book=ArtLibrary.shared else {return}
        func place(_ id:String,_ p:V2,_ yaw:Float=0) {
            let root=Basis(v3(p,R.deck),yaw)
            if let model=book[id,lod] {mesh.drawModel(model,root,ArtPaint())}
            mesh.t=root
        }
        for p in R.benches {place("penninebench",p)}
        for p in R.boards {
            place("totem",p)
            for back in [true,false] {
                mesh.label("STEEL END",V3(0,1.92,back ? -0.047:0.047),V2(2.294,0.299),0xffedcc,back:back)
            }
        }
        place("bookinghall",R.hall)
        mesh.label("STEEL  END",V3(0,3.069,2.909),V2(2.375,0.261),0x75252b)
        if detail {
            // Screen printed hills on the handbill. Layers use the same
            // poster plane, with period cream stock left at the border.
            let poster=mesh.t.moved(V3(3.75,1.6,1.485))
            mesh.t=poster
            mesh.box(V3(0,-0.009,0),V3(0.542,0.429,0.004),rgb(0x77aca8),.paint)
            mesh.label("UP ON THE MOOR",V3(0,0.295,0.004),V2(0.539,0.043),0x502437)
            mesh.label("PENNINE  RAIL",V3(0,-0.307,0.004),V2(0.494,0.037),0x502437)
            let sun=poster.at(V3(-0.148,0.086,0.003))
            mesh.tube(sun,sun+poster.z*0.003,poster.x,poster.y,0.077,0.077,rgb(0xfdd260),16,.paint,true)
            for (i,tint) in [0x3b7076,0x994552,0x2a4352].enumerated() {
                let z=0.007+Float(i)*0.003
                func ridge(_ k:Int)->V3 {
                    let v=sin(Float((k+i)*17)*0.17)*0.033+cos(Float(k+i)*1.2)*0.048
                    return V3(Float(k)*0.0675-0.27,v-0.071*Float(i),z)
                }
                for k in 0..<8 {
                    let a=ridge(k),b=ridge(k+1)
                    mesh.panel(V3(a.x,-0.222,z),V3(b.x,-0.222,z),b,a,rgb(tint),.paint)
                }
            }
            for x:Float in [-2.98,0.1,2.72] {
                let p=v3(R.hall,R.deck)+V3(x,2.783,2.365)
                mesh.lamps.append(p)
                mesh.t = .identity
                mesh.box(p+up*0.056,V3(0.661,0.054,0.186),rgb(0xffe1a9),.lamp)
            }
        }
        place("linekey",R.staffBox,pi/2)
        mesh.label("LINE CLEAR",V3(0,1.28,0.149),V2(0.225,0.044),0x28313c)
        mesh.t = .identity
    }
}
// One object, two grips. While walking we solve from the moving shoulder
// to the wrist. At the box the player sees the reverse, starting at the
// measured slot and working back through the hand to the jacket cuff.
struct StaffGrip {
    static let wrist=V3(0.019,-0.014,-0.128)
    let upper,lower,hand:Basis
    init(_ start:V3,_ swing:Float,_ breath:Float,_ run:Float,_ air:Float) {
        var p=V3(0.263,1.054+breath*0.009,0.38)
        p.y+=run*0.106+air*0.067-swing*0.049
        p.z+=0.031*run-swing*0.044
        var palm=Basis(p,-0.142+swing*0.102,0.122+run*0.09,-0.155+swing*0.089)
        let target=palm.at(Self.wrist)
        let seam=CourierSleeve.seam(1)
        let reach=Reach(start,target,V3(0.39,-0.89,-0.4),0.291,length(seam),V3(0,0,1))
        palm.p+=reach.end-target
        upper=reach.upper;lower=CourierSleeve.align(reach.lower,seam)
        hand=palm
    }
}

struct StaffInsert {
    static let mouth=Basis(v3(SteelEnd.staffBox,SteelEnd.deck),-pi/2).moved(V3(0,1.02,-0.19))
    let key,palm,sleeve:Basis
    let open:Float
    let view:Viewpoint
    init(_ t:Float) {
        let face=Self.mouth
        let lift=1-ease(0.058,0.407,t)
        let slide=1-ease(0.082,0.506,t)
        let push=ease(0.568,BusShift.detent,t)
        let retract=ease(0.698,1.076,t)
        let travel=V3(0.092*lift,-0.119*lift,-0.021-0.235*slide)
        let pinch=face.moved(travel,0.14*lift,-0.062*lift,0.19*lift)
        key=pinch.moved(V3(0,0,0.026*push))
        open=ease(0.49,0.729,t)
        palm=pinch.moved(V3(0.318*retract,-0.208*retract,-0.351*retract),-0.224*retract,0.07,0.02*open)
        let cuff=palm.at(StaffGrip.wrist)
        let seam=CourierSleeve.seam(1)
        let forearm=face.rotate(unit(V3(-0.54,0.37,1)))
        let q=simd_quatf(from:unit(seam),to:forearm)
        sleeve=Basis(p:cuff-forearm*length(seam),x:q.act(V3(1,0,0)),y:q.act(up),z:q.act(V3(0,0,1)))
        let approach=ease(0,1.08,t)
        let eye=face.at(V3(-0.267+0.103*approach,0.222,-0.64+0.037*approach))
        view=Viewpoint(eye:eye,target:face.at(V3(0,0.044+0.047*approach,-0.028)),fov:0.808-0.031*approach)
    }
    static func joint(_ part:ArtPart,_ palm:Basis,_ open:Float)->Basis {
        let pitch:Float=part.name=="thumb" ? -0.384:part.name=="fingers" ? 0.384:0
        return palm.moved(part.pivot,0,pitch*open)
    }
}

extension Mesh {
    func carryStaff(_ key:Basis,_ grip:Basis,_ open:Float,_ paint:ArtPaint) {
        guard let lib=ArtLibrary.shared else {return}
        if let staff=lib["brassstaff",0] {drawModel(staff,key,paint)}
        if let hand=lib["staffhand",0] {
            for part in hand.parts {
                drawPart(part,StaffInsert.joint(part,grip,open),paint)
            }
        }
    }
    func dispatchPanel(_ s:Run,_ train:BranchTrain) {
        let face=Basis(v3(SteelEnd.staffBox,SteelEnd.deck),pi/2)
        let inserted=s.job?.shift != nil && s.job?.stage==3
        let green=(inserted && s.shift?.canSignal==true) || (train.running && !train.returning)
        let flicker=s.shift?.firstTap.map{($0*5).truncatingRemainder(dividingBy:1)<0.4} ?? false
        for sign:Float in [-1,1] {
            let p=face.at(V3(sign*0.07,1.16,0.144))
            let on=sign<0 ? !green:green && !flicker
            let tint=rgb(sign<0 ? 0xf33921:0x15e888)
            tube(p,p+face.z*0.005,face.x,up,0.026,0.026,on ? tint:tint*0.16,12,on ? .lit:.paint,true)
        }
        if let t=s.shift?.insert {
            let grip=StaffInsert(t)
            let paint=ArtPaint(skin:rgb(0xa86844),coat:rgb(0xf9a32b),accent:rgb(0x288c85))
            carryStaff(grip.key,grip.palm,grip.open,paint)
            if let actor=ArtLibrary.shared?["courier",0] {
                drawPart(CourierSleeve.jacket(actor[joint:"forearmR"]),grip.sleeve,paint)
            }
        } else if (inserted || train.running),let staff=ArtLibrary.shared?["brassstaff",0] {
            drawModel(staff,StaffInsert(BusShift.handOff).key,ArtPaint())
        }
        t = .identity
    }
}
