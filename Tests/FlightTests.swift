import Foundation
import simd

extension Jobs {
    static func flightTests(_ c:Catalog,_ fixture:(Int)->Game,_ check:(Bool,String)->Void)throws {
        let flight=PostFlight.self
        var last=PostFlight(0),maxDelta:Float=0,speedError:Float=0,spin:Float=0
        var pitch:Float=0,lean:Float=0,worst:Float=1000,worstTerrain:Float=1000
        var minFence:Float=1000,clear:Float=1000,overlap:Float=0
        var airborne=false,landed=false,lighthouse:Float=1000
        let beacon=Scilly.centre+V2(397,-552)
        var marks=Set<String>()
        for i in 1...Int(ceil(flight.duration*60)) {
            let t=Float(i)/60
            let f=PostFlight(t)
            let p=xz(f.p)
            let delta=distance(f.p,last.p)
            let travel=distance(p,xz(last.p))
            maxDelta=max(maxDelta,delta)
            speedError=max(speedError,abs(travel*60-0.5*(f.speed+last.speed)))
            pitch=max(pitch,abs(f.pitch-last.pitch))
            lean=max(lean,abs(f.bank-last.bank))
            spin=max(spin,abs(f.rotor-last.rotor))
            let gear=f.p.y-IslandStrip.h
            if gear>0.03 {airborne=true}
            if airborne && gear<0.03 && f.phase == .brake {landed=true}
            if distance(p,beacon)<31 {lighthouse=min(lighthouse,f.p.y-c.world.floorY(beacon)-15)}
            marks.insert(f.phase.rawValue)
            if i%4==0 {
                let r=right(dir(f.yaw))
                for offset:Float in [-7.55,-1.3,0,1.3,7.55] {
                    let q=p+r*offset
                    let height=f.p.y+(abs(offset)>7 ? 2.12:0)
                    if gear==0 {
                        minFence=min(minFence,-IslandStrip.limits.distanceTo(q))
                        clear=min(clear,distance(q,IslandStrip.sock))
                        overlap=max(overlap,length(c.obstruction(q,0.24)))
                    }
                    worst=min(worst,height-c.groundMesh(q))
                    if gear>3 {worstTerrain=min(worstTerrain,height-c.groundMesh(q,8))}
                }
            }
            last=f
        }
        check(maxDelta<1 && speedError<0.32 && pitch<0.012 && lean<0.013 && spin<1.43,
              "post twin continuous at 60 Hz, peak gap \(maxDelta) m, speed error \(speedError) m/s, rotor step \(spin) rad")
        check(minFence>6 && clear>6 && overlap==0,"airport manoeuvring clears perimeter by \(minFence) m and sock by \(clear) m, obstruction \(overlap)")
        check(worst > -0.006 && worstTerrain>2.99 && lighthouse>10 && lighthouse<100,
              "gear height over streamed grass \(worst) m, air \(worstTerrain) m and Peninnis light \(lighthouse) m")
        check(airborne && landed && marks.count==8 && last.rpm==0 && last.p == PostFlight(0).p &&
              last.yaw == PostFlight(0).yaw && last.speed==0,"complete taxi, flight over the sound, flare, roll-out and shutdown")
        let g=fixture(FlowerBox.job)
        g.action();g.action()
        g.state.pos=c.site("scilly/A").p;g.action()
        g.state.pos=c.site("scilly/end").p;g.action();g.action()
        check(g.departureInView && !g.flightView && g.state.dispatched==g.state.clock,"paid shipment makes the tower camera available")
        g.action()
        check(g.flightView && !g.state.driving,"optional camera stays on foot")
        for _ in 0..<340 {g.step(1/60,Control())}
        let frame=g.state.flight
        g.store()
        g.fresh();g.load()
        let resumed=g.state.flight
        check(g.state.flightTime>5 && frame.p==resumed.p && frame.rotor==resumed.rotor &&
              g.departureInView && !g.flightView,"airborne schedule survives road book without forcing the camera")
        g.action()
        g.step(1/60,Control(gas:0.5))
        check(!g.flightView,"walking away interrupts tracking immediately")
        g.state.clock=g.state.dispatched!+flight.first
        check(!g.departureInView,"tower camera stands down when the flight leaves the field")
    }
}
