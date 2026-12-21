import Foundation
import simd

extension Assemblies {
    static func cockpit(_ catalog:Catalog)throws {
        let book=try ArtLibrary.bundled.get()
        let game=Game(catalog,SaveBank(URL(fileURLWithPath:"Build/TestSaves/Seat")))
        game.automatic=false;game.fresh();game.automatic=false
        let mesh=Mesh(36000)
        func check(_ ok:Bool,_ reason:String)throws {
            if !ok {throw GameError.message("Right-hand drive • "+reason)}
        }
        let models=Set(Vehicle.allCases.map{$0.cabin})
        try check(models.count==5,"missing interior variant")
        for name in models {
            let m=try require(book[name,0],"Missing "+name)
            try check(m.parts.count==2 && m.triangles<=5800,"budget or joint count for "+name)
            let rim=m[joint:"wheel"]
            try check(distance(rim.pivot,DrivingSeat.wheel)<0.0001,"wrong pivot")
            let r=rim.pieces.flatMap{$0.faces}.map{length(V2($0.a.x,$0.a.y))}.max() ?? 0
            try check(r>0.18 && r<0.197,"rim diameter for "+name)
        }
        let glove=try require(book["grip",0],"Blender driving glove")
        try check(glove.parts.count==1 && glove.triangles<2400,"glove rig or triangle budget")
        for i in 0...120 {
            let fraction=Float(i)/120
            let theta=DrivingSeat.start+DrivingSeat.sweep*(0.5-0.5*cos(tau*fraction))
            let steer = -1+fraction*2
            let t=DrivingSeat.wheelBasis(steer)
            for side:Float in [-1,1] {
                let pose=DrivingArm(side,steer)
                let rel=pose.grip.p-t.p
                try check(abs(length(rel)-0.172)<0.0001 && abs(dot(rel,t.z))<0.00001,"palm left rim")
                try check(abs(length(pose.shoulder-pose.elbow)-DrivingArm.upper)<0.0001,"upper arm stretching")
                try check(abs(length(pose.wrist-pose.elbow)-DrivingArm.lower)<0.0001,"forearm stretching")
                try check(pose.elbow.y<pose.shoulder.y,"inverted elbow")
            }
            try check(distance(t.p,DrivingSeat.wheel)<0.0001 && abs(dot(t.y,t.x))<0.0001,"wheel slips on column")
            for hub in DrivingSeat.hubs {
                let a=DrivingSeat.arm(hub,theta,0.112),b=DrivingSeat.arm(hub,theta,0.61)
                let error=dot(b-DrivingSeat.screenBase,V3(0,0.6,0.8))
                try check(abs(error)<0.0001 && abs(distance(a,b)-0.498)<0.0001,"blade left glass")
            }
        }
        try check(MemoryLayout<Glass>.stride==7*16,"dashboard Metal layout")
        let dry=Glass(nil,16/9,40)
        try check(dry.horizontal.w==0,"glass on exterior camera")
        var poses=0
        for vehicle in Vehicle.allCases {
            let model=try require(book[vehicle.cabin,0],vehicle.name)
            let road=game.world.place("glen",116,-2)
            var car=game.state.parked[0]
            car.model=vehicle;car.p=road.p;car.yaw=yawOf(road.f)
            game.enter(car);game.state.wet=0.8;game.state.precipitation=nil
            var seen=Set<Int>()
            var last:Float=0
            var prev=0
            for mphIndex in 0...100 {
                game.state.speed=Float(mphIndex)/100*vehicle.maxSpeed
                let motor=MotorReading(game.state)
                try check(motor.firing>20 && motor.firing<410,"engine frequency")
                try check(motor.rpm<=motor.limit && motor.rpm>=640,"tach needle")
                if motor.selection>prev && prev>0 {try check(motor.rpm<last,"no rev drop at shift")}
                last=motor.rpm;prev=motor.selection
                seen.insert(motor.selection)
            }
            try check(seen==Set(0...6),"missing gears")
            game.state.speed = -1.7
            try check(MotorReading(game.state).indicator=="R","reverse")
            game.state.speed=19.8
            for i in 0..<9 {
                let a=Float(i-4)/4
                game.state.steer=a;game.state.clock=Float(i)*0.176
                game.lean=a*0.08;game.pitch=0.04
                let seat=DrivingSeat(game,vehicle,a*0.62,a*0.19)
                let camera=seat.windshield
                try check(seat.active && dot(camera.forward,seat.rear.forward)<(-0.63),"misaligned rear")
                try check(dot(camera.horizontal,seat.shell.rotate(seat.local.horizontal))>0.9997,"camera roll mismatch")
                try check(seat.model.eye.x>0 && seat.model.eye.y<vehicle.height,"seat outside vehicle")
                mesh.driverCabin(seat,game.visible,model)
                try check(mesh.labels.count==(vehicle == .wren ? 22:25) && mesh.v.filter{$0.mat==Paint.mirror.rawValue}.count==72,"missing dials or mirror")
                try check(mesh.v.allSatisfy{length_squared($0.pos)<16},"world offsets in local geometry")
                poses+=1
            }
        }
        try cabinSound()
        print("PASS • \(poses) right-hand driving poses • 5 wheel pivots • 242 grip and blade poses • matched local and road cameras")
    }
}

extension Assemblies {
    static func cabinSound()throws {
        let synth=Synth()
        var m=Mix()
        m.cabin=1;m.engine=0;m.wind=0;m.rain=1
        var energy=V2.zero,peak:Float=0
        var sample=0
        var blade=[V2]()
        // Exercise 3 cycles with actual 60 Hz control and 48 kHz synthesis.
        for i in 0..<288 {
            let t=Float(i)/60/DrivingSeat.period
            m.sweep=t-floor(t)
            synth.set(m)
            var frame=V2.zero
            for _ in 0..<800 {
                let s=synth.sample()
                peak=max(peak,abs(s).max())
                frame+=s*s
                sample+=1
            }
            blade.append(V2(sqrt(frame.x/800),sqrt(frame.y/800)))
            energy+=frame
        }
        let level=V2(sqrt(energy.x/Float(sample)),sqrt(energy.y/Float(sample)))
        let p1=blade[21],p2=blade[68],quiet=blade[45]
        guard peak<0.25 && level.min()>0.007 && level.max()<0.04 && p1.x<p1.y && p2.x>p2.y && quiet.max()<p1.max()*0.67 else {
            throw GameError.message("Wiper level or stereo motion • \(peak) • \(level) • \(p1) / \(p2) at turnaround \(quiet)")
        }
        m.cabin=0;m.rain=0
        synth.set(m)
        for _ in 0..<24000 {_=synth.sample()}
        guard synth.sample() == .zero else {throw GameError.message("Wiper still sounding on exit")}
        print("PASS • \(sample) cabin stereo samples • \(level) RMS • wiper reversed pan and stopped on exit")
    }
}
