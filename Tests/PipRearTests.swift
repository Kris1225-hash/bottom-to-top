import Foundation
import simd

extension Assemblies {
    static func pipRearChecks(_ art:ArtLibrary,catalog:Catalog = Catalog(Network()))throws {
        func require(_ test:Bool,_ message:String)throws {
            if !test {throw GameError.message("Two pips • rear window • "+message)}
        }
        guard let bus=art["wren",0],let loveday=art["loveday",0],let road=PipBus.Route(catalog.world) else {
            throw GameError.message("Two pips • rear window • missing production saloon, actor or route")
        }
        let start=road.sample(0)
        let route=PipMarch.Route(catalog,busShell:Basis(v3(start.p,catalog.contactY(start.p)),start.yaw))
        let skin=BodySkin(.wren,bus[joint:"body"])
        let body=lotGullFaces(skin.body,.identity)
        let pane=lotGullFaces(skin.glass,.identity).filter{$0.hi.z<PipBusArt.rearPaneZ+0.015}
        try require(pane.count>=2,"rear glass missing from the actual Wren pack")
        let seats=Mesh(),mesh=Mesh(),glass=Mesh(),face=Mesh()
        PipBusArt.rearChairs(seats,shell:.identity)
        func triangles(_ mesh:Mesh)->[LotGullTriangle] {
            stride(from:0,to:mesh.count,by:3).map{i in
                let v=mesh.v
                return LotGullTriangle(a:v[i].pos,b:v[i+1].pos,c:v[i+2].pos,m:.matte)
            }
        }
        let bodyIndex=LotGullIndex(body)
        func boarding(_ t:Float,_ lady:Bool,_ shell:Basis = .identity)->PipMarchArt.Ride {
            PipMarchArt.boarding(PipBus.sockets(t,takingLady:lady),age:t,in:shell,on:route,takingLady:lady)
        }
        let before=PipBus.sockets(0,takingLady:true)
        let old=PipMarch.boarding(before,in:.identity,on:route,takingLady:true)
        let entry=boarding(0,true)
        try require(entry.frame.feet.p==old.feet.p && entry.frame.board.p==old.board.p && entry.rear==0,
                    "boarding drifts away from the existing contact at the entrance")
        let duration=PipBus.boardingDuration
        let finished=boarding(duration,true)
        let locked=boarding(duration+1,true)
        try require(finished.rear==1 && locked.frame.board.p==finished.frame.board.p &&
                    finished.frame.feet.z.z < -0.99 && finished.frame.lady?.z.z ?? 0 < -0.99,
                    "the seated party or title did not latch to the back of the bus")
        let clean=boarding(duration,false)
        try require(clean.frame.lady==nil && clean.frame.board.p==finished.frame.board.p && clean.rear==1,
                    "the branch leaving the lady with Jo added a duplicate or lost the sign")
        var headroom=Float.greatestFiniteMagnitude,maxStep:Float=0
        for lady in [true,false] {
            var last:Basis?
            for tick in 0...Int((duration*60).rounded()) {
                let t=Float(tick)/60,ride=boarding(t,lady),pose=ride.frame
                if let last {maxStep=max(maxStep,distance(last.at(up),pose.board.at(up)))}
                last=pose.board
                if t<2.4 {continue}
                mesh.reset();glass.reset()
                mesh.pipMarch(pose,eye:V3(0,2,-6),panes:glass,seconds:t,showSkids:false,rear:ride.rear,models:art)
                let points=mesh.v.map(\.pos)+glass.v.map(\.pos)
                try require(!points.isEmpty && points.allSatisfy{$0.x.isFinite && $0.y.isFinite && $0.z.isFinite},
                            "nonfinite board, clothes or glazing at \(t)")
                headroom=min(headroom,2.5-(points.map(\.y).max() ?? 2.5))
                try require(points.allSatisfy{abs($0.x)<1.09 && $0.z > -3.59 && $0.z < 3.34},
                            "someone or a rigid prop passes through the body at \(t): \(points.first{ abs($0.x)>=1.09 || $0.z <= -3.59 || $0.z >= 3.34 } ?? .zero)")
            }
        }
        try require(headroom > 0.006 && maxStep<0.16,"roof clearance \(headroom), fastest board step \(maxStep)")
        mesh.reset();glass.reset()
        let marks=mesh.pipMarch(finished.frame,eye:V3(0,2.2,-6),panes:glass,seconds:duration,
                                showSkids:false,rear:finished.rear,models:art)
        mesh.pipMarchWords(marks)
        let text=mesh.labels.filter{$0.f.z < -0.9}
        try require(text.map(\.text)==["HARD SHOULDER","F M"],"rear face no longer carries both title lines")
        try require(mesh.labels.count==3,"the WICK face is needed at the front door")
        let contents=triangles(mesh)
        let rigid=body+triangles(seats)
        func ahead(_ eye:V3,_ aim:V3,_ faces:[LotGullTriangle],until:Float)->Float? {
            faces.compactMap{$0.ray(eye,aim-eye)}.filter{$0>0.0001 && $0<until}.min()
        }
        func through(_ eye:V3,_ aim:V3,_ until:Float=0.992)->Bool {
            ahead(eye,aim,pane,until:1.001) != nil && ahead(eye,aim,rigid,until:until)==nil
        }
        for following:Float in [0,0.48,1] {
            let camera=PipBusArt.rearView(.identity,following:following)
            for label in text {
                let side=unit(cross(label.top,label.f))*label.size.x*0.5
                let top=label.top*label.size.y*0.5
                for i:Float in [-1,0,1] {
                    for j:Float in [-1,0,1] {
                        let p=label.pos+i*side+j*top
                        let visible=through(camera.eye,p) && ahead(camera.eye,p,contents,until:0.992)==nil
                        try require(visible,"\(label.text) is masked at \(following), \(i)/\(j)")
                    }
                }
            }
            // The capture must see the actual hat and head, above the sign.
            guard let mannequin=finished.frame.lady else {throw GameError.message("Rear seats lost the mannequin")}
            let fit=PipMarchArt.ladyPose(finished.frame.ladySit,compact:true)
            for h:Float in [0.613,0.712] {
                let target=mannequin.applied(to:fit.chest).at(V3(0,h,0.105))
                try require(through(camera.eye,target),"lady's face or rain hat is masked at \(following)")
            }
            face.reset()
            let actor=finished.frame
            face.pose(loveday,actor.feet.scaled(V3(repeating:PipMarch.height)),actor.phase,actor.pace,0,ArtPaint(),duration,
                      actor.glance,nil,nil,false,nil,.loveday,63,true,6,actor.sit,palms:(actor.leftHand,actor.rightHand))
            let head=face.v.filter{ $0.pos.y>1.85 && abs($0.pos.x-actor.feet.p.x)<0.11 && $0.pos.z < actor.feet.p.z-0.01}
            try require(head.count>20 && head.contains{through(camera.eye,$0.pos)},
                        "no visible Loveday head at \(following)")
        }
        // Tow/road pitch and roll apply once to the tableaux and camera.
        let skew=Basis(V3(12,0.4,68),0.32,-0.07,0.048)
        let driving=boarding(duration,true,skew).frame
        try require(distance(skew.localPoint(driving.board.p),finished.frame.board.p)<0.00002 &&
                    distance(skew.localPoint(driving.lady!.p),finished.frame.lady!.p)<0.00002,
                    "the rear tableau slides during departure")
        // The real support bars may reach the raised engine deck.
        for triangle in contents where triangle.hi.z < -3.46 {
            try require(bodyIndex.hits(triangle,{ p,_ in abs(p.y-0.780)<0.005 }).isEmpty,
                        "final title or brackets protrude through the rear frame")
        }
        print(String(format:"PASS • rear Wren pane • %d title rays, lady and Loveday, %.0fmm roof clearance, %.0fmm max board step",
                     54,headroom*1000,maxStep*1000))
    }
}
