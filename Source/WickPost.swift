import Foundation
import simd

/// The real Wick sign on the northbound A99. All poses are world-space.
enum WickPost {
    static let beforeTown:Float = -204
    static let plateSize=V2(1.90,0.80)
    static let letters=V2(1.297,0.438)
    static let letterY:Float=1
    static let signEdge:Float=3.25
    static let width:Float=3.44
    static let span:Float=20.7
    static let compareAt:Float=5.75
    static let readRadius:Float=1.30
    static let envelopeSize=V2(0.159,0.106)
    static let photoSize=V2(0.091,0.111)
    // On the square crop of the second exposure, +X points towards the
    // reader's left. The producer can supply a more exact measured anchor.
    static let imageLetters=V2(-0.0299,0.0048)

    struct Layout {
        let road:Road
        let station:Float
        let face,parked,compare,mail,clip:Basis
        let entry,exit,door:V3
        let photoWalk,mailWalk:[V3]
        let apron:[Forecourt]
        let reservations,postFeet:[OBB]
        let footHeights:[Float]
        let bounds:OBB
        var tile:Tile {Tile(xz(face.p))}
        var lettering:Basis {face.moved(V3(0,letterY,0.036))}
        var access:[V3] {[entry,parked.p,exit]}
        init?(_ catalog:Catalog) {
            let world=catalog.world
            guard world.nodes["wick"] != nil,world.nodes["lybster"] != nil else {return nil}
            let node=world.place("wick",Self.offset)
            let hit=world.nearest(node.p,onlyMain:true)
            guard hit.id>=0 else {return nil}
            let road=world.roads[hit.id]
            guard road.code=="A99",road.a=="lybster",road.b=="wick",hit.along>25,
                  hit.along+35<road.meters else {return nil}
            self.road=road;station=hit.along
            let edge=road.style.width*0.5,s=hit.along
            func position(_ along:Float,_ side:Float)->V2 {road.sample(s+along,offset:-(edge+side)).p}
            func top(_ p:V2,_ side:Float)->Float {grade(p.y)+0.095+road.surfaceLift-0.023*max(0,side)}
            func ground(_ p:V2)->V3 {v3(p,catalog.contactY(p))}
            func pathGround(_ p:V2)->V3 {v3(p,max(catalog.contactY(p),top(p,1.81)+0.015))}
            func paved(_ along:Float,_ side:Float)->V3 {
                let p=position(along,side)
                return v3(p,top(p,side))
            }
            let sign=position(0,signEdge),axis=road.sample(s).f
            let backwards=yawOf(-axis)
            let board=Basis(ground(sign),backwards-0.035)
            face=board
            let park=road.sample(s-8.6,offset:-(edge+1.81))
            let p0=paved(-9.92,1.81),p1=paved(-7.28,1.81)
            let pitch=atan2(p1.y-p0.y,2.64)
            parked=Basis(v3(park.p,top(park.p,1.81)),yawOf(park.f),pitch,0.023)
            entry=paved(-21.3,-edge+road.style.lane)
            exit=paved(2.8,-edge+road.style.lane)
            door=paved(-8.48,3.29)
            let a=face.at(V3(0.08,0,compareAt))
            let viewer=pathGround(xz(a))
            compare=Basis(viewer,yawOf(xz(face.p-viewer)))
            clip=face.moved(V3(-0.59,0.973,-0.093),pi,0,-0.075)
            let read=face.at(V3(-0.91,0,-0.81))
            let reader=pathGround(xz(read))
            mail=Basis(reader,yawOf(xz(clip.p-reader)))
            let rampIn=paved(-7.92,3.27)
            photoWalk=[door,rampIn,compare.p]
            let stepsToMail=[compare.p,ground(xz(face.at(V3(-1.194,0,2.38)))),
                             ground(xz(face.at(V3(-1.203,0,0.12)))),mail.p]
            mailWalk=stepsToMail
            bounds=OBB(position(-9.62,1.97),V2(5.72,span+4.3),yawOf(axis))
            postFeet=[-0.694 as Float,0.694].map{x in
                OBB(xz(board.at(V3(x,0,-0.108))),V2(0.21,0.22),backwards-0.035)
            }
            footHeights=[-0.694 as Float,0.694].map {x in
                let p=xz(board.at(V3(x,0,-0.108)))
                return min(catalog.contactY(p),catalog.groundMesh(p))-board.p.y
            }
            var paving=[Forecourt](),ward=[OBB]()
            // The A99 crown already sits above the natural shoulder here.
            // Taper the verge cut gradually, then feather its outer face.
            func breadth(_ t:Float)->Float {
                width*ease(-20.60,-13.4,t)*(1-ease(-4.8,0.10,t))
            }
            let steps=20
            for i in 0..<steps {
                let near = -20.60+span*Float(i)/Float(steps)
                let far = -20.60+span*Float(i+1)/Float(steps)
                let in0=breadth(near),in1=breadth(far)
                if max(in0,in1)<0.14 {continue}
                let shoulder0=max(0.06,in0),shoulder1=max(0.06,in1)
                let f=road.sample(s+(near+far)*0.5).f
                func corner(_ t:Float,_ across:Float,_ ramp:Bool)->V3 {
                    let p=position(t,across)
                    let y=ramp ? max(catalog.groundMesh(p)+0.017,top(p,across)-0.46):top(p,across)+0.011
                    return v3(p,y)
                }
                let a=corner(near,shoulder0,false),b=corner(far,shoulder1,false)
                let c=corner(far,0.024,false),d=corner(near,0.024,false)
                let w=max(shoulder0,shoulder1)-0.024
                paving.append(Forecourt(a:a,b:b,c:c,d:d,f:f,width:w,left:distance(xz(a),xz(b)),
                                        rightDepth:distance(xz(d),xz(c)),stone:0x7e7a70,
                                        capLeft:false,capRight:false,service:true))
                let rim0=corner(near,shoulder0+0.48,true),rim1=corner(far,shoulder1+0.48,true)
                paving.append(Forecourt(a:rim0,b:rim1,c:b,d:a,f:f,width:0.480,left:distance(xz(rim0),xz(rim1)),
                                        rightDepth:distance(xz(a),xz(b)),stone:0x79776a,
                                        capLeft:false,capRight:false,service:true))
                let half=(shoulder0+shoulder1)*0.25
                ward.append(OBB(position((near+far)*0.5,half+0.18),V2(2*half+0.80,far-near+0.30),yawOf(f)))
            }
            func pathSlabs(_ a:V3,_ b:V3,_ width:Float) {
                let walk=unit(xz(b-a)),across=right(walk)*(width*0.5)
                let length=distance(xz(a),xz(b)),pieces=max(1,Int(ceil(length/0.66)))
                for i in 0..<pieces {
                    let p=lerp(a,b,Float(i)/Float(pieces)),q=lerp(a,b,Float(i+1)/Float(pieces))
                    func footway(_ q:V3,_ side:Float)->V3 {
                        let edge=xz(q)+across*side
                        return v3(edge,max(top(edge,1.81)+0.015,q.y,catalog.groundMesh(edge)+0.013))
                    }
                    let a=footway(p,-1),b=footway(q,-1),c=footway(q,1),d=footway(p,1)
                    paving.append(Forecourt(a:a,b:b,c:c,d:d,f:walk,width:width,left:distance(xz(a),xz(b)),
                                            rightDepth:distance(xz(d),xz(c)),stone:0x8a8373,capLeft:false,capRight:false,
                                            service:true))
                }
                ward.append(OBB(xz((a+b)*0.5),V2(width+0.38,length+0.38),yawOf(walk)))
            }
            pathSlabs(rampIn,compare.p,1.08)
            let length=zip(stepsToMail,stepsToMail.dropFirst()).reduce(Float.zero){$0+distance(xz($1.0),xz($1.1))}
            var done:Float=0
            var prior=compare.p
            for (a,b) in zip(stepsToMail,stepsToMail.dropFirst()) {
                done+=distance(xz(b),xz(a))
                // Grade the short mail path all the way round the post so
                // it bridges smoothly off the cambered parking shoulder.
                let next=v3(xz(b),mix(compare.p.y,mail.p.y,sat(done/max(0.01,length))))
                pathSlabs(prior,next,1.03)
                prior=next
            }
            let corridor=OBB(xz((compare.p+face.p)*0.5),V2(2.66,compareAt+1.35),backwards-0.035)
            ward.append(corridor)
            ward.append(OBB(xz(mail.p),V2(1.10,1.53),backwards))
            reservations=ward
            apron=paving
        }
        private static let offset=WickPost.beforeTown
        var name:String {"Wick"}
        func ground(_ p:V2,_ catalog:Catalog)->Float {
            let deck=apron.lazy.compactMap{$0.height(at:p)}.max() ?? -.infinity
            return max(deck,catalog.contactY(p))
        }
    }
}

extension Catalog {
    /// Reserve before seeding. The caller owns the two post colliders.
    func installWickPostLayby(_ post:WickPost.Layout) {
        for shape in post.reservations {reserve(shape)}
        for slab in post.apron {
            let p=xz((slab.a+slab.c)*0.5)
            install(slab,Tile(p))
            setDetail(p)
        }
    }
}
