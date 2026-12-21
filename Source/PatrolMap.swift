import Foundation
import simd

// The minimap shows where a crew could see a subject. Recognition after
// switching vehicles is a separate question, shown on the wanted panel.
// Cache the expensive building tests in world space. Camera rotation and
// the scale of the minimap do not change an officer's view of the street.
struct PatrolFan {
    let origin:V2,yaw:Float,radius:Float,angle:Float
    let edge:[V2]
    let scene:ObjectIdentifier
    init(_ c:Catalog,_ unit:Police,_ reach:Float,_ half:Float) {
        origin=unit.p;yaw=unit.yaw;radius=reach;angle=half
        scene=ObjectIdentifier(c)
        var points=[V2]()
        let pan=half<pi
        points.reserveCapacity(pan ? 54:43)
        func rim(_ a:Float,_ distance:Float) {
            let f=dir(unit.yaw+a)
            var l:Float=0,r=distance
            // At most six cuts. Stop at about one HUD pixel at driving scale.
            if c.clear(unit.p,unit.p+f*r) {l=r}
            else {
                for _ in 0..<6 where r-l>0.72 {
                    let k=(l+r)*0.5
                    if c.clear(unit.p,unit.p+f*k) {l=k}
                    else {r=k}
                }
            }
            points.append(f*l)
        }
        let n=pan ? 36:42
        for i in 0...n {rim(mix(-half,half,Float(i)/Float(n)),reach)}
        if pan {
            for i in 0...16 {rim(mix(half,tau-half,Float(i)/16),PatrolSight.mirrors)}
        }
        edge=points
    }

    func outdated(_ c:Catalog,_ cop:Police,_ reach:Float,_ half:Float)->Bool {
        scene != ObjectIdentifier(c) || radius != reach || angle != half ||
        distance_squared(origin,cop.p)>sq(1.37) || abs(atan2(sin(yaw-cop.yaw),cos(yaw-cop.yaw)))>0.062
    }
}

extension Canvas {
    func patrolCoverage(_ g:Game,_ map:(V2)->V2,_ span:Float) {
        let law=g.state.law
        guard law.level>0 else {
            if !patrolFans.isEmpty {patrolFans.removeAll(keepingCapacity:true)}
            return
        }
        if let k=law.getaway?.kite,k.intensity>0.05 {
            // Project the cone rim onto the local road plane. Its footprint
            // elongates on the approach. Roof occlusion is checked in 3D,
            // so only the red ring signifies an actual hold on the search.
            let center=map(xz(k.focus)),axis=k.axis
            let side=unit(cross(up,axis))
            let x=length_squared(side)>0.5 ? side:V3(1,0,0)
            let y=cross(axis,x)
            let tint=k.onBeam ? coral:0xc4ebff
            func contact(_ u:V2)->V2 {
                let ray=axis+(x*u.x+y*u.y)*Kite.aperture
                let t=clamp((k.emitter.y-k.focus.y)/max(0.10,-ray.y),0,211)
                return map(xz(k.emitter+ray*t))
            }
            let directions=ringTables[24]
            var last=contact(directions[0])
            for d in directions.dropFirst() {
                let end=contact(d)
                tri(center,last,end,tint,0.22*k.intensity)
                line(last,end,1.45,tint,0.81*k.intensity)
                last=end
            }
        }
        let radius=PatrolSight.radius(law.level)
        // The first jobs have a simple radius check. Free-roam crews and
        // the stolen Midge use mirrors and a forward sector.
        let half=law.getaway==nil ? pi:PatrolSight.halfAngle
        for (i,cop) in law.cops.enumerated() {
            if patrolFans.count<=i {patrolFans.append(nil)}
            if distance_squared(cop.p,g.state.pos)>sq(span+radius) {continue}
            if patrolFans[i]?.outdated(g.catalog,cop,radius,half) != false {
                patrolFans[i]=PatrolFan(g.catalog,cop,radius,half)
            }
            guard let field=patrolFans[i],let first=field.edge.first else {continue}
            let p=map(cop.p),hot=cop.lost<0.02 && law.seen
            let hue=hot ? 0xff614e:0x68afff
            var previous=map(cop.p+first)
            for ray in field.edge.dropFirst() {
                let end=map(cop.p+ray)
                tri(p,previous,end,hue,hot ? 0.168:0.134)
                if distance_squared(end,previous)>0.27 {line(previous,end,1.32,hue,0.67)}
                previous=end
            }
        }
    }

    func patrolUnits(_ g:Game,_ map:(V2)->V2,_ center:V2,_ f:V2) {
        let s=g.state
        for cop in s.law.cops {
            let p=map(cop.p),delta=p-center,d=length(delta)
            let towards=d>0.01 ? delta/d:V2(0,1)
            let hue=cop.lost<0.02 && s.law.seen ? coral:skyBlue
            // A very close unit otherwise vanishes underneath Jo's arrow.
            // Keep the true location under the contact line and lift the
            // badge out of the way. A hollow rim pip means out of bounds.
            let at=center+towards*clamp(d,24,99)
            if d<24 {line(p,at,4.6,tar);line(p,at,2.45,hue)}
            if cop.p==s.law.getaway?.roadblock {
                let across=V2(towards.y,-towards.x)*11
                line(at-across,at+across,10,tar)
                line(at-across,at+across,6,lemon)
                line(at-across*0.31,at+across*0.31,6,coral)
            } else if d>106 {
                disc(at,7.8,tar)
                ring(at,5.1,2.8,hue)
            } else {
                let turn=angle(cop.yaw-yawOf(f))
                disc(at,10.4,tar)
                disc(at,8.6,hue)
                compass(at,6.6,turn,tar)
                compass(at,4.1,turn,parchment)
            }
        }
    }
}
