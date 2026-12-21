import Foundation
import simd

extension Assemblies {
    // Both the floating and the moored launch share this split. Check against
    // the original Blender vertices, including the distant Scilly coordinates.
    static func launchGlass(_ world:Network,_ assets:ArtLibrary)throws {
        let solid=Mesh(),glass=Mesh(),whole=Mesh()
        var poses=0
        for dock in world.landings {
            for turn:Float in [-1,0,1] {
                let pose=SeaPose(dock.boat,dock.yaw,33.7,0.6,abs(turn),turn).root
                for level in 0...2 {
                    guard let model=assets["pilotrib",level] else {throw GameError.message("Launch missing")}
                    solid.reset();glass.reset();whole.reset()
                    solid.launch(pose,turn,0xe55d29,level,glass)
                    whole.launch(pose,turn,0xe55d29,level,nil)
                    let clear=Paint.window.rawValue
                    let expected=level<2 ? 6:0
                    guard glass.count==expected,glass.v.allSatisfy({$0.mat==clear}),
                          !solid.v.contains(where:{$0.mat==clear}),
                          solid.count+glass.count==model.triangles*3,whole.count==model.triangles*3,
                          whole.v.filter({$0.mat==clear}).count==expected else {
                        throw GameError.message("Launch windscreen missing or duplicated at L\(level)")
                    }
                    var original=[V3]()
                    for part in model.parts {
                        let root=pose.moved(part.pivot)
                        for piece in part.pieces where piece.material == .window {
                            for face in piece.faces {
                                original.append(contentsOf:[root.at(face.a),root.at(face.b),root.at(face.c)])
                            }
                        }
                    }
                    guard original==glass.v.map(\.pos) else {throw GameError.message("Pane detached from the console")}
                    poses+=1
                }
            }
        }
        guard poses>=27 else {throw GameError.message("Missing a launch berth")}
        print("PASS • \(poses) helm poses • windscreen follows the hull and stays out of the opaque mesh")
    }

    static func airfreight(_ c:Catalog)throws {
        let book=try ArtLibrary.bundled.get()
        try launchGlass(c.world,book)
        var levels=0
        let limits:[String:[Int]]=["glasshouse":[3200,680,140],"paperwhites":[2300,400],"postplane":[5500,1100,230],
            "cordyline":[1180,310,86],"agapanthus":[440,94],"harakeke":[260,64],
            "watchhouse":[5200,1250,260],"perch":[1600,394,86],"pontoon":[2200,490,92],
            "listening_post":[3400,670],"listener":[1520,330],"cargo_hatch":[3100,680,116],"pilotrib":[4200,960,192],"coble":[2000,440],"canbuoy":[620,112]]
        for (name,budgets) in limits {
            for (lod,cap) in budgets.enumerated() {
                guard let model=book[name,lod],model.triangles<=cap else {throw GameError.message("Island asset \(name) L\(lod) missing or over budget")}
                for part in model.parts {
                    for batch in part.pieces {
                        for face in batch.faces {
                            for p in [face.a,face.b,face.c] {
                                if name=="postplane" && part.name != "body" {
                                    let r=length(V2(p.x,p.y))
                                    guard r<1.021 && part.pivot.y-r>1.14 else {throw GameError.message("excessive propeller radius")}
                                } else if name=="paperwhites" {
                                    guard abs(p.x)<0.364 && abs(p.z)<0.244 && p.y<0.465 && p.y >= -0.001 else {throw GameError.message("Blooms outside rack")}
                                }
                            }
                        }
                    }
                }
                levels+=1
            }
        }
        let forts=c.tiles.values.flatMap{$0}.filter{$0.sign=="STAR FORT"}
        guard forts.count==1,let castle=forts.first,castle.kind == .castle,
              !c.bells.contains(castle.p) else {throw GameError.message("Star Fort must be a fortification")}
        let offices=c.growers.filter(\.cargoOffice)
        guard offices.count==2 && c.growers.count==4 else {throw GameError.message("missing island counters")}
        for m in offices {
            guard length(c.obstruction(m.till,0.39))>0.3,
                  length(c.obstruction(m.cart,0.39))>0.3,
                  length(c.obstruction(m.p,0.39))<0.01,
                  c.paved(m.p) else {throw GameError.message("front counter collision or paving mismatch")}
        }
        let g=Game(c,SaveBank(URL(fileURLWithPath:"Build/AirTests")))
        g.automatic=false;g.state.pos=c.site("scilly/end").p
        g.state.dispatched=0;g.traffic=[]
        let view=Viewpoint(eye:V3(0,0,0),target:V3(0,0,1))
        func sound(_ seconds:Float)->Propellers {
            g.state.clock=seconds
            return SoundField(g,view).plane
        }
        let a=sound(PostFlight.roll+2.2),b=sound(PostFlight.roll+6),idle=sound(PostFlight.stop+5)
        guard a.pitch>b.pitch && a.gain.x>a.gain.y && b.gain.y>b.gain.x && idle.gain == .zero else {
            throw GameError.message("island propeller pass pitch \(a.pitch) → \(b.pitch), pan \(a.gain) → \(b.gain)")
        }
        let synth=Synth()
        var peak:Float=0,energy=V2.zero
        for n in 0..<720 {
            var mix=Mix()
            mix.field.plane=sound(PostFlight.roll+Float(n)/60)
            synth.set(mix)
            for _ in 0..<800 {
                let v=synth.sample()
                energy+=v*v;peak=max(peak,abs(v).max())
            }
        }
        guard energy.min()>4 && peak<0.7 else {throw GameError.message("propeller signal clipped or silent")}
        guard let dock=c.world.jetty(.hugh) else {throw GameError.message("no pilot berth")}
        g.fresh();g.state.pos=dock.step;g.toggleVehicle()
        g.state.job=ActiveJob(id:Sounding.job,time:300,carID:-1)
        g.state.job?.survey=Sounding()
        g.state.clock=0;g.state.pos=SoundWatch.east-V2(11,0)
        func period(_ mix:ListeningMix)->(V2,Float,Float) {
            var channel=SeaTone(),power=V2.zero,peak:Float=0,difference:Float=0
            for _ in 0..<9600 {
                let x=channel.sample(mix,1/48000)
                power+=x*x;peak=max(peak,abs(x).max());difference+=abs(x.x-x.y)
            }
            return (power,peak,difference)
        }
        let rightward=V2(1,0)
        let left=period(ListeningMix(g.state,-rightward)),right=period(ListeningMix(g.state,rightward))
        guard left.0.x>60*left.0.y,right.0.y>60*right.0.x,left.0.x>1,right.0.y>1,left.1<0.24,right.1<0.24 else {
            throw GameError.message("recorder approach ping must follow the camera")
        }
        var r=Sounding()
        r.reading=true;r.pulse=0.5;g.state.job?.survey=r
        let pulse=ListeningMix(g.state,rightward)
        guard pulse.pitch==957,period(pulse).1<0.28 else {throw GameError.message("off-pitch or clipped recorder")}
        r.console=true;r.reading=false;g.state.job?.survey=r
        let loose=period(ListeningMix(g.state,rightward))
        r.dial=r.signal.x;r.phase=r.signal.y;r.dwell=0.58
        g.state.job?.survey=r
        let sync=period(ListeningMix(g.state,rightward))
        guard loose.2>12,sync.2<0.005,sync.0.min()>10,sync.1<0.105 else {
            throw GameError.message("matched carrier must cancel the stereo beat")
        }
        print("PASS • stereo bearing reverses • 957 Hz peak \(period(pulse).1) • matched carrier cancels beat")
        print("PASS • \(levels) island asset levels • 2 solid counters • 576000 stereo samples • aircraft Doppler \(a.pitch) to \(b.pitch) Hz, peak \(peak)")
    }
}
