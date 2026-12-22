import Foundation
import simd

enum CabJumpArtTests {
    static func run(_ c:Catalog)throws {
        func check(_ ok:Bool,_ why:String)throws {
            if !ok {throw GameError.message("V8 truck • "+why)}
        }
        let art=try ArtLibrary.bundled.get()
        let recovery=try require(art["recovery",0],"Vane body")
        let ramp=recovery[joint:"ramp"]
        try check(distance(ramp.pivot,V3(0,CabJump.bedHeight,CabJump.hinge))<0.001,"the skids attach to the packed deck hinge")
        let roof=recovery[joint:"body"].pieces.flatMap{$0.faces}.flatMap{[$0.a,$0.b,$0.c]}
            .filter{$0.z>CabJump.cabStart && abs($0.x)<1.3}.map(\.y).max() ?? 0
        try check(roof>2.55 && roof<CabJump.cabTop,"collision roof lies just above the real cab and rack")

        let far=CabJump.carrierFrame.moved(ramp.pivot,0,CabJump.rampPitch)
        let tip=far.at(V3(0,0,-CabJump.skidLength))
        try check(abs(tip.x-CabJump.at(0,CabJump.toe).x)<0.002 && abs(tip.y-CabJump.toeY)<0.002,
                  "deployed art reaches the same graded toe as the tyres")
        let mesh=Mesh(30000),glass=Mesh(3000)
        var state=Run(c);state.clock=2.41
        mesh.cabJumpTruck(CabJump.at(1,-14),state,true,glass)
        let vertices=mesh.v
        try check(vertices.count>3500 && vertices.count<25500 && !glass.v.isEmpty &&
                  mesh.labels.contains{$0.text=="BLACKBIRD"},
                  "recovery body, empty cabin glazing and Blackbird identity render together")
        let artTop=CabJump.surface(CabJump.crest,CabJump.toeY)
        var left=0,right=0
        for vertex in vertices {
            let p=CabJump.local(xz(vertex.pos))
            if abs(p.y-CabJump.crest)<0.004 && abs(vertex.pos.y-artTop)<0.016 &&
                abs(p.x)>0.39 && abs(p.x)<1.24 {
                if p.x<0 {left+=1}else{right+=1}
            }
        }
        try check(left>=3 && right>=3,
                  "both running surfaces share the launch solver's exact crest (\(left), \(right))")
        for side:Float in [-1,1] {
            let p=CabJump.at(side*1.72,-5)
            try check(length_squared(CabJump.footPush(p,0.37))<0.0001,"the rendered side barriers leave a human-sized gap")
        }

        let inCab=v3(CabJump.at(0,2.7),CabJump.hingeY+2.5)
        let aboveCab=v3(CabJump.at(0,4.2),CabJump.hingeY+5.6)
        let high=v3(CabJump.at(0,-10),CabJump.hingeY+5.6)
        try check(distance(CabJump.clipCamera(from:aboveCab,to:inCab),inCab)>0.45 &&
                  CabJump.clipCamera(from:aboveCab,to:high)==high,
                  "collision adjustment keeps the boom out of the truck but leaves altitude untouched")
        let game=Game(c,SaveBank(URL(fileURLWithPath:"Build/CabJumpArtFixture")))
        game.automatic=false
        let at=CabJump.at(0,3.2)
        game.enter(Parked(id:9797,p:at,yaw:CabJump.yaw,model:.cairn,color:CairnSix.factoryColour))
        let suspended=CabJump.Pose(y:CabJump.hingeY+4.9,pitch:0.237,roll:-0.058)
        var jump=CabJump(carID:9797)
        jump.phase = .airborne;jump.pose=suspended
        jump.flight=CabJump.Flight(launchSpeed:14.1,along:14.1,across:0.1,up:6.3)
        game.state.cabJump=jump
        let seat=DrivingSeat(game,.cairn,0,0)
        let frame=suspended.frame(at:at,yaw:CabJump.yaw)
        try check(distance(seat.shell.p,frame.p)<0.001 &&
                  dot(seat.shell.z,frame.z)>0.9999 && dot(seat.shell.y,frame.y)>0.9999,
                  "cockpit, paint and lamps follow the same height and both tilt axes")
        let camera=Camera()
        let chase=camera.update(game,1/60)
        try check(chase.eye.y>suspended.y+1.1 && chase.target.y>suspended.y+0.6,
                  "exterior chase camera follows the car over the roof")
        print("PASS • recovery pack, skid hinges, tread, glazing, pedestrian gaps, and airborne cockpit/chase cameras")
    }
}
