import Foundation
import simd

enum SkipperTests {
    private static func require(_ ok:Bool,_ reason:String)throws {
        if !ok {throw GameError.message("Skipper van • "+reason)}
    }

    static func run()throws {
        let library=try ArtLibrary.bundled.get()
        let apron=V2(460.1,998.3)
        var previous:V3?
        for frame in 0...240 {
            let p=apron+V2(Float(frame)/30,0)
            let original=v3(p-V2(8.6,0.3),SaleRoom.level+3.91)
            let eye=SaleRoom.apronView(p,original)
            try require(eye.x>=455.23 && eye.y>=original.y && length(xz(eye)-p)>4.74,
                        "camera clears the Loading 2 sign and van roof")
            if let previous {try require(distance(eye,previous)<0.046,"smooth exit from the apron")}
            previous=eye
        }
        let low=V3(453.96,SaleRoom.level+1.76,997.98)
        try require(SaleRoom.apronView(apron,low)==low,"ground-level reverse view through opening")
        for lod in 0...2 {
            guard let stock=library[Vehicle.van.asset,lod],let cut=Skipper.fleet[lod] else {
                throw GameError.message("Skipper van • no Parcel 83 LOD \(lod)")
            }
            try require(cut.originalArea-cut.keptArea>2 && cut.keptArea/cut.originalArea>0.72,"incomplete or excessive stock cut")
            let before=stock.parts.filter{$0.name != "body"}
            let after=cut.model.parts.filter{$0.name != "body"}
            try require(before.map(\.name)==after.map(\.name) && before.map(\.pivot)==after.map(\.pivot),
                        "stock wheel layout changed at LOD \(lod)")
            let points=[Float(-0.75),-0.51,-0.27,0,0.42,0.73]
            let heights=[Float(0.665),0.81,1.15,1.57,1.89,2.20,2.252]
            let body=stock[joint:"body"],prepared=cut.model[joint:"body"]
            let source=body.pieces.flatMap(\.faces)
            let clean=prepared.pieces.flatMap(\.faces)
            // A rearward probe alone cannot see a horizontal face
            // crossing the label. Intersect the entire swept rack volume.
            let channel:[V4]=[V4(1,0,0,0.617),V4(-1,0,0,0.617),
                              V4(0,1,0,-0.646),V4(0,-1,0,1.575),
                              V4(0,0,1,2.679),V4(0,0,-1,-0.99)]
            var trapped=[ArtFace](),discard=[ArtFace]()
            for face in clean {
                BodySkin.trim(face,channel,&trapped,&discard)
            }
            try require(trapped.isEmpty,"stock cap crosses the fish tub in LOD \(lod)")
            try require(crosses(V2(0.30,1.22),source),"fixture missed stock rear wall")
            for x in points {for y in heights {
                try require(!crosses(V2(x,y),clean),"stock rear wall remains at \(x), \(y) at LOD \(lod)")
            }}
        }
        print("PASS • all three stock rear apertures open • bumper and wheels retained")

        let toWorld=Skipper.parked
        try require(length(Skipper.tubFrame(toWorld,pull:0).p-V3(458.20,5.190,998.30))<0.0015,"bay tub at loading rest")
        try require(length(Skipper.tubFrame(toWorld,pull:1).p-V3(457.06,5.190,998.30))<0.0015,"bay tub extended")
        let deck=Skipper.deckFrame(toWorld,pull:1),tub=Skipper.tubFrame(toWorld,pull:1)
        try require(length(deck.at(V3(0,0,-Skipper.rackNoseDepth))-V3(456.37,5.190,998.30))<0.0015,
                    "pull-out rack nose at maximum extension")
        let tubeTail=tub.at(V3(0,0,0.50))
        try require(abs(distance(deck.p,tubeTail)-0.12)<0.0012 && dot(tub.z,toWorld.z)<(-0.9999),
                    "aft drain or 120 mm trailing room is wrong")

        for i in 0...180 {
            let pull=Float(i)/180
            let floor=Skipper.deckFrame(toWorld,pull:pull),load=Skipper.tubFrame(toWorld,pull:pull)
            try require(abs(dot(floor.p-load.p,toWorld.z)+0.62)<0.0013 && abs(floor.p.y-load.p.y)<0.0001,
                        "tub drifts relative to load tray")
            for side:Float in [-1,1] {
                let leaf=Skipper.rearDoor(toWorld,side:side,open:pull)
                let pivot=Skipper.hinge(side)
                try require(distance(leaf.at(pivot),toWorld.at(pivot))<0.0011,"door hinge translates")
                let corner=V3(side*0.012,1.30,-2.644)
                try require(abs(distance(leaf.at(corner),leaf.at(pivot))-distance(corner,pivot))<0.0012,
                            "rear door warps during opening")
            }
        }
        let art=Mesh(),glass=Mesh()
        let paint=ArtPaint(paint:rgb(Skipper.Livery.dace.color),car:true)
        let pose=Skipper.Pose(left:1,right:1,pull:1,paper:.bare)
        Skipper.draw(art,glass,.identity,pose,paint,detail:0,time:0,number:83)
        let open=(art.v+glass.v).map(\.pos)
        for x:Float in [-0.63,-0.29,0,0.39,0.63] {for y:Float in [0.655,0.82,1.23,1.68,2.22] {
            try require(!crosses(V2(x,y),vertices:open),"open load throat obstructed at \(x), \(y)")
        }}
        try require(art.v.contains {abs($0.pos.y-Skipper.floor)<0.0004 && $0.pos.z < -3.282 && abs($0.pos.x)<0.70},
                    "extended loading tray has no flat aft surface")
        let fullLeft=Skipper.rearDoor(.identity,side:-1,open:1)
        try require(glass.v.contains{distance($0.pos,fullLeft.at(V3(-0.157,1.666,-2.658)))<0.001},
                    "glass was left behind in the original aperture")
        art.reset();glass.reset()
        Skipper.draw(art,glass,.identity,Skipper.Pose(left:1,paper:.bare),paint,detail:0,time:0,number:83)
        let half=(art.v+glass.v).map(\.pos)
        try require(!crosses(V2(-0.49,1.2),vertices:half) &&
                    crosses(V2(0.49,1.2),vertices:half),"the two leaves do not open independently")
        print("PASS • 362 hinge positions • independent leaves and glazing • 1.24 m tub and 1.14 m tray travel")

        for m in stride(from:Float(0),through:1_250,by:0.25) {
            let earlier=Skipper.Paper.driving(m)
            let later=Skipper.Paper.driving(m+0.25)
            try require(earlier.left>=1 && later.left<=earlier.left,"road cue reattaches or tears the final strip")
        }
        var lastCount=Int.max
        for released in 0...12 {
            art.reset()
            Skipper.draw(art,nil,.identity,Skipper.Pose(paper:.init(removed:released)),paint,detail:0,time:2,number:83)
            let crepe=art.v.filter{isPaper($0)}
            if released==0 {
                try require(inkVertices(art).isEmpty,"name visible before the first release")
                try require(crepe.allSatisfy{$0.pos.x*Float($0.normal.x)>0},"kraft normals face into the body")
            }
            if released>0 {
                try require(crepe.count<lastCount,"release count did not remove the next strip")
            }
            if released==11 {
                try require(!crepe.isEmpty && crepe.allSatisfy{$0.pos.x<0},"final strip on wrong flank")
            }
            if released==12 {
                let ink=inkVertices(art)
                try require(crepe.isEmpty && ink.count>550,"final reveal still covered or incomplete")
                try require(ink.contains{$0.pos.x<0} && ink.contains{$0.pos.x>0},"ink only on one side")
            }
            lastCount=crepe.count
        }
        let flutter=Skipper.Pose(paper:.init(removed:6,tear:0.77),speed:25)
        art.reset()
        Skipper.draw(art,nil,.identity,flutter,paint,detail:0,time:2,number:83)
        let trail=art.v.filter{isPaper($0)}.map(\.pos)
        art.reset()
        Skipper.draw(art,nil,.identity,flutter,paint,detail:0,time:2.117,number:83)
        let next=art.v.filter{isPaper($0)}.map(\.pos)
        try require(trail.count==next.count && zip(trail,next).contains{distance($0.0,$0.1)>0.028},
                    "moving strip does not flutter")
        try require(trail.contains{$0.z < -2.54 && abs($0.x)>1.13},"tearing strip does not peel and trail aft")
        art.reset()
        Skipper.draw(art,nil,.identity,Skipper.Pose(paper:.bare,thumbprint:true),paint,detail:0,time:0,number:83)
        let printInk=art.v.filter{$0.tint.x==138 && $0.tint.y==140 && $0.tint.z==98}
        let mark=Skipper.thumbFrame(.identity).p
        let other=Skipper.thumbFrame(.identity,side:1).p
        try require(mark.z < -1.95 && other.z > -0.15,"side lettering reads in the wrong direction")
        try require(!printInk.isEmpty && printInk.allSatisfy{distance($0.pos,mark)<0.031 && $0.pos.x<0},
                    "thumbprint is missing or detached from the final R")
        print("PASS • twelve ordered strips and terminal passenger-side release • wet thumbprint and flutter")

        var bodyBudgets=[Int](),rivalBudgets=[Int]()
        let parked=Catalog(Network())
        let state=Run(parked)
        for lod in 0...2 {
            let finishing=Skipper.Pose(left:1,right:1,pull:1,paper:.bare,thumbprint:true)
            art.reset();glass.reset()
            let trim=lod==0 ? BodySkin.fleet[Vehicle.van.rawValue].map{
                CarTrim($0,glass,state,nil,false,false,83)
            }:nil
            art.motor(.van,0xffffff,.identity,detail:lod,steer:0.29,spin:4.3,stop:true,lights:true,
                      time:14,number:83,suspension:V2(0.061,0.067),cab:trim,skipper:finishing)
            try require(valid(art) && valid(glass) && art.count>1300,"art integration invalid at LOD \(lod)")
            bodyBudgets.append((art.count+glass.count)/3)
            art.reset();glass.reset()
            art.motor(.van,0xff0000,.identity,detail:lod,number:84,cab:trim,skipper:.rival)
            try require(valid(art) && inkVertices(art).count>100,"rival van or half-boat mark missing at LOD \(lod)")
            try require(art.v.contains{$0.mat==Paint.auto.rawValue && $0.tint.x>221 && $0.tint.y>212},
                        "rival cream white finish lost")
            rivalBudgets.append((art.count+glass.count)/3)
        }
        try require(bodyBudgets[0]<9600 && rivalBudgets[2]<1550,"LOD geometry budget exceeded")

        var damage=PanelWear()
        damage.backR=58;damage.frontL=40
        art.reset()
        art.motor(.van,0xffc000,.identity,wear:damage,skipper:pose)
        try require(inkVertices(art).count>550 && valid(art),"damaged hero van lost signs or produced bad normals")
        art.reset()
        art.motor(.van,0xffffff,.identity,wear:damage)
        try require(art.labels.contains{$0.text=="PARCEL 83"} &&
                    crosses(V2(-0.45,1.50),vertices:art.v.map(\.pos)),
                    "the stock van inherited the Skipper aperture from the damage cache")

        guard let front=BodySkin.fleet[Vehicle.van.rawValue] else {
            throw GameError.message("Skipper van • no shared Parcel cab")
        }
        let driver=CarTrim(front,glass,state,nil,true,true,83)
        var stepped=driver
        stepped.exam=0.72
        art.reset();glass.reset()
        art.motor(.van,0xffffff,.identity,detail:0,number:83,cab:stepped,skipper:pose)
        let withDriver=art.count
        art.reset();glass.reset()
        let closed=CarTrim(front,glass,state,nil,false,false,83)
        art.motor(.van,0xffffff,.identity,detail:0,number:83,cab:closed,skipper:pose)
        try require(withDriver>art.count && glass.v.count>12,"regular driver, front door or panes disappeared")

        let loops=220
        let start=DispatchTime.now().uptimeNanoseconds
        for i in 0..<loops {
            art.reset();glass.reset()
            Skipper.draw(art,glass,.identity,flutter,paint,detail:0,time:Float(i)/60,number:83)
        }
        let cost=Double(DispatchTime.now().uptimeNanoseconds-start)/Double(loops)/1000
        print(String(format:"PASS • motor and dent-cache isolation • open triangles %@ • rivals %@ • %.0f µs detail render add-on",
                     String(describing:bodyBudgets),String(describing:rivalBudgets),cost))
    }

    private static func isPaper(_ v:Vertex)->Bool {
        v.mat==Paint.matte.rawValue && abs(v.pos.x)>0.90 && v.pos.y>1.39 &&
            v.tint.x>109 && v.tint.x<210 && v.tint.y>80 && v.tint.y<175 && v.tint.z<135
    }

    private static func inkVertices(_ m:Mesh)->[Vertex] {
        m.v.filter{$0.mat==Paint.paint.rawValue && abs($0.pos.x)>0.90 && (1.42...2.15).contains($0.pos.y)}
    }

    private static func valid(_ m:Mesh)->Bool {
        m.count.isMultiple(of:3) && m.v.allSatisfy{$0.pos.x.isFinite && $0.pos.y.isFinite && $0.pos.z.isFinite}
    }

    private static func crosses(_ p:V2,_ faces:[ArtFace])->Bool {
        faces.contains{rear(p,$0.a,$0.b,$0.c)}
    }

    private static func crosses(_ p:V2,vertices:[V3])->Bool {
        stride(from:0,to:vertices.count,by:3).contains {j in
            rear(p,vertices[j],vertices[j+1],vertices[j+2])
        }
    }

    private static func rear(_ p:V2,_ a:V3,_ b:V3,_ c:V3)->Bool {
        if min(a.z,b.z,c.z) > -2.552 {return false}
        let ab=V2(b.x-a.x,b.y-a.y),ac=V2(c.x-a.x,c.y-a.y),ap=p-V2(a.x,a.y)
        let det=cross2(ab,ac)
        guard abs(det)>0.000001 else {return false}
        let u=cross2(ap,ac)/det,v=cross2(ab,ap)/det
        return min(u,v)>=(-0.0001) && u+v<=1.0001 &&
            a.z+(b.z-a.z)*u+(c.z-a.z)*v < -2.552
    }
}
