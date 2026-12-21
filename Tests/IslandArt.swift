import Foundation
import simd

extension Assemblies {
    static func airfreight(_ c:Catalog)throws {
        let book=try ArtLibrary.bundled.get()
        var levels=0
        let limits:[String:[Int]]=["glasshouse":[3200,680,140],"paperwhites":[2300,400],"postplane":[5500,1100,230],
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
        print("PASS • \(levels) island asset levels • 2 solid counters • 576000 stereo samples • aircraft Doppler \(a.pitch) to \(b.pitch) Hz, peak \(peak)")
    }
}
