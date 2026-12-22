import Foundation
import simd

extension CabJump.Pose {
    func frame(at p:V2,yaw:Float)->Basis {Basis(v3(p,y),yaw,pitch,roll)}
}

extension CabJump {
    static var carrierFrame:Basis {Basis(v3(centre,hingeY),yaw)}

    /// Short and local. Keep a low chase or photo camera on the visible
    /// side of the deployed truck, including when the car is over the cab.
    static func clipCamera(from:V3,to:V3)->V3 {
        guard near(xz(from),21) || near(xz(to),5) else {return to}
        let length=distance(from,to)
        if length<0.11 {return to}
        let samples=min(65,max(8,Int(ceil(length/0.28))))
        for i in 1...samples {
            let t=Float(i)/Float(samples),p=lerp(from,to,t)
            let local=local(xz(p)),y=p.y
            if y<toeY-0.22 || y>hingeY+cabTop+0.21 {continue}
            let width=abs(local.x)
            let cab=(cabStart-0.18...cabEnd+0.18).contains(local.y) && width<1.37 && y<hingeY+cabTop+0.15
            let deck=(toe-0.16...crest+0.15).contains(local.y) && width<railHalf+0.15 &&
                y<surface(local.y,toeY)+0.18
            if cab || deck {return lerp(from,to,max(0,t-0.34/length))}
        }
        return to
    }
}

extension Mesh {
    func cabJumpTruck(_ eye:V2,_ s:Run,_ dark:Bool,_ panes:Mesh?) {
        let distance=simd.distance(eye,CabJump.centre)
        guard distance<225 else {return}
        let lod=distance<43 ? 0:distance<122 ? 1:2
        guard let recovery=ArtLibrary.shared?["recovery",lod] else {return}
        let saved=t
        defer {t=saved}
        let root=CabJump.carrierFrame
        let tint=ArtPaint(paint:rgb(0xe2d4b8),car:true,lights:dark,clock:s.clock)
        for part in recovery.parts {
            if part.name=="ramp" {continue}
            if part.name=="body",lod==0,let panes {
                let shell=ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.filter{$0.material != .window})
                let windows=ArtPart(name:"glass",pivot:part.pivot,pieces:part.pieces.filter{$0.material == .window})
                drawPart(shell,root.moved(shell.pivot),tint)
                panes.drawPart(windows,root.moved(windows.pivot),tint)
                recoveryInterior(root,s,panes,false)
            } else {
                drawPart(part,root.moved(part.pivot),tint)
            }
        }
        if let ramps=ArtLibrary.shared?["recovery",min(lod,1)] {
            let ramp=ramps[joint:"ramp"]
            drawPart(ramp,root.moved(ramp.pivot,0,CabJump.rampPitch),tint)
        }

        t=root
        if lod<2 {miltonCarrierAlignment()}
        let steel=rgb(0x425765),edge=rgb(0x8fa1a6),brace=rgb(0x283745),amber=rgb(0xf4a333)
        func point(_ x:Float,_ z:Float,_ rise:Float=0)->V3 {
            V3(x,CabJump.surface(z,CabJump.toeY)-CabJump.hingeY+rise,z)
        }
        // Wider removable plates over the lowered skids join the
        // visible rising rails on the transport bed. Their tops are
        // sampled from the same profile followed by the axle solver.
        let slots:[Float]=[CabJump.toe,CabJump.hinge-0.08,CabJump.hinge,CabJump.hinge+0.33,
                           CabJump.hinge+0.67,-1.95,-0.88,CabJump.crest]
        for s:Float in [-1,1] {
            let a=min(s*0.40,s*CabJump.railHalf),b=max(s*0.40,s*CabJump.railHalf)
            for (z,next) in zip(slots,slots.dropFirst()) {
                let top:Float=z<CabJump.hinge ? 0.014:0.006
                let left=point(a,z,top),right=point(b,z,top)
                let leftEnd=point(a,next,top),rightEnd=point(b,next,top)
                panel(left,leftEnd,rightEnd,right,steel,.metal)
                panel(left-up*0.08,leftEnd-up*0.08,leftEnd,left,brace,.metal)
                panel(right,rightEnd,rightEnd-up*0.08,right-up*0.08,brace,.metal)
                let strip=s*(CabJump.railHalf-0.045)
                panel(point(strip-0.023,z,top+0.011),point(strip-0.023,next,top+0.011),
                     point(strip+0.023,next,top+0.011),point(strip+0.023,z,top+0.011),amber,.mark)
                if lod==0 {
                    for tread in stride(from:z+0.11,to:next-0.06,by:0.23) {
                        panel(point(a+0.055,tread,top+0.008),point(a+0.055,tread+0.026,top+0.008),
                             point(b-0.06,tread+0.026,top+0.008),point(b-0.06,tread,top+0.008),edge,.metal)
                    }
                }
            }
            let x=s*1.085
            for z:Float in [-2.91,-1.82,-0.61,0.28] {
                beam(V3(x,1.105,z),point(x,z,-0.08),0.088,brace,.metal)
                if z<0.2 {beam(V3(x,1.105,z-0.55),point(x,z,-0.09),0.064,brace,.metal)}
            }
            let tip=point(s*0.81,CabJump.crest,-0.038)
            box(tip,V3(0.82,0.073,0.071),amber,.mark)
        }
        // Broad low stock barriers close the drive-around line, leaving
        // the two pedestrian gaps between their inner ends and the truck.
        for barrier in CabJump.barriers {
            let side=CabJump.local(barrier.p)
            let z=side.y,x=side.x,span=barrier.half
            let at=V3(x,0,z)
            box(at+up*0.15,V3(2*span.x,0.31,2*span.y),rgb(0x5e5b55),.matte)
            box(at+up*0.379,V3(2*span.x-0.18,0.18,2*span.y-0.16),rgb(0x887e69),.matte)
            for line in stride(from:x-span.x+0.28,to:x+span.x-0.02,by:0.43) {
                let q:Float=0.404
                panel(V3(line-0.22,0.475,z-span.y+0.175),V3(line-0.01,0.475,z-span.y+0.79),
                      V3(line+0.16,0.475,z-span.y+0.79),V3(line-0.05,0.475,z-span.y+0.175),amber,.mark)
                box(V3(line,q,z-span.y+0.076),V3(0.16,0.105,0.035),amber,.mark)
            }
        }
        if lod<2 {
            let flash=s.clock*1.72-floor(s.clock*1.72)
            if flash<0.17 || (flash>0.27 && flash<0.41) {
                for s:Float in [-1,1] {
                    cylinder(V3(s*0.92,2.989,0.785),0.072,0.113,rgb(0xffac33),8,.glow)
                    box(point(s*1.07,CabJump.crest,0.013),V3(0.091,0.034,0.064),rgb(0xffb438),.glow)
                }
            }
            label("BLACKBIRD",V3(0,2.765,2.906),V2(1.05,0.125),0xffebce,0)
            label("BV 57 TOW",V3(0,0.60,3.604),V2(0.485,0.105),0x141919,0)
            label("BV 57 TOW",V3(0,0.525,-3.579),V2(0.485,0.105),0x141919,0,back:true)
        }
    }
}
