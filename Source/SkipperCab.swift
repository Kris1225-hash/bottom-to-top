import Foundation
import simd

extension Skipper {
    struct Cab {
        enum Rider:String {case dace,hedley}
        enum Action {case ride,dash,listen}
        var rider:Rider?
        var action:Action = .ride
        var reach:Float=0
        var window:Float=0
        var gullThrough=false
        var recoil:Float=0

        var opening:Float {max(Skipper.fraction(window),gullThrough ? Self.clearOpening:0)}
        var admitsGull:Bool {opening>=Self.clearOpening}
        static let clearOpening:Float=0.86

        static let passenger=V3(-0.455,1.089,0.668)
        static let wallZ:Float = -0.108
        static let wallDepth:Float=0.055
        static let port=V3(-0.302,1.517,wallZ+wallDepth*0.5)
        static let holeRadius:Float=0.024
        static let practice=V3(-0.185,1.622,1.487)
        static func practiceBeat(_ time:Float)->Float {
            let t=time.isFinite ? max(0,time).truncatingRemainder(dividingBy:4.64):0
            return ease(0.43,1.39,t)*(1-ease(1.64,2.53,t))
        }
        static let floor:Float=0.518
        static let near:Float=14
        static let mid:Float=43
        static let windowSill:Float=1.251
        static let travel:Float=1.075

        static func level(_ distance:Float)->Int {distance<near ? 0:distance<mid ? 1:2}

        // Both inserts are sampled in the live suspension frame. They use
        // the same physical shell as the road and bonnet views.
        static func passengerView(_ shell:Basis)->Viewpoint {
            Viewpoint(eye:shell.at(V3(-1.91,1.94,1.16)),target:shell.at(V3(-0.370,1.585,0.786)),fov:0.76)
        }
        static func throughScreen(_ shell:Basis)->Viewpoint {
            Viewpoint(eye:shell.at(V3(0.192,1.963,0.065)),target:shell.at(V3(-0.370,1.730,1.48)),fov:1.01)
        }

        static func rollPane(_ source:ArtPart,_ fraction:Float)->ArtPart {
            let progress=Skipper.fraction(fraction)
            if progress==0 {return source}
            let stroke=progress*travel
            // The guides follow the door's inward rake. Clip the part in
            // the guides to the body sill, concealing the glass in the leaf.
            let step=V3(-0.032*stroke,-stroke,0)
            let sill=[V4(0,1,0,-windowSill)]
            let pieces=source.pieces.compactMap { group -> ArtBatch? in
                var visible=[ArtFace](),concealed=[ArtFace]()
                for old in group.faces {
                    let moved=ArtFace(a:old.a+step,b:old.b+step,c:old.c+step,n:old.n)
                    BodySkin.trim(moved,sill,&visible,&concealed)
                    concealed.removeAll(keepingCapacity:true)
                }
                return visible.isEmpty ? nil:ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:visible)
            }
            return ArtPart(name:source.name,pivot:source.pivot,pieces:pieces)
        }

        static func clear(_ part:ArtPart)->ArtPart {
            ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.map {
                let batch=$0
                return ArtBatch(channel:batch.channel,material:batch.material == .window ? .clearCab:batch.material,
                                color:batch.color,faces:batch.faces)
            })
        }

        static func bulkhead(_ mesh:Mesh,_ root:Basis,_ portOpen:Bool,_ lod:Int) {
            let prev=mesh.t
            defer {mesh.t=prev}
            mesh.t=root
            let back=rgb(0x777a6e),rubber=rgb(0x343732)
            let width:Float=0.860,bottom:Float=0.5595,top:Float=2.2785
            guard portOpen else {
                mesh.box(V3(0,1.419,wallZ),V3(width*2,1.719,wallDepth),back,.matte,base:false)
                return
            }
            let sides=lod==0 ? 16:8
            // Triangulate the existing rectangle around the actual bore.
            // Each contour terminates on the original panel boundary.
            let corners=[V2(width,top),V2(-width,top),V2(-width,bottom),V2(width,bottom)]
            var phases=(0..<sides).map{Float($0)*tau/Float(sides)}
            phases+=corners.map { c in
                let a=atan2(c.y-port.y,c.x-port.x)
                return a<0 ? a+tau:a
            }
            phases.sort()
            func point(_ a:Float,_ z:Float,_ outer:Bool)->V3 {
                let x=cos(a),y=sin(a)
                let hx=x>0 ? width-port.x:port.x+width,hy=y>0 ? top-port.y:port.y-bottom
                let span=min(hx/max(abs(x),0.00001),hy/max(abs(y),0.00001))
                let radius=outer ? span:holeRadius
                return V3(port.x+x*radius,port.y+y*radius,z)
            }
            let front=wallZ+wallDepth/2,rear=wallZ-wallDepth/2
            for i in phases.indices {
                let a=phases[i],b=phases[(i+1)%phases.count]
                let f=point(a,front,false),g=point(b,front,false)
                let r=point(a,rear,false),s=point(b,rear,false)
                mesh.panel(f,point(a,front,true),point(b,front,true),g,back)
                mesh.panel(s,point(b,rear,true),point(a,rear,true),r,back*0.94)
                mesh.panel(g,f,r,s,rubber,.rubber)
            }
            // Original perimeter joins the same floor, lining and header.
            for side:Float in [-1,1] {
                mesh.panel(V3(side*width,bottom,rear),V3(side*width,top,rear),
                           V3(side*width,top,front),V3(side*width,bottom,front),back)
            }
            for y in [bottom,top] {
                mesh.panel(V3(-width,y,rear),V3(width,y,rear),V3(width,y,front),V3(-width,y,front),back)
            }
        }
    }

    struct Display {
        let id:Int
        var pose:Pose
        var birds:LotGulls?
        var drawPose:Pose {
            var sample=pose
            if let birds,var cab=sample.cab {
                cab.gullThrough=cab.gullThrough || birds.usesWindow
                cab.recoil=max(cab.recoil,birds.cabThreat)
                sample.cab=cab
            }
            return sample
        }
    }
}
