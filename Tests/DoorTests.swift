import Foundation
import simd

extension Assemblies {
    static func hinges(_ c:Catalog)throws {
        var turns=0,walks=0,samples=0
        var minGap:Float=100
        let book=try ArtLibrary.bundled.get()
        let body=try require(book["courier",0],"driving courier")
        let human=Mesh(6000),glass=Mesh(900)
        var test=Run(c)
        let base=Basis(V3(1.22,0.04,12.57),0.735,0.15,-0.138)
        for car in Vehicle.allCases {
            if car == .cairn && book[car.asset,0] == nil {continue}
            let skin=try require(BodySkin.fleet[car.rawValue],car.name+" door skin")
            let d=skin.shape
            for name in ["seat_","panel_"] {
                let trim=try require(book[name+d.trim,0],car.name+" furniture")
                guard trim.triangles<=520,trim.parts.count==1 else {
                    throw GameError.message(car.name+" trim exceeds budget")
                }
            }
            let area=abs(skin.originalArea-skin.area-skin.cutArea)
            func total(_ part:ArtPart)->Float {part.pieces.flatMap{$0.faces}.reduce(0){$0+BodySkin.area($1)}}
            let left=total(skin.left),rightPanel=total(skin.right),side=total(skin.upperR)
            print(String(format:"  %@ • skin %.5f m² • crown cut %.4f m² • partition error %.6f m² • left %.2f right %.2f side glass %.2f",car.name,skin.originalArea,skin.cutArea,area,left,rightPanel,side))
            let passengerDoor=car == .wren ? left==0 && total(skin.upperL)==0:left>0.275 && total(skin.upperL)>0.065
            guard area<0.001 && passengerDoor && rightPanel>0.275 && side>0.065 && total(skin.glass)>0.4 else {
                throw GameError.message(car.name+" panel coverage")
            }
            for sign:Float in [-1,1] {
                let street=Parked(id:0,p:V2(870.73,-345.91),yaw:2.24,model:car,color:car.paint)
                let f=dir(street.yaw),r=right(f)
                for z:Float in [-1,1] {
                    let near=car.length*0.5+0.41
                    let start=street.p+f*near*z+r*sign*0.32
                    let move=VehicleTransfer(street,start,0.35,true)
                    guard move.side==sign && move.walk.leg>0.734 && move.walk.seconds>0 && move.opening<move.shutting else {
                        throw GameError.message(car.name+" missing corner on long approach")
                    }
                    for i in 0...90 {
                        let p=move.walk.point(move.walk.total*Float(i)/90)
                        let world=street.p+r*p.x+f*p.y
                        let gap=street.box.distanceTo(world)
                        if gap<0.32 {throw GameError.message(car.name+" approach entered the body")}
                        minGap=min(minGap,gap)
                        walks+=1
                    }
                    let out=VehicleTransfer(street,start,0.35,false)
                    for i in 0...120 {
                        var a=move,b=out
                        a.age=move.duration*Float(i)/120
                        b.age=move.duration-a.age
                        guard abs(a.angle-b.angle)<0.00001 && abs(a.metres-b.metres)<0.00001,
                              (0...1.1281).contains(a.angle),
                              !a.walking || a.angle==0 else {
                            throw GameError.message(car.name+" walk and latch order")
                        }
                    }
                }
                let h=d.pivot(sign)
                let handle=V3(sign*d.x,d.belt-0.092,d.back+0.1)
                for n in 0...60 {
                    let a=Float(n)/60*1.128
                    let leaf=d.leaf(base,sign,a)
                    let hingeError=distance(leaf.at(h),base.at(h))
                    let distanceError=abs(distance(leaf.at(handle),base.at(h))-length(handle-h))
                    let gap=dot(leaf.at(handle)-base.at(handle),base.x)*sign
                    if car == .wren && sign<0 {
                        let r=WrenDoor.offset(true,a/1.128)
                        let l=WrenDoor.offset(false,a/1.128)
                        guard r.z == -l.z,r.x==l.x,r.z>=0,r.x<=0 else {throw GameError.message("Asymmetric slide")}
                    } else if !(hingeError<0.00001 && distanceError<0.00001 && gap>=(-0.00001) &&
                          (n != 60 || gap>d.swing*0.57) &&
                          (n != 0 || distance(leaf.at(handle),base.at(handle))<0.00001)) {
                        throw GameError.message(car.name+" hinge moved or opened inwards")
                    }
                    turns+=1
                    let origin=Parked(id:street.id,p:.zero,yaw:0,model:car,color:street.color)
                    let q=V2(sign*(d.x+0.56),d.back-0.12)
                    var move=VehicleTransfer(origin,q,-sign*0.6,true)
                    move.age=move.duration*Float(n)/60
                    test.car=origin;test.pos=origin.p;test.yaw=origin.yaw
                    let cab=CarTrim(skin,glass,test,move,true,true,street.id)
                    human.reset();glass.reset()
                    cab.assemble(human,Chassis(.identity,.zero,0,0),ArtPaint(paint:rgb(car.paint),car:true))
                    let person=human.v.suffix(body.triangles*3)
                    guard person.count==body.triangles*3,glass.count>0,
                          person.allSatisfy({length_squared($0.pos)<sq(5) && $0.pos.y > -0.106}) else {
                        throw GameError.message(car.name+" occupant outside rig on frame "+String(n))
                    }
                    if n==60 {
                        guard person.allSatisfy({abs($0.pos.x)<d.x+0.08 && $0.pos.y<d.roof+0.077}) else {
                            throw GameError.message(car.name+" seated driver protrudes")
                        }
                    }
                    samples+=1
                }
            }
        }
        print(String(format:"PASS • %d points along bumper paths • %.4f m minimum clearance • %d complete courier poses",walks,minGap,samples))
        print("PASS • \(turns) door poses • skin area, closure, both sides, rigid swing and window apertures")
    }
}

extension Assemblies {
    // Force both directions of travel at every stand, without moving the
    // meshes out of the way. A shoulder camera behind the roof fails this
    // check even if the camera point is outside the bus.
    static func busCamera(_ c:Catalog)throws {
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/BusCameraTest")))
        g.automatic=false;g.showIntro=0
        let depot=c.steel.depot
        let sites=[depot]+c.steel.stops
        var rays=0,poses=0,nearest:Float=99,edge:Float=0
        for (i,stop) in sites.enumerated() {
            var car=try require(c.vehicles.first{$0.model == .wren},"Missing camera bus")
            car.p=i==0 ? c.steel.bay:stop.dock
            car.yaw=stop.yaw
            let root=Chassis.frame(c,car.p,car.yaw,.wren,true)
            for side:Float in [-1,1] {
                let z:Float=side<0 ? 2.597:1.784
                let toe=car.p+stop.forward*z+stop.across*(side*(car.model.width*0.5+0.85))
                for level in 0...3 {for boarding in [true,false] {
                    let viewer=Camera()
                    viewer.cam=level
                    func mount(_ inBus:Bool) {
                        g.transfer=nil;g.state.parked=[]
                        if inBus {g.enter(car)}
                        else {g.state.car=nil;g.state.pos=toe;g.state.yaw=stop.yaw;g.state.parked=[car]}
                        viewer.recenter(g)
                    }
                    mount(!boarding)
                    _=viewer.update(g,1/60)
                    mount(boarding)
                    let move=VehicleTransfer(car,toe,stop.yaw,boarding)
                    let n=Int(ceil(move.duration*60))
                    for tick in 0..<n {
                        var pose=move
                        pose.age=Float(tick)/60
                        g.transfer=pose
                        let v=viewer.update(g,1/60),local=root.localPoint(v.eye)
                        poses+=1
                        guard v.fov>0.1,length(v.target-v.eye)>0.16 else {throw GameError.message("Degenerate boarding camera")}
                        if v.seat != nil {continue}
                        let sideGap=side*local.x-1.18
                        if abs(local.x)<1.24 && abs(local.z)<3.79 && local.y<3.232 {
                            throw GameError.message("Eye inside high roof at "+stop.title+" mode "+String(level)+" "+String(tick)+" "+String(describing:local))
                        }
                        guard pose.seated>=0.17 && pose.seated<=0.69 else {continue}
                        let sample=root.at(V3(side*1.202,1.37,side<0 ? 2.597:2.17))
                        let hit=try require(v.project(sample),"Step behind camera at "+stop.title)
                        let ndc=max(abs(hit.x),abs(hit.y))
                        guard sideGap>0.51 && ndc<0.9 else {
                            throw GameError.message("Sill hidden at "+stop.title+" mode "+String(level)+" "+String(tick)+" "+String(describing:local)+" "+String(ndc))
                        }
                        for step in 0...12 {
                            let q=lerp(v.eye,sample,Float(step)/12)
                            let list=c.walls[Tile(xz(q),32)] ?? []
                            if list.contains(where:{$0.screensCamera && $0.base+$0.maxHeight>q.y && $0.shape.distanceTo(xz(q))<0.037}) {
                                throw GameError.message("Obstructed bus camera at "+stop.title)
                            }
                        }
                        nearest=min(nearest,sideGap);edge=max(edge,ndc);rays+=1
                    }
                }}
            }
        }
        print("Wren sightlines •",poses,"poses •",rays,"clear views • side clearance",nearest,"m • frame limit",edge)
        guard rays>6700 else {throw GameError.message("Incomplete step coverage")}
    }
}
