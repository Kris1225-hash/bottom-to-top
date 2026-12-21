import Foundation
import simd

extension Assemblies {
    static func transfer(_ c:Catalog)throws {
        var poses=0,walks=0,taps=0,contacts=0
        var smallest=Float.infinity,closest=Float.infinity,fast:Float=0,above:Float=0
        var info="",whereFast="",nearest="",tall=""
        let mesh=Mesh(6200)
        for east in [false,true] {
            var trip=BusShift(east:east)
            for k in trip.route.indices {
                trip.index=k
                let stop=c.steel.stops[trip.stop]
                let shell=Chassis.frame(c,stop.dock,stop.yaw,.wren,true)
                let end=trip.final ? trip.lastBoard+0.9:trip.duration+0.01
                let count=trip.aboard+trip.waiting
                var last=[RiderPose?](repeating:nil,count:count)
                for step in 0...Int(end*60) {
                    let age=Float(step)/60
                    trip.walk=trip.final && age>=trip.duration ? age:nil
                    trip.dwell=trip.walk==nil ? min(age,trip.duration):nil
                    var points=[V3]()
                    for i in 0..<count {
                        let pose=try require(trip.rider(i,c,shell),"Passenger missing")
                        let p=pose.feet.p,local=shell.localPoint(p)
                        let seated=pose.sit>0.98
                        if let prev=last[i] {
                            let delta=distance(prev.feet.p,p)
                            if delta>fast {fast=delta;whereFast="\(stop.title) rider \(i) age \(age)"}
                        }
                        last[i]=pose
                        for (j,q) in points.enumerated() {
                            let gap=distance(p,q)
                            if gap<smallest {smallest=gap;info="\(stop.title) riders \(i) and \(j) age \(age)"}
                        }
                        points.append(p)
                        poses+=1
                        if pose.tap>0.95 {taps+=1}
                        if seated {continue}
                        if local.x > -1.3 && local.x<1.15 && abs(local.z)<3.64 && !pose.train {
                            let pole=distance(xz(local),V2(-0.52,1.95))-0.02
                            let reader=distance(xz(local),xz(WrenCab.reader))-0.11
                            if min(pole,reader)<closest {
                                closest=min(pole,reader);nearest="\(stop.title) rider \(i) age \(age) local \(local)"
                            }
                            if step%4==0 && abs(local.z)>1.2 {
                                let base=Basis(local,yawOf(xz(shell.localPoint(p+pose.feet.z)-local)))
                                mesh.reset()
                                mesh.human(local,0,pose.phase,pose.pace,BusShift.coats[i],trip.scale(i),deck:base,
                                           seated:pose.sit>0,busSeat:BusShift.seats[i],sit:pose.sit,tap:pose.tap)
                                let top=mesh.v.reduce(Float(0)){max($0,$1.pos.y)}
                                if top>above {above=top;tall="\(stop.title) rider \(i) age \(age) local \(local)"}
                            }
                        } else if !pose.train && p.z<SteelEnd.platform-0.36 {
                            if !c.clearForFoot(xz(p),0.245) {
                                if contacts<3 {print("Contact",stop.title,i,age,p)}
                                contacts+=1
                            }
                            walks+=1
                        }
                    }
                }
                trip.dwell=nil;trip.walk=nil
            }
        }
        print("Passenger positions",poses,"walks",walks,"card taps",taps,"contacts",contacts)
        print("Rider separation",smallest,info,"furthest tick",fast,whereFast)
        print("Head height",above,tall,"closest to reader or bell pole",closest,nearest)
        guard closest>0.206,smallest>0.42,fast<0.117,contacts==0,taps>88,above<2.50 else {
            throw GameError.message("Passenger path clearance")
        }
    }
}
