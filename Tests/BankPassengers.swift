import Foundation
import simd

enum BankPassengersCheck {
    static func run() throws {
        let assets=try ArtLibrary.bundled.get()
        let c=Catalog(Network()),root=Basis.identity
        let dt:Float=1/60
        let scratch=URL(fileURLWithPath:"Build/BankPassengers-"+UUID().uuidString,isDirectory:true)
        defer {try? FileManager.default.removeItem(at:scratch)}
        var failures=0
        func check(_ valid:Bool,_ text:String) {
            print(valid ? "PASS":"FAIL",text)
            if !valid {failures+=1}
        }
        func game(_ name:String)->Game {
            let g=Game(c,SaveBank(scratch.appendingPathComponent(name,isDirectory:true)))
            g.automatic=false
            return g
        }
        let off=game("normal")
        let quiet=BankPassengers(off,off.visible)
        check(quiet.win==nil && quiet.rider==nil && !quiet.cargo,"normal driving has no bank props")

        let body=Mesh(20000)
        let win=Pillion(17,1,win:true)
        let shape=DoorShape(.classic)
        let dynamic=Mesh(140000),panes=Mesh(18000)
        let h=shape.hip
        body.eyeForPortraits=V3(-3.0,1.45,1.4)
        win.draw(body,root,.classic,7.0)
        let near=body.v.map(\.pos)
        body.reset()
        win.draw(body,root,.classic,7.0,detail:1)
        let far=body.v.map(\.pos)
        check(near.count>far.count*2 && far.count<4500 && far.count>1800,
              "the cardigan and head have real near and far meshes (\(near.count/3)/\(far.count/3) triangles)")
        for (lod,verts) in [near,far].enumerated() {
            let low=verts.reduce(V3(repeating:10),simd_min),high=verts.reduce(V3(repeating:-10),simd_max)
            print("seated bounds",lod,low,high)
            check(low.x > -shape.x-0.025 && high.x < -0.06 && abs((low.x+high.x)*0.5+h.x)<0.17,
                  "seated Win occupies only the left cushion at lod \(lod)")
            check(low.y>shape.deck-0.048 && high.y<shape.roof+0.016 && high.y>shape.belt+0.25,
                  "boots, face, and crown inside footwell and roof at lod \(lod)")
        }
        let bodyDetail=assets["wincardy",0]!.triangles
        var animated=true,peak:Float=0
        for i in 0...80 {
            let progress=Float(i)/80
            let rider=Pillion(17,progress,win:true)
            peak=max(peak,rider.angle)
            body.reset()
            rider.draw(body,root,.classic,7.0)
            animated = animated && body.v.count>=bodyDetail*3 && body.v.allSatisfy { abs($0.pos).max()<2.65 }
        }
        check(animated && peak>0.7 && win.angle==0,"all 81 transfer frames have finite complete poses and a closing door")

        let solid=Mesh(40000),glass=Mesh(12000)
        let state=off.state
        let van=BodySkin.pennyVan!
        let stock=BodySkin.fleet[Vehicle.van.rawValue]!
        let classic=BodySkin.fleet[Vehicle.classic.rawValue]!
        let entrance=CarTrim(classic,glass,state,nil,true,true,PennyBank.car,win:Pillion(17,0.39,win:true))
        check(dot(entrance.door(root,-1).z,root.z)<0.84 && entrance.door(root,1).z==root.z,
              "Win's transfer articulates the nearside door only")
        let lift=Pillion(5,1)
        body.reset();lift.draw(body,root,.classic,7.0)
        let normalLift=assets["walker1",0]!
        let originalLimbs=normalLift.parts.filter{$0.name != "head"}.flatMap(\.pieces).reduce(0){$0+$1.faces.count}
        check(lift.walker=="walker1" && body.count>3*originalLimbs && lift.angle==0,
              "the independent ordinary lift rig still draws (\(body.count/3) triangles)")
        func mesh(_ cut:BodySkin,_ payload:Bool,_ wear:PanelWear?=nil)->([V3],[V3]) {
            solid.reset();glass.reset()
            let cab=CarTrim(cut,glass,state,nil,false,false,PennyBank.van,win:nil,pennyLoad:payload,detail:0)
            solid.motor(.van,0xcebf8f,root,cab:cab,wear:wear)
            return (solid.v.map(\.pos),glass.v.map(\.pos))
        }
        let original=mesh(stock,false)
        let loaded=mesh(van,true)
        let bent=mesh(van,true,PanelWear(backL:46,backR:29))
        body.reset();body.pennyCargo(root,0)
        let load=body.v.map(\.pos)
        check(load.count>9000 && load.allSatisfy{abs($0.x)<0.95 && $0.y>0.55 && $0.y<2.10 && $0.z > -2.54 && $0.z < 0.06},
              "both strapped stacks and bags sit wholly in the load bay (\(load.count/3) triangles)")
        body.reset();body.pennyCargo(root,1)
        check(body.count<2800 && body.count>1800,"the distant cargo has a separate low-detail mesh")
        check(original.1.count==loaded.1.count && original.0.count<loaded.0.count,
              "fresh cargo keeps the authored panes and adds three-dimensional load geometry")

        func first(_ from:V3,_ towards:V3,_ mesh:[V3])->Float {
            let aim=unit(towards-from)
            var near=Float.infinity
            for i in stride(from:0,to:mesh.count,by:3) {
                let a=mesh[i],ab=mesh[i+1]-a,ac=mesh[i+2]-a
                let orth=cross(aim,ac),det=dot(ab,orth)
                if abs(det)<0.000001 {continue}
                let p=from-a,u=dot(p,orth)/det
                if u<0 || u>1 {continue}
                let ortho=cross(p,ab),v=dot(aim,ortho)/det
                if v<0 || u+v>1 {continue}
                let hit=dot(ac,ortho)/det
                if hit>0.0001 {near=min(near,hit)}
            }
            return near
        }

        for sign:Float in [-1,1] {
            let eye=V3(sign*0.69,2.28,-5.1)
            var open=0,damage=0
            for j in 0..<7 {
                for i in 0..<9 {
                    let aim=V3(sign*(0.197+Float(i)*0.060),1.692+Float(j)*0.047,-2.666)
                    let old=first(eye,aim,original.0)
                    let glassHit=first(eye,aim,loaded.1)
                    let new=first(eye,aim,loaded.0)
                    let damaged=first(eye,aim,bent.0)
                    let sacks=first(eye,aim,load)
                    if old+0.09<sacks && glassHit+0.05<sacks && abs(sacks-new)<0.002 {open+=1}
                    if glassHit+0.05<sacks && abs(sacks-damaged)<0.002 {damage+=1}
                }
            }
            print("window rays",sign,open,damage)
            check(open>5 && damage>5,"actual cargo visible through the \(sign<0 ? "left":"right") rear pane before and after damage")
        }

        for v in OpeRide.Version.allCases {
            let g=game(v.rawValue),ride=try OpeRide(g,v)
            var states=Set<String>(),seenCargo=false,exterior=false
            while !ride.finished && ride.issue==nil && ride.frames<58000 {
                g.step(dt,ride.tick(g,dt))
                guard let phase=g.state.penny?.stage,phase.rawValue>=OpeStage.escape.rawValue else {continue}
                let art=BankPassengers(g,g.visible)
                seenCargo = seenCargo || art.cargo
                if !exterior && v == .sideKestrel && phase == .driving && art.rider?.progress==1 &&
                    distance(g.state.pos,PennyBank.centre)>145 {
                    exterior=true
                    let car=g.state.car!,job=g.state.job
                    let base=Chassis.frame(c,car.p,car.yaw,car.model,true)
                    for range:Float in [3.6,28] {
                        let eye=base.at(V3(-0.82*range,1.47,0.57*range))
                        let view=Viewpoint(eye:eye,target:base.at(V3(-0.4,1.0,-0.45)),fov:0.72)
                        func loadFrame()->Int {
                            var frame=FrameUniforms(g,view,Quality.all[0],1.77)
                            panes.reset()
                            dynamic.animated(g,view,&frame,panes)
                            return dynamic.count
                        }
                        let with=loadFrame()
                        g.state.job=nil
                        let without=loadFrame()
                        g.state.job=job
                        let delta=with-without
                        check(delta==(range<10 ? near.count:far.count) && panes.count>100,
                              "the actual exterior submits Win once at \(range) m (+\(delta/3) triangles)")
                    }
                }
                if !exterior && v == .frontVan && phase == .driving &&
                    distance(g.state.pos,PennyBank.centre)>145 {
                    exterior=true
                    let car=g.state.car!,job=g.state.job
                    let base=Chassis.frame(c,car.p,car.yaw,car.model,true)
                    let eye=base.at(V3(-0.69,2.28,-5.1))
                    let view=Viewpoint(eye:eye,target:base.at(V3(-0.38,1.76,-2.66)),fov:0.65)
                    var frame=FrameUniforms(g,view,Quality.all[0],1.77)
                    panes.reset()
                    dynamic.animated(g,view,&frame,panes)
                    let loadedCount=dynamic.count,glassCount=panes.count
                    g.state.job=nil
                    panes.reset()
                    dynamic.animated(g,view,&frame,panes)
                    g.state.job=job
                    check(loadedCount-dynamic.count>=load.count && glassCount==panes.count,
                          "the actual rear exterior submits the real load behind the authored panes")
                }
                switch art.win {
                case .outside where phase == .yard: states.insert("yard")
                case .outside where phase == .ending || phase == .delivery: states.insert("verge")
                case let .car(pose) where phase == .driving:
                    states.insert(pose.progress==1 ? "ride":"board")
                case .car where phase == .delivery: states.insert("alight")
                case .crossing where phase == .ending: states.insert("gate")
                default:break
                }
            }
            print(v.rawValue,states.sorted(),ride.issue ?? "")
            check(ride.finished && seenCargo && exterior && g.state.escapes==1,"actual \(v.rawValue) delivery still completes")
            let final=BankPassengers(g,g.visible)
            check(final.win==nil && !final.cargo,"no rider or load remains after \(v.rawValue) completes")
            if v == .sideKestrel {
                check(exterior && Set(["yard","board","ride","alight","verge","gate"]).isSubset(of:states),
                      "Win boards, rides, steps out, walks to the verge and joins the crossing")
            } else {
                check(states.isDisjoint(with:["board","ride","alight","verge","gate"]),
                      "the Parcel branch leaves Win in the yard")
            }
        }
        if failures>0 {exit(1)}
    }
}
