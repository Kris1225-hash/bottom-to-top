import Foundation
import simd

extension Assemblies {
    static func boxSeat(_ c:Catalog)throws {
        func check(_ value:Bool,_ message:String)throws {
            if !value {throw GameError.message(message)}
        }
        let stock=BodySkin.fleet[Vehicle.taxi.rawValue]
        guard let stock,let parts=stock.boxRear else {throw GameError.message("No close taxi rear skin")}
        func area(_ part:ArtPart)->Float {
            part.pieces.reduce(0){$0+$1.faces.reduce(0){$0+BodySkin.area($1)}}
        }
        let lost=area(stock.body)-area(parts.body)-area(parts.door)
        let glassError=abs(area(stock.glass)-area(parts.glass)-area(parts.pane))
        print("Cab aft leaf",area(parts.door),"window",area(parts.pane),"interior deck removed",lost)
        try check(area(parts.door)>0.43 && area(parts.pane)>0.22 && glassError<0.0002 &&
                  lost>0.25 && lost<2.2,"Rear door partition misses glass or cuts outside the interior deck")

        func distanceToFirstHit(_ mesh:Mesh,_ eye:V3,_ direction:V3,_ maxDistance:Float)->Float {
            var depth=maxDistance
            for i in stride(from:0,to:mesh.v.count,by:3) {
                let a=mesh.v[i].pos,b=mesh.v[i+1].pos,c=mesh.v[i+2].pos
                let e=b-a,f=c-a,h=cross(direction,f),d=dot(e,h)
                if abs(d)<0.000001 {continue}
                let s=eye-a,u=dot(s,h)/d
                if u<0 || u>1 {continue}
                let q=cross(s,e),v=dot(direction,q)/d
                if v<0 || u+v>1 {continue}
                let hit=dot(f,q)/d
                if hit>0.0001 && hit<depth {depth=hit}
            }
            return depth
        }

        let root=Chassis.frame(c,Platers.parked,pi,.taxi,true)
        let shell=Chassis(root,.zero,0,0).shell
        let solid=Mesh(20000),glass=Mesh(3500)
        let tint=0xb92128
        var run=Run(c)
        run.job=ActiveJob(id:Platers.job,time:75)
        run.job?.boxOffice=BoxRun(prior:HallDiary(),stage:.pages,front:true)
        var wear=PanelWear()
        wear.record(17,from:V2(-1,-0.3))
        func build(_ damage:PanelWear?=nil,_ id:Int=Platers.cabID) {
            solid.reset();glass.reset()
            let cab=CarTrim(stock,glass,run,nil,false,false,id)
            solid.motor(.taxi,tint,root,number:id,cab:cab,wear:damage)
        }
        run.job?.boxOffice?.seatTurn=0.70
        build(nil,Platers.cabID+30)
        let stockCount=solid.count+glass.count
        let job=run.job
        run.job=nil
        build()
        let baseline=solid.count+glass.count
        try check(baseline>stockCount,"Missing ticket sign on the marked cab")
        run.job=job
        run.job?.boxOffice?.stage = .hall
        run.job?.boxOffice?.age=0.726
        build()
        try check(solid.count+glass.count==baseline,"The marked taxi kept its open saloon")
        build(nil,Platers.cabID+30)
        try check(solid.count+glass.count==stockCount,"An ordinary taxi acquired the job fittings")
        run.job?.boxOffice?.stage = .pages

        run.job?.boxOffice?.age=0
        var maxExtra=0
        for i in 0...42 {
            let t=Float(i)/60
            run.job?.boxOffice?.seatTurn=t
            guard let pose=BoxSeat.pose(run.boxOffice) else {throw GameError.message("Pages has no door pose")}
            if i<3 {try check(pose.lamp==0,"Cab lit before the door opens")}
            if i>=6 {try check(pose.lamp==1,"Courtesy light absent while the door is open")}
            let leaf=BoxSeat.doorFrame(shell,pose.door),pad=BoxSeat.cushionFrame(shell,pose.seat)
            try check(distance(leaf.at(BoxSeat.hinge),shell.at(BoxSeat.hinge))<0.003 &&
                      distance(pad.at(BoxSeat.benchHinge),shell.at(BoxSeat.benchHinge))<0.003,
                      "Rear door or cushion hinge drifts off its spindle")
            build()
            maxExtra=max(maxExtra,(solid.count+glass.count-baseline)/3)
            let view=BoxSeat.view(shell,pose)
            let first=distanceToFirstHit(solid,view.eye,view.forward,3)
            try check(first>0.12,"Cab camera's centre ray clips the near plane during the swing")
        }
        print("Cab scene additional triangles:",maxExtra)
        try check(maxExtra<630,"Rear seat scene exceeds 630 additional triangles")
        run.job?.boxOffice?.seatTurn=0.70
        let opened=BoxSeat.pose(run.boxOffice)!
        let view=BoxSeat.view(shell,opened)
        for damage in [nil,wear] as [PanelWear?] {
            build(damage)
            let from=shell.at(BoxSeat.courtesy),to=shell.at(BoxSeat.paper+V3(0,0.033,0))
            let span=distance(to,from)
            try check(distanceToFirstHit(solid,from,unit(to-from),span)>=span-0.025,"Raised seat shadows the register")
            var visible=0
            for x:Float in [-0.094,0,0.094] {for z:Float in [-0.053,0,0.053] {
                let q=shell.at(BoxSeat.paper+V3(x,0.047,z))
                let distance=length(q-view.eye)
                guard let screen=view.project(q),abs(screen.x)<0.78 && abs(screen.y)<0.84 else {
                    throw GameError.message("Docket is outside the close-camera composition")
                }
                let hit=distanceToFirstHit(solid,view.eye,unit(q-view.eye),distance)
                if hit>=distance-0.027 {visible+=1}
                else {print("  paper point occluded",x,z,"depth",hit,"target",distance)}
            }}
            print("Cab visible docket points",visible,"of 9; damaged:",damage != nil)
            try check(visible>=7,"Fixed cab, door or cushion obscures the docket")
        }
        run.job?.boxOffice?.page=2
        run.job?.boxOffice?.age=0.001
        try check(BoxSeat.pose(run.boxOffice)?.seat==opened.seat,"Page turn restarts the cushion motion")
        run.job?.boxOffice?.stage = .hall
        run.job?.boxOffice?.age=0.20
        try check(BoxSeat.pose(run.boxOffice)?.seat ?? opened.seat < opened.seat,"Cushion does not lower on closing")
        run.job?.boxOffice?.age=0.701
        try check(BoxSeat.pose(run.boxOffice)==nil,"Rear cut stays active outside the close transition")
        print("PASS • rear-leaf area, rigid pivots, damaged shell, close camera, reset isolation; \(maxExtra) additional triangles")
    }
}
