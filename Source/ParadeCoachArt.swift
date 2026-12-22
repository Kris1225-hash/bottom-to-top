import Foundation
import simd

private enum CoachFinish {
    static let cream=rgb(0xe1d5b8), pearl=rgb(0xf3e7cd), dusk=rgb(0x50415c)
    static let plum=rgb(0x61405b), wine=rgb(0x74374c), blue=rgb(0x668783)
    static let bumper=rgb(0x35383b), seal=rgb(0x293332), tar=rgb(0x292a2a)
    static let chrome=rgb(0xa8ada7), brass=rgb(0xc1a27c), gasket=rgb(0x35403e)
    static let glass=rgb(0x5e7874), smoked=rgb(0x516364), liner=rgb(0xb1a18f)
    static let floor=rgb(0x3c393e), raiser=rgb(0x55474c), step=rgb(0xc49457)
    static let head=rgb(0xd8d7bc), tail=rgb(0xb04436), cold=rgb(0x859288)
    static let marker=rgb(0xe2a653), cloth=rgb(0x475363), clothEdge=rgb(0x343e51)
}

/// Local immutable render batches. The live pass only transforms them,
/// steers the wheels and folds the door; it does not tessellate the coach.
private struct CoachBatch {
    let v:[Vertex]
    let labels:[Label3D]

    init(_ mesh:Mesh) {v=mesh.v;labels=mesh.labels}

    func append(_ mesh:Mesh,_ frame:Basis) {
        mesh.v.append(contentsOf:v.lazy.map { original in
            var v=original
            v.pos=frame.at(v.pos)
            let n=frame.rotate(V3(Float(v.normal.x),Float(v.normal.y),Float(v.normal.z)))
            v.normal.x=Int16(n.x)
            v.normal.y=Int16(n.y)
            v.normal.z=Int16(n.z)
            return v
        })
        for l in labels {
            mesh.labels.append(Label3D(text:l.text,pos:frame.at(l.pos),f:frame.rotate(l.f),
                                       top:frame.rotate(l.top),size:l.size,color:l.color,bg:l.bg,highway:l.highway))
        }
    }
}

private typealias CF = CoachFinish
private typealias Coach = ParadeCoach

private struct CoachArtwork {
    let body,glass,wheel,leaf,leafGlass,frontLit,rearLit,redder,stepsLit:CoachBatch
    let driver:CoachBatch

    static let detail=(0...2).map(CoachArtwork.init)

    init(_ lod:Int) {
        let solid=Mesh(),panes=Mesh(),tyre=Mesh(),door=Mesh(),doorPanes=Mesh()
        let driving=Mesh(),red=Mesh(),brake=Mesh(),stairs=Mesh(),seated=Mesh()
        let design=CoachBody(solid:solid,glass:panes,lod:lod)
        design.sides()
        design.endFaces()
        design.roof()
        design.underbody()
        design.interior()
        design.fittings()
        design.lamps(driving,red,brake,stairs)
        Self.wheel(tyre,lod)
        Self.door(door,doorPanes,lod)
        Self.driver(seated,lod)
        body=CoachBatch(solid);glass=CoachBatch(panes);wheel=CoachBatch(tyre)
        leaf=CoachBatch(door);leafGlass=CoachBatch(doorPanes);driver=CoachBatch(seated)
        frontLit=CoachBatch(driving);rearLit=CoachBatch(red);redder=CoachBatch(brake);stepsLit=CoachBatch(stairs)
    }

    private static func wheel(_ m:Mesh,_ lod:Int) {
        let n=[20,12,10][lod]
        let r=Coach.wheelRadius
        let profile:[(Float,Float,V3)] = [
            (-0.151,r-0.048,CF.tar*0.80),(-0.095,r,CF.tar*1.05),
            (0.095,r,CF.tar*1.11),(0.147,r-0.042,CF.tar),(0.154,r-0.105,CF.tar*0.93)
        ]
        let ring=lod==2 ? [profile[0],profile[1],profile[3],profile[4]]:profile
        for i in 1..<ring.count {
            let a=ring[i-1],b=ring[i]
            m.tube(V3(a.0,0,0),V3(b.0,0,0),V3(0,0,1),up,a.1,b.1,a.2,n,.rubber,false)
        }
        func disc(_ p:V3,_ radius:Float,_ tint:V3,_ material:Paint,_ slices:Int) {
            let table=ringTables[slices]
            for i in 0..<slices {
                let a=table[i]*radius,b=table[i+1]*radius
                m.tri(p,p+V3(0,a.y,a.x),p+V3(0,b.y,b.x),tint,material,normal:V3(1,0,0))
            }
        }
        disc(V3(0.156,0,0),0.386,CF.tar,.rubber,n)
        if lod<2 {
            m.tube(V3(0.157,0,0),V3(0.177,0,0),V3(0,0,1),up,0.349,0.326,CF.chrome,n,.metal,false)
            m.tube(V3(0.177,0,0),V3(0.164,0,0),V3(0,0,1),up,0.326,0.293,CF.chrome*0.67,n,.metal,false)
        }
        disc(V3(0.169,0,0),lod<2 ? 0.295:0.326,CF.chrome*0.73,.metal,n)
        disc(V3(0.186,0,0),0.148,CF.chrome,.metal,n)
        if lod<2 {
            for i in 0..<8 {
                let d=ringTables[8][i]
                disc(V3(0.172,d.x*0.239,d.y*0.239),0.027,CF.seal,.rubber,7)
                if lod==0 {
                    disc(V3(0.190,d.x*0.114,d.y*0.114),0.012,CF.chrome*0.58,.metal,6)
                }
            }
        }
    }

    private static func door(_ m:Mesh,_ panes:Mesh,_ lod:Int) {
        let l=Coach.leafLength
        let low=Coach.doorSill
        let bottomGlass:Float = 1.07
        let topGlass=Coach.doorTop-0.068
        let middle:Float = 1.762
        let z = -l*0.5
        let w:Float = 0.052
        m.box(V3(0,(low+bottomGlass)*0.5,z),V3(w,bottomGlass-low,l-0.012),CF.plum,.auto)
        m.box(V3(-0.027,0.568,z),V3(0.009,0.076,l-0.025),CF.dusk,.trim)
        m.box(V3(-0.030,0.998,z),V3(0.011,0.055,l-0.027),CF.blue,.paint)
        for edge in [-l+0.031,-0.031] {
            m.box(V3(0,(bottomGlass+topGlass)*0.5,edge),
                  V3(w,topGlass-bottomGlass,0.059),CF.seal,.metal)
        }
        for y in [bottomGlass,middle,topGlass] {
            m.box(V3(0,y,z),V3(w,0.056,l-0.010),CF.seal,.metal)
        }
        m.box(V3(0,Coach.doorTop-0.027,z),V3(w,0.054,l-0.010),CF.plum,.auto)
        for (a,b) in [(bottomGlass+0.026,middle-0.026),(middle+0.026,topGlass-0.026)] {
            let pane=lod<2 ? panes:m
            pane.panel(V3(-0.005,a,-l+0.051),V3(-0.005,b,-l+0.051),
                       V3(-0.005,b,-0.053),V3(-0.005,a,-0.053),CF.smoked,lod<2 ? .windscreen:.window)
        }
        if lod==0 {
            m.box(V3(-0.028,0.949,z),V3(0.018,0.075,0.126),CF.gasket,.rubber)
            m.beam(V3(0.045,1.22,z),V3(0.045,1.56,z),0.029,CF.brass,.metal)
        }
    }

    private static func driver(_ mesh:Mesh,_ lod:Int) {
        guard lod<2 else {return}
        let base=Basis(V3(0.639,0.805,3.72))
        let paint=ArtPaint(skin:rgb(0xb67d59),hair:rgb(0x473c37),coat:rgb(0x313e50),
                           trousers:rgb(0x292e37),accent:rgb(0xbc854c))
        if lod==0,let model=ArtLibrary.shared?["walker2",1] {
            let pelvis=base.moved(V3(0,-0.351,0))
            let spine=model[joint:"torso"],head=model[joint:"head"],hips=model[joint:"body"]
            let chest=pelvis.moved(spine.pivot,0,-0.101)
            mesh.drawPart(hips,pelvis.moved(hips.pivot),paint)
            mesh.drawPart(spine,chest,paint)
            mesh.drawPart(head,chest.moved(head.pivot-spine.pivot,0.072,0.087),paint)
            for side:Float in [-1,1] {
                let tag=side<0 ? "L":"R"
                let thigh=model[joint:"thigh"+tag],shin=model[joint:"shin"+tag],shoe=model[joint:"shoe"+tag]
                let feet=base.at(V3(side*0.116,shoe.pivot.y,0.433+side*0.027))
                let leg=Reach(pelvis.at(thigh.pivot),feet,V3(side*0.086,0,1),
                              distance(thigh.pivot,shin.pivot),distance(shin.pivot,shoe.pivot),V3(0,0,1))
                mesh.drawPart(thigh,leg.upper,paint);mesh.drawPart(shin,leg.lower,paint)
                mesh.drawPart(shoe,Basis(leg.end,side*0.065),paint)
                let arm=model[joint:"arm"+tag],forearm=model[joint:"forearm"+tag]
                let grip=CoachBody.wheelMount.at(V3(side*0.186,0.045,0.022))
                let shoulder=chest.at(arm.pivot-spine.pivot)
                let u=distance(arm.pivot,forearm.pivot)
                let lower:Float=0.299
                let reach=Reach(shoulder,grip,V3(side*0.52,-1,-0.11),u,lower,V3(0,0,1))
                mesh.drawPart(arm,reach.upper,paint);mesh.drawPart(forearm,reach.lower,paint)
            }
        } else {
            mesh.t=base
            mesh.box(V3(0,0.72,-0.05),V3(0.44,0.47,0.28),paint.coat,.trim)
            mesh.crown(V3(0,1.08,0.025),V3(0.118,0.174,0.106),paint.skin,7,.complexion)
            mesh.crown(V3(0,1.174,0.007),V3(0.126,0.075,0.116),paint.hair,7,.trim)
            mesh.t = .identity
        }
    }
}

private struct CoachBody {
    let solid,glass:Mesh
    let lod:Int

    private static let width:[V2] = [
        V2(0.32,1.180),V2(0.52,1.232),V2(1.09,1.263),V2(1.69,1.27),
        V2(2.65,1.255),V2(3.06,1.226),V2(3.24,1.196),V2(3.42,1.132),V2(3.53,0.858)
    ]
    private static let front:[V2] = [
        V2(0.32,5.563),V2(0.59,5.700),V2(1.22,5.710),V2(1.53,5.687),
        V2(2.38,5.545),V2(3.07,5.431),V2(3.25,5.390),V2(3.53,5.270)
    ]
    private static let rear:[V2] = [
        V2(0.32,5.580),V2(0.62,5.709),V2(1.65,5.705),V2(2.46,5.675),V2(3.53,5.490)
    ]

    private func curve(_ y:Float,_ samples:[V2])->Float {
        for i in 1..<samples.count where y<=samples[i].x {
            let a=samples[i-1],b=samples[i]
            return mix(a.y,b.y,sat((y-a.x)/(b.x-a.x)))
        }
        return samples.last!.y
    }

    private func width(_ y:Float)->Float {curve(y,Self.width)}

    /// The outside corners roll into each end; the side stays straight between the end returns.
    private func end(_ front:Bool,_ x:Float,_ y:Float)->V3 {
        let w=width(y)
        let u=sat((abs(x)-min(w*0.79,0.97))/max(0.10,w-min(w*0.79,0.97)))
        let f=curve(y,front ? Self.front:Self.rear)-u*u*(front ? 0.365:0.265)
        return V3(x,y,f*(front ? 1:-1))
    }

    private func side(_ s:Float,_ y:Float,_ z:Float,_ shift:Float=0)->V3 {
        V3(s*(width(y)+shift),y,clamp(z,end(false,width(y),y).z,end(true,width(y),y).z))
    }

    private func lateral(_ mesh:Mesh,_ s:Float,_ lo:Float,_ hi:Float,_ a:Float,_ b:Float,
                         _ tone:V3,_ paint:Paint,_ shift:Float=0) {
        let p=side(s,lo,a,shift),q=side(s,hi,a,shift),r=side(s,hi,b,shift),t=side(s,lo,b,shift)
        if s>0 {mesh.panel(p,q,r,t,tone,paint)} else {mesh.panel(t,r,q,p,tone,paint)}
    }

    private func fittedSide(_ s:Float,_ lo:Float,_ hi:Float,_ a:Float,_ b:Float,
                            _ tone:V3,_ paint:Paint,_ shift:Float=0) {
        if s>0 || b<=Coach.doorRear || a>=Coach.doorFront || hi<=Coach.doorSill || lo>=Coach.doorTop {
            lateral(solid,s,lo,hi,a,b,tone,paint,shift)
        } else {
            lateral(solid,s,lo,hi,a,Coach.doorRear,tone,paint,shift)
            lateral(solid,s,lo,hi,Coach.doorFront,b,tone,paint,shift)
        }
    }

    private func sidePane(_ s:Float,_ lo:Float,_ hi:Float,_ a:Float,_ b:Float,_ driver:Bool=false) {
        let target=lod<2 ? glass:solid
        lateral(target,s,lo,hi,a,b,driver ? CF.glass:CF.smoked,lod<2 ? .windscreen:.window,-0.014)
        if lod<2 {
            lateral(solid,s,lo-0.026,lo+0.004,a,b,CF.seal,.trim,0.006)
            lateral(solid,s,hi-0.004,hi+0.028,a,b,CF.seal,.trim,0.006)
            for z in [a,b] {
                lateral(solid,s,lo,hi,z-0.022,z+0.022,CF.seal,.trim,0.005)
            }
        }
    }

    func sides() {
        let edges:[(Float,Float,V3,Paint)] = [
            (0.337,0.514,CF.dusk,.auto),(0.514,0.59,CF.wine,.auto),
            (0.590,1.132,CF.plum,.auto),(1.132,1.184,CF.blue,.auto),
            (1.184,1.221,CF.cream*0.93,.auto),(1.221,1.713,CF.cream,.auto),
            (1.713,1.779,CF.seal,.trim),(3.058,3.116,CF.dusk,.auto),(3.116,3.249,CF.cream,.auto),
            (3.249,3.42,CF.pearl,.auto),(3.42,3.53,CF.cream,.roof)
        ]
        let split:[Float] = [-5.06,-3.47,-1.70,0.07,1.84,3.55]
        let lo:Float = 1.779,hi:Float = 3.058
        let winFront:Float = 5.08

        for s:Float in [-1,1] {
            skirt(s)
            for (a,b,col,mat) in edges where a>=1.132 {
                fittedSide(s,a,b,-5.9,5.9,col,mat)
            }
            for z in 1..<split.count {
                let a=split[z-1]+0.033,b=split[z]-0.033
                sidePane(s,lo+0.028,hi-0.021,a,b)
                let r=split[z]
                lateral(solid,s,lo,hi,r-0.033,r+0.033,CF.seal,.trim)
                if lod==0 {
                    // Gathered curtains against the aft mullion leave a clean window outline.
                    for i in 0..<3 {
                        let x=s*(width(2.63)-0.102-Float(i%2)*0.021)
                        solid.box(V3(x,2.50,a+0.045+Float(i)*0.051),V3(0.034,0.965,0.054),
                                  CF.liner*mix(0.71,0.95,Float(i)/2),.trim)
                    }
                }
            }
            lateral(solid,s,lo,hi,-5.90,split[0]+0.034,CF.plum,.auto)
            if s>0 {
                // The offside driver pane and the forward quarterlight.
                // This patch occupies the same opening on both passes.
                lateral(solid,s,lo,hi,3.58,3.73,CF.cream,.auto)
                lateral(solid,s,lo,hi,winFront-0.197,5.93,CF.cream,.auto)
                lateral(solid,s,lo,1.845,3.73,winFront-0.197,CF.cream,.auto)
                lateral(solid,s,2.993,hi,3.73,winFront-0.197,CF.cream,.auto)
                sidePane(s,1.845,2.993,3.73,winFront-0.197,true)
                lateral(solid,s,1.70,3.01,4.354,4.404,CF.seal,.trim,0.025)
            } else {
                fittedSide(s,lo,hi,3.58,5.93,CF.cream,.auto)
                lateral(solid,s,Coach.doorTop,hi,Coach.doorRear,Coach.doorFront,CF.cream,.auto)
                lateral(solid,s,1.76,3.02,Coach.doorRear-0.043,Coach.doorRear,CF.seal,.trim,0.008)
            }
            if lod<2 {luggage(s)}
            if lod==0 {coachMark(s)}
        }
    }

    private func skirt(_ s:Float) {
        let arcs=[Coach.rearAxle,Coach.frontAxle]
        let radius:Float = 0.582
        let top:Float = 1.132
        let bottom:Float = 0.337
        let n=lod==0 ? 12:lod==1 ? 8:5
        var cursor:Float = -5.9
        for axle in arcs {
            let left=axle-radius,right=axle+radius
            fittedSide(s,bottom,0.514,cursor,left,CF.dusk,.auto)
            fittedSide(s,0.514,0.59,cursor,left,CF.wine,.auto)
            fittedSide(s,0.59,top,cursor,left,CF.plum,.auto)
            func rim(_ i:Int,_ grow:Float)->V2 {
                let a=Float(i)*pi/Float(n)
                return V2(axle-(radius+grow)*cos(a),Coach.wheelRadius+(radius+grow)*sin(a))
            }
            for i in 0..<n {
                let a=rim(i,0),b=rim(i+1,0)
                let outA=rim(i,0.036),outB=rim(i+1,0.036)
                let p=side(s,a.y,a.x),q=side(s,top,a.x),r=side(s,top,b.x),t=side(s,b.y,b.x)
                if s>0 {solid.panel(p,q,r,t,CF.plum,.auto)} else {solid.panel(t,r,q,p,CF.plum,.auto)}
                let skinA=side(s,outA.y,outA.x,0.009),skinB=side(s,outB.y,outB.x,0.009)
                let A=side(s,a.y,a.x,0.010),B=side(s,b.y,b.x,0.010)
                let C=A-V3(s*0.174,0,0),D=B-V3(s*0.174,0,0)
                if s>0 {
                    solid.panel(A,skinA,skinB,B,CF.bumper,.trim)
                    solid.panel(B,D,C,A,CF.tar,.rubber)
                } else {
                    solid.panel(B,skinB,skinA,A,CF.bumper,.trim)
                    solid.panel(A,C,D,B,CF.tar,.rubber)
                }
            }
            for z in [left,right] {
                lateral(solid,s,bottom,Coach.wheelRadius,z-0.026,z+0.009,CF.dusk,.trim,0.004)
            }
            cursor=right
        }
        fittedSide(s,bottom,0.514,cursor,5.9,CF.dusk,.auto)
        fittedSide(s,0.514,0.59,cursor,5.9,CF.wine,.auto)
        fittedSide(s,0.59,top,cursor,5.9,CF.plum,.auto)
    }

    private func endPanel(_ mesh:Mesh,_ front:Bool,_ left:Float,_ right:Float,_ low:Float,_ high:Float,
                          _ tint:V3,_ material:Paint,_ shift:Float=0) {
        let direction:Float = front ? 1:-1
        func point(_ u:Float,_ y:Float)->V3 {
            end(front,u*width(y),y)+V3(0,0,shift*direction)
        }
        let a=point(left,low),b=point(right,low),c=point(right,high),d=point(left,high)
        if front {mesh.panel(a,b,c,d,tint,material)} else {mesh.panel(d,c,b,a,tint,material)}
    }

    func endFaces() {
        let segments:[Float] = [-1,-0.85,-0.765,-0.47,0,0.47,0.765,0.85,1]
        for front in [true,false] {
            let lo:Float = front ? 1.533:1.821
            let hi:Float = front ? 3.020:2.981
            let band:[(Float,Float,V3,Paint)] = [
                (0.337,0.530,CF.bumper,.trim),(0.53,0.64,CF.wine,.auto),
                (0.64,1.13,CF.plum,.auto),(1.13,1.184,CF.blue,.auto),
                (1.184,1.224,CF.cream*0.89,.auto),(1.224,lo,CF.cream,.auto),
                (hi,hi+0.046,CF.seal,.trim),(hi+0.046,3.25,CF.cream,.auto),
                (3.25,3.42,CF.pearl,.auto),(3.42,3.53,CF.cream,.roof)
            ]
            for i in 1..<segments.count {
                let a=segments[i-1],b=segments[i]
                for (low,high,tint,mat) in band {
                    endPanel(solid,front,a,b,low,high,tint,mat)
                }
                if max(abs(a),abs(b))>0.85 || (!front && max(abs(a),abs(b))>0.765) {
                    endPanel(solid,front,a,b,lo,hi,CF.cream,.auto)
                } else {
                    let windows=lod<2 ? glass:solid
                    endPanel(windows,front,a,b,lo+0.021,hi,front ? CF.glass:CF.smoked,
                             lod<2 ? .windscreen:.window,-0.025)
                    endPanel(solid,front,a,b,lo,lo+0.021,CF.seal,.trim,0.002)
                }
            }
            let outer:Float=front ? 0.85:0.765
            for s:Float in [-1,1] {
                let a=s*outer
                endPanel(solid,front,a-0.015,a+0.015,lo,hi,CF.seal,.trim,0.008)
            }
        }

        // Flat plate and rubber between the face lamps. The wraparound cream
        // pillars and swept screen carry the coach silhouette side to side.
        let nose:Float=5.69,back:Float = -5.702
        solid.box(V3(0,0.73,nose),V3(0.586,0.173,0.061),CF.bumper,.trim)
        solid.box(V3(0,0.738,nose+0.034),V3(0.495,0.128,0.014),CF.pearl,.sign)
        solid.box(V3(0,0.657,back-0.018),V3(0.495,0.128,0.004),CF.marker,.sign)
        if lod<2 {
            solid.t=Basis(V3(0,0.737,nose+0.043))
            solid.label("K427 KCV",.zero,V2(0.442,0.074),0x283333,0xe8e0ca)
            solid.t=Basis(V3(0,0.659,back-0.025),pi)
            solid.label("K427 KCV",.zero,V2(0.442,0.073),0x283333,0xe2a653)
            solid.t = .identity
        }
        if lod==0 {
            endPanel(solid,true,-0.009,0.009,1.54,2.04,CF.seal,.trim,0.010)
            for s:Float in [-1,1] {
                let a=end(true,s*0.28,1.569)+V3(0,0,0.012)
                let b=end(true,s*0.73,2.007)+V3(0,0,0.016)
                solid.beam(a,b,0.021,CF.bumper,.metal,0.011)
                solid.beam(lerp(a,b,0.63),end(true,s*0.79,2.086)+V3(0,0,0.014),
                           0.033,CF.seal,.rubber,0.017)
            }
        }
        destination()
    }

    private func destination() {
        if lod==2 {return}
        // One board behind the raked glass in its own aluminium frame.
        let screencard:Float = 2.753
        let frame=Basis(V3(-0.302,screencard,end(true,0,screencard).z-0.059),0,0.16)
        solid.t=frame
        solid.box(.zero,V3(1.205,0.351,0.031),CF.gasket,.trim)
        solid.box(V3(0,0,0.018),V3(1.164,0.316,0.008),rgb(0xe5d4a8),.sign)
        solid.label("TRURO   " + Coach.stopTime,V3(0,0.084,0.025),V2(1.04,0.093),0x4a3341,0xe5d4a8)
        solid.label("VIA " + Coach.via,V3(0,-0.057,0.025),V2(1.035,0.141),0x333d39,0xe5d4a8)
        solid.t = .identity
    }

    func roof() {
        let h=Coach.height
        let guide:[Float] = [-1,-0.6,0,0.6,1]
        for i in 1..<guide.count {
            let a=guide[i-1]*width(h),b=guide[i]*width(h)
            solid.panel(end(false,a,h),end(true,a,h),end(true,b,h),end(false,b,h),CF.pearl,.roof)
        }
        if lod<2 {
            for z:Float in [-2.742,1.93] {
                solid.box(V3(0,3.516,z),V3(0.903,0.018,0.646),CF.seal,.trim)
                solid.box(V3(0,3.532,z),V3(0.831,0.031,0.581),CF.liner,.roof)
                if lod==0 {
                    solid.box(V3(0,3.548,z-0.224),V3(0.608,0.007,0.046),CF.cream,.trim)
                }
            }
        }
    }

    func underbody() {
        solid.box(V3(0,0.52,-0.768),V3(1.778,0.262,8.86),CF.bumper,.metal)
        solid.box(V3(0.591,0.462,4.395),V3(0.896,0.245,1.454),CF.bumper,.metal)
        solid.box(V3(0,0.55,-4.60),V3(1.70,0.30,1.48),CF.seal,.metal)
        for z in [Coach.rearAxle,Coach.frontAxle] {
            solid.axle(V3(0,Coach.wheelRadius,z),0.098,1.78,CF.gasket,8,.metal)
            for s:Float in [-1,1] {
                solid.box(V3(s*0.98,0.411,z-0.57),V3(0.432,0.321,0.072),CF.tar,.rubber)
            }
        }
        if lod==0 {
            let nozzle=V3(0.72,0.39,-5.423)
            solid.t=Basis(nozzle,0,pi*0.5)
            solid.cylinder(.zero,0.054,0.439,CF.chrome*0.62,11,.metal,cap:false)
            solid.cylinder(V3(0,0.204,0),0.044,0.017,CF.tar,11,.rubber)
            solid.t = .identity
            for s:Float in [-1,1] {
                solid.box(V3(s*0.697,0.456,1.1),V3(0.121,0.294,4.69),CF.gasket,.metal)
            }
        }
    }

    private func luggage(_ s:Float) {
        let pieces:[(Float,Float)] = [(-2.397,-0.994),(-0.974,0.415),(0.435,1.754)]
        for (a,b) in pieces {
            lateral(solid,s,0.669,1.081,a,b,CF.dusk*0.58,.trim,0.006)
            lateral(solid,s,0.689,1.067,a+0.018,b-0.017,CF.wine*0.965,.auto,0.011)
            let z=mix(a,b,0.56)
            solid.box(V3(s*(width(0.93)+0.018),0.93,z),V3(0.022,0.066,0.155),CF.gasket,.trim)
            if lod==0 {
                solid.box(V3(s*(width(0.93)+0.029),0.936,z),V3(0.015,0.023,0.115),CF.chrome,.metal)
            }
        }
        if lod==0 {
            lateral(solid,s,0.743,1.081,-5.20,-4.061,CF.dusk,.trim,0.006)
            for i in 0..<9 {
                let a = -5.177+Float(i)*0.121
                lateral(solid,s,0.786,1.043,a,a+0.037,CF.tar,.rubber,0.014)
                lateral(solid,s,0.780,1.049,a+0.035,a+0.053,CF.plum,.metal,0.023)
            }
        }
    }

    private func coachMark(_ s:Float) {
        let foil:Float = 0.017
        func p(_ y:Float,_ z:Float)->V3 {side(s,y,z,foil)}
        let arrows:[(Float,Float,Float,V3)] = [
            (-4.75,-2.49,-1.67,CF.blue),(-4.57,-2.20,-1.40,CF.wine*1.02)
        ]
        for (a,b,c,color) in arrows {
            let shift:Float = color==CF.blue ? 0:0.113
            let u=p(1.28+shift,a),v=p(1.28+shift,b),w=p(1.50+shift,c),x=p(1.35+shift,b)
            if s>0 {solid.panel(u,x,w,v,color,.paint)}
            else {solid.panel(v,w,x,u,color,.paint)}
        }
        solid.t=Basis(V3(s*1.281,1.459,0.381),s*pi*0.5)
        solid.label("CARRICK COACHES",.zero,V2(2.69,0.201),0x55354c,0xe1d5b8)
        solid.t = .identity
    }

    func interior() {
        if lod==2 {stairs();return}
        // Quiet floor, burgundy seat backs and cream moulded parcel shelves.
        solid.box(V3(0,Coach.saloon-0.057,-0.936),V3(2.348,0.114,9.01),CF.floor,.rubber)
        solid.box(V3(0.031,Coach.saloon-0.054,3.687),V3(2.032,0.108,0.236),CF.floor,.rubber)
        solid.box(V3(0,1.153,-5.33),V3(2.256,0.239,0.341),CF.floor,.rubber)
        solid.box(V3(0.66,0.762,4.234),V3(1.033,0.086,1.952),CF.bumper,.rubber)
        for s:Float in [-1,1] {
            solid.box(V3(s*1.195,1.425,-0.816),V3(0.050,0.625,9.711),CF.raiser,.trim)
            solid.box(V3(s*1.195,3.11,-0.918),V3(0.053,0.178,9.558),CF.liner,.trim)
            solid.box(V3(s*0.975,2.923,-0.901),V3(0.382,0.084,9.49),CF.liner,.trim,base:false)
            solid.box(V3(s*0.789,2.993,-0.901),V3(0.042,0.133,9.49),CF.cream,.trim)
            solid.box(V3(s*0.796,2.918,-0.894),V3(0.028,0.041,9.48),CF.brass,.trim)
            solid.box(V3(s*0.224,Coach.saloon+0.004,-0.975),V3(0.023,0.008,8.91),CF.raiser,.trim)
            if lod==0 {
                for z:Float in [-4.45,-2.18,0.19,2.53] {
                    solid.beam(V3(s*1.145,3.206,z),V3(s*0.828,2.96,z),0.027,CF.cream,.trim)
                }
            }
        }
        solid.box(V3(0,3.328,-0.134),V3(1.75,0.042,10.527),CF.liner,.trim)
        for z:Float in [-4.31,-2.18,0.0,2.13] {
            solid.box(V3(0,3.291,z),V3(0.267,0.048,0.834),CF.gasket,.trim)
            solid.box(V3(0,3.263,z),V3(0.211,0.017,0.764),CF.cream,.lit)
        }
        stairs()
        cockpit()
        for (i,z) in Coach.seatRowZ.enumerated() {
            for x in Coach.seatX {seat(x,z,row:i)}
        }
    }

    private func stairs() {
        // The steps are part of the same space the boarding marks use.
        let z0=Coach.doorRear+0.035,z1=Coach.doorFront-0.043,z=(z0+z1)*0.5
        for tread in Coach.treads {
            let width=tread.right-tread.left,raise:Float = 0.252
            solid.box(V3(tread.middle,tread.height-raise*0.5,z),V3(width,raise,z1-z0),CF.floor,.rubber)
            if lod<2 {
                solid.box(V3(tread.left+0.019,tread.height+0.002,z),V3(0.042,0.012,z1-z0-0.022),CF.step,.metal)
            }
            if lod==0 {
                for i in 0..<3 {
                    let x=tread.left+0.058+Float(i)*0.068
                    solid.box(V3(x,tread.height+0.004,z),V3(0.009,0.006,z1-z0-0.058),CF.gasket,.rubber)
                }
            }
        }
        for z in [z0-0.036,z1+0.036] {
            solid.box(V3(-0.809,0.738,z),V3(0.891,0.794,0.064),CF.raiser,.trim)
            solid.box(V3(-1.232,1.511,z),V3(0.054,2.215,0.059),CF.gasket,.rubber)
            if lod<2 {solid.box(V3(-1.021,0.791,z),V3(0.091,0.040,0.028),CF.bumper,.trim)}
            if lod==0 {
                solid.beam(V3(-1.100,1.246,z),V3(-0.383,1.973,z),0.034,CF.brass,.metal)
                solid.beam(V3(-0.380,0.838,z),V3(-0.380,2.005,z),0.031,CF.brass,.metal)
            }
        }
        if lod==0 {
            solid.box(V3(-0.289,1.547,z0+0.032),V3(0.22,0.237,0.081),CF.raiser,.trim)
            solid.box(V3(-0.281,1.593,z0+0.077),V3(0.146,0.060,0.014),CF.cream,.sign)
            solid.t=Basis(V3(-0.281,1.593,z0+0.086))
            solid.label("MIND THE STEP",.zero,V2(0.135,0.029),0x4b3d41,0xe1d5b8)
            solid.t = .identity
        }
    }

    private func seat(_ x:Float,_ z:Float,row:Int) {
        let y=Coach.saloon
        let tone=CF.cloth*mix(0.94,1.11,Float(row%4)/3)
        if lod==0 {
            solid.box(V3(x,y+0.231,z+0.026),V3(0.321,0.436,0.421),CF.raiser,.trim,base:false)
        } else {
            let a=V3(x-0.16,y+0.01,z-0.16),b=V3(x+0.16,y+0.01,z-0.16)
            solid.panel(a,a+up*0.44,b+up*0.44,b,CF.raiser,.trim)
        }
        solid.box(V3(x,y+0.442,z+0.062),V3(0.409,0.116,0.532),tone,.trim,base:false)
        solid.t=Basis(V3(x,y+0.788,z-0.197),0,-0.127)
        solid.box(.zero,V3(0.412,0.653,0.138),CF.wine*0.71,.trim,base:false)
        func swatch(_ h:Float,_ w:Float,_ y:Float,_ z:Float,_ color:V3,_ front:Bool) {
            let a=V3(-w,y-h,z),b=V3(w,y-h,z),c=V3(w,y+h,z),d=V3(-w,y+h,z)
            if front {solid.panel(a,b,c,d,color,.trim)} else {solid.panel(d,c,b,a,color,.trim)}
        }
        swatch(0.288,0.183,0.017,0.074,tone,true)
        swatch(0.087,0.174,0.225,0.078,CF.cream*0.81,true)
        swatch(0.087,0.174,0.225,-0.074,CF.cream*0.81,false)
        if lod==0 {
            swatch(0.116,0.149,-0.088,-0.074,CF.seal,false)
            swatch(0.011,0.144,-0.013,-0.076,CF.raiser,false)
        }
        solid.t = .identity
        if lod==0 && abs(x)<0.70 {
            let arm=x-sign(x)*0.207
            solid.beam(V3(arm,y+0.621,z-0.132),V3(arm,y+0.621,z+0.168),0.044,CF.clothEdge,.trim)
        }
    }

    private func cockpit() {
        let x:Float = 0.639
        let y:Float = 0.805
        solid.box(V3(x,0.961,3.725),V3(0.358,0.312,0.403),CF.bumper,.trim)
        solid.box(V3(x,1.224,3.719),V3(0.491,0.146,0.507),CF.clothEdge,.trim)
        solid.t=Basis(V3(x,1.534,3.435),0,-0.168)
        solid.box(.zero,V3(0.487,0.690,0.150),CF.cloth,.trim)
        solid.t=Basis(V3(0.635,1.377,4.704),0,0.12)
        solid.box(.zero,V3(1.017,0.276,0.409),CF.gasket,.trim)
        solid.box(V3(-0.034,0.147,-0.059),V3(0.543,0.055,0.270),CF.bumper,.trim)
        for q in [-0.155,0,0.155] as [Float] {
            solid.cylinder(V3(q,0.184,-0.058),0.051,0.011,CF.cold,9,.instrument)
        }
        solid.t = .identity
        solid.box(V3(0,1.316,5.016),V3(2.19,0.199,0.295),CF.gasket,.trim)
        solid.box(V3(0.324,y+0.180,3.813),V3(0.068,0.360,1.703),CF.raiser,.trim)
        solid.box(V3(-0.784,1.074,4.971),V3(0.838,0.523,0.217),CF.raiser,.trim)
        solid.t=Self.wheelMount
        solid.cylinder(V3(0,0,-0.046),0.064,0.259,CF.gasket,9,.metal)
        solid.t=Self.wheelMount.moved(.zero,0,pi*0.5)
        let rim:Float = 0.190
        let n=lod==0 ? 18:10
        for j in 0..<n {
            let a=ringTables[n][j]*rim,b=ringTables[n][j+1]*rim
            solid.beam(V3(a.x,0,a.y),V3(b.x,0,b.y),0.029,CF.seal,.rubber)
        }
        solid.box(.zero,V3(0.360,0.026,0.042),CF.bumper,.trim)
        solid.box(V3(0,0,-0.057),V3(0.065,0.032,0.171),CF.bumper,.trim)
        solid.t = .identity
    }

    static let wheelMount=Basis(V3(0.639,1.564,4.291),0,-0.48)

    func fittings() {
        if lod<2 {
            for s:Float in [-1,1] {
                // Two slim curb mirrors on black steel arms can be read at road height.
                let x:Float = s*1.356
                let z:Float = s<0 ? 4.988:5.157
                solid.beam(V3(s*1.207,2.55,z-0.067),V3(x,2.55,z-0.026),0.036,CF.gasket,.metal)
                solid.box(V3(x,2.422,z),V3(0.159,0.369,0.095),CF.bumper,.auto)
                solid.box(V3(x,2.427,z-0.049),V3(0.126,0.313,0.010),CF.cold,.metal)
            }
        }
        if lod==0 {
            // Recessed engine access and a shallow punched grille, not a painted square.
            let skin=rgb(0x703f54)
            solid.box(V3(0,1.127,-5.693),V3(1.425,0.584,0.036),CF.gasket,.trim)
            solid.box(V3(0,1.124,-5.713),V3(1.382,0.537,0.013),skin,.auto)
            solid.box(V3(0,1.137,-5.723),V3(1.12,0.308,0.008),CF.tar,.rubber)
            for i in 0..<8 {
                let y=1.01+Float(i)*0.036
                solid.box(V3(0,y,-5.731),V3(1.116,0.017,0.016),CF.bumper,.metal)
            }
            solid.box(V3(0,1.370,-5.735),V3(0.188,0.036,0.017),CF.chrome,.metal)
            solid.t=Basis(V3(0,1.508,-5.711),pi)
            solid.label("CARRICK COACHES",.zero,V2(1.32,0.112),0x693a52,0xe1d5b8)
            solid.t = .identity
        }
        for s:Float in [-1,1] {
            if lod<2 {
                for z:Float in [-4.34,-0.35,3.07] {
                    if z>2 {
                        // Nose wrapping marker, clear of the wheel opening.
                        solid.box(V3(s*1.263,1.292,z+0.48),V3(0.028,0.053,0.139),CF.marker,.lamp)
                    } else {
                        solid.box(V3(s*1.259,0.548,z),V3(0.022,0.058,0.138),CF.marker,.lamp)
                    }
                }
            }
        }
    }

    /// Matte/metal bezels and shaped lenses are permanent. Only switchable
    /// emitters are in the three tiny light batches.
    func lamps(_ driving:Mesh,_ red:Mesh,_ brake:Mesh,_ boarding:Mesh) {
        for s:Float in [-1,1] {
            let headX=s*0.807
            let headZ=end(true,headX,0.962).z
            solid.box(V3(headX,0.943,headZ-0.012),V3(0.622,0.254,0.087),CF.bumper,.trim)
            solid.box(V3(headX,0.943,headZ+0.027),V3(0.568,0.206,0.024),CF.chrome,.metal)
            for i in 0..<2 {
                let x=s*(0.645+Float(i)*0.185)
                let p=V3(x,0.950,headZ+0.045)
                lens(solid,p,V2(0.153,0.149),CF.cold,.metal,true)
                lens(driving,p+V3(0,0,0.014),V2(0.140,0.135),CF.head,.lamp,true)
                if lod==0 {
                    for j in 0..<4 {
                        let centre=p+V3(-0.044+Float(j)*0.029,0,0.015)
                        solid.box(centre,V3(0.004,0.112,0.005),CF.head*0.70,.metal,base:false)
                    }
                }
            }
            lens(solid,V3(s*1.072,0.95,headZ+0.030),V2(0.112,0.183),CF.marker,.metal,true)
            let x=s*1.01,a=end(false,x,0.819).z
            solid.box(V3(x,0.928,a-0.009),V3(0.281,0.634,0.051),CF.bumper,.trim)
            for (j,tint) in [CF.tail,CF.tail,CF.marker,CF.cold].enumerated() {
                let y=0.701+Float(j)*0.148
                let p=V3(x,y,a-0.041)
                lens(solid,p,V2(0.222,0.121),tint,.metal,false)
                if j==0 {lens(red,p-V3(0,0,0.014),V2(0.211,0.109),tint*0.56,.tail,false)}
                if j==1 {lens(brake,p-V3(0,0,0.014),V2(0.211,0.109),tint,.tail,false)}
            }
            if lod<2 {
                solid.box(V3(s*0.869,3.156,5.344),V3(0.092,0.062,0.053),CF.marker,.metal)
                driving.box(V3(s*0.869,3.156,5.375),V3(0.074,0.049,0.017),CF.marker,.lamp,base:false)
            }
        }
        if lod<2 {
            for z in [Coach.doorRear+0.060,Coach.doorFront-0.061] {
                solid.box(V3(-1.021,0.793,z),V3(0.078,0.028,0.023),CF.cold,.metal)
                boarding.box(V3(-1.026,0.78,z),V3(0.090,0.022,0.037),rgb(0xf5d29d),.lit)
            }
        }
    }

    private func lens(_ m:Mesh,_ p:V3,_ size:V2,_ tint:V3,_ paint:Paint,_ front:Bool) {
        let depth:Float=front ? 0.011:-0.011
        let bevel:Float=0.012
        let h=size*0.5
        let a=p+V3(-h.x,-h.y,0),b=p+V3(h.x,-h.y,0)
        let c=p+V3(h.x,h.y,0),d=p+V3(-h.x,h.y,0)
        let A=a+V3(bevel,bevel,depth),B=b+V3(-bevel,bevel,depth)
        let C=c+V3(-bevel,-bevel,depth),D=d+V3(bevel,-bevel,depth)
        func quad(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ tint:V3) {
            if front {m.panel(a,b,c,d,tint,paint)} else {m.panel(d,c,b,a,tint,paint)}
        }
        quad(A,B,C,D,tint)
        if lod==0 {
            quad(a,b,B,A,tint*0.68);quad(b,c,C,B,tint*0.84)
            quad(d,a,A,D,tint*0.79);quad(c,d,D,C,tint*1.13)
        }
    }
}

extension Mesh {
    /// Warm the immutable local models once after ArtLibrary is available.
    static func warmParadeCoach() {_ = CoachArtwork.detail}

    /// Add the coach to the transient opaque and automotive glazing batches.
    /// Add step emitters through ParadeCoach.stepEmitters if the world uses local finite lights.
    func paradeCoach(_ pose:ParadeCoach.Pose,_ panes:Mesh,lod:Int) {
        let lod=min(max(lod,0),2)
        let paint=CoachArtwork.detail[lod]
        let root=pose.basis
        paint.body.append(self,root)
        paint.glass.append(panes,root)
        let door=ParadeCoach.leaves(pose)
        for leaf in [door.0,door.1] {
            paint.leaf.append(self,leaf)
            paint.leafGlass.append(panes,leaf)
        }
        let spin=angle(pose.distance/ParadeCoach.wheelRadius)
        for z in [ParadeCoach.frontAxle,ParadeCoach.rearAxle] {
            let steering=z>0 ? pose.steer:0
            for s:Float in [-1,1] {
                let pivot=root.moved(V3(s*0.999,ParadeCoach.wheelRadius,z),steering+(s<0 ? pi:0),-s*spin)
                paint.wheel.append(self,pivot)
            }
        }
        paint.driver.append(self,root)
        if pose.lights {
            paint.frontLit.append(self,root)
            paint.rearLit.append(self,root)
        }
        if pose.brakes {paint.redder.append(self,root)}
        if pose.stepLights {paint.stepsLit.append(self,root)}
    }

    func paradeCoachTimetable(_ stop:HarbourStop,lod:Int) {
        guard lod<2 else {return}
        let before=t
        defer {t=before}
        t=Basis(stop.shelter.origin,stop.shelter.yaw)
        box(V3(1.08,1.527,-0.654),V3(0.517,0.143,0.007),CF.cream,.sign)
        label(ParadeCoach.stopTime+"   VIA "+ParadeCoach.via,V3(1.08,1.53,-0.648),
              V2(0.484,0.065),0x4d3b4b,0xe1d5b8)
    }
}

extension ParadeCoach {
    /// Waiting shot on the pavement; any actor is still drawn and moved by the scene.
    static func streetView(_ stop:HarbourStop)->Viewpoint {
        let b=parked(stop).basis
        return Viewpoint(eye:b.at(V3(-4.93,1.79,7.35)),target:b.at(V3(-1.74,1.54,1.25)),fov:0.91)
    }

    /// Rearward look from a window seat through the actual glass.
    static func windowView(_ pose:Pose)->Viewpoint {
        Viewpoint(eye:pose.basis.at(V3(-0.833,2.310,2.121)),
                  target:pose.basis.at(V3(-4.87,1.66,-2.35)),fov:0.78)
    }

    /// Optional culling for the transient scene batch, including the mirrors and roof.
    static func lod(_ pose:Pose,view:Viewpoint)->Int? {
        let d=distance(pose.basis.p,view.eye)
        if d<7 {return 0}
        guard d<118 else {return nil}
        let centre=pose.basis.at(V3(0,height*0.5,0))
        let q=centre-view.eye
        let z=dot(q,view.forward)
        let radius:Float = 6.30
        let extent=max(0,z)*tan(view.fov*0.5)
        if z < -radius ||
            abs(dot(q,view.vertical))>extent+radius ||
            abs(dot(q,view.horizontal))>extent*2.1+radius {return nil}
        return d<18 ? 0:d<43 ? 1:2
    }

    /// Keep these separate from coach geometry so lightStreet can use its normal moving-light budget.
    static func stepEmitters(_ pose:Pose)->[V3] {
        guard pose.stepLights else {return []}
        return [pose.basis.at(V3(-1.239,0.528,doorRear+0.090)),
                pose.basis.at(V3(-1.152,0.681,doorFront-0.150))]
    }
}
