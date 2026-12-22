import Foundation
import simd

// One unarmed observation helicopter. Its navigation receives the last
// confirmed road report, never the position of a hidden player. An observer
// can slow a search by three seconds in total. Only a ground unit can arrest.
struct Kite:Codable {
    static let chin=V3(0,0.56,2.25)
    static let radius:Float=5.20
    static let aperture:Float=0.132
    static let allowance:Float=3
    var base:V3
    var velocity:V3
    var yaw:Float
    var pitch:Float=0
    var roll:Float=0
    var focus:V3
    var age:Float=0
    var phase:Float=0
    var reserve:Float=allowance
    var onBeam=false
    var leaving:Float?
    var valid:Bool {
        abs(base.x)<54000 && abs(base.z)<54000 && (-30...1200).contains(base.y) &&
        length_squared(velocity)<sq(120) && (-250...250).contains(yaw) &&
        (-0.6...0.6).contains(pitch) && (-0.7...0.7).contains(roll) &&
        abs(focus.x)<54000 && abs(focus.z)<54000 && (-150...1200).contains(focus.y) &&
        age>=0 && age.isFinite && abs(phase)<=tau+0.2 &&
        (0...Self.allowance).contains(reserve) && leaving==nil && distance_squared(focus,base)<sq(720)
    }

    // Match the engine's yaw, pitch and roll, even in the headless
    // simulation. This is the centre of the swivel, above and ahead of the skids.
    var eye:V3 {
        let f=v3(dir(yaw)),r=v3(right(dir(yaw)))
        let y=(up*cos(pitch)-f*sin(pitch))*cos(roll)-r*sin(roll)
        return base+y*Self.chin.y+(f*cos(pitch)+up*sin(pitch))*Self.chin.z
    }
    var axis:V3 {unit(focus-eye)}
    var emitter:V3 {eye+axis*0.184}
    var intensity:Float {
        let d=distance(eye,focus)
        return ease(0.64,1.53,age)*(1-ease(139,208,d))*(1-ease(0,1.4,leaving ?? 0))
    }
    var width:Float {distance(emitter,focus)*Self.aperture}
    var load:Float {sat(0.18+length(velocity)*0.009+abs(roll)*0.84+max(0,velocity.y)*0.024)}
    var mainTurn:Float {(age*6.25).truncatingRemainder(dividingBy:1)*tau}
    var tailTurn:Float {-(age*36).truncatingRemainder(dividingBy:1)*tau}

    static func inbound(_ c:Catalog,_ report:TracePoint)->Kite {
        let f=dir(report.yaw),side=right(f)
        let approach=report.p+f*148-side*57
        let targetY=c.standingY(report.p,report.storey)
        let at=max(targetY,c.contactY(approach))
        let course=unit(side*0.49-f)
        let height=safeHeight(c,approach,course*24,at+62)
        return Kite(base:v3(approach,height),velocity:v3(course*24,-2.1),yaw:yawOf(course),
                    focus:v3(report.p,targetY),phase:2.18)
    }

    // Use the same look-ahead on entry, patrol and departure. Give the aircraft
    // time to climb before its skids and rotor cross a ridge or tall roof.
    private static func safeHeight(_ c:Catalog,_ p:V2,_ velocity:V2,_ target:Float)->Float {
        let lead=p+velocity*4.2
        let side=right(unit(velocity))
        var height=target
        if MeridianSentries.crosses(p,lead) {height=max(height,MultiStorey.level(2)+18)}
        for k in 0...10 {
            let u=Float(k)/10,q=lerp(p,lead,u)
            let margin=6+48*u
            for spread:Float in [-1,0,1] {
                height=max(height,c.world.floorY(q+side*margin*spread)+36)
            }
        }
        let padding=V2(repeating:27)
        let low=Tile(simd_min(p,lead)-padding,32),high=Tile(simd_max(p,lead)+padding,32)
        for z in low.z...high.z {for x in low.x...high.x {
            for wall in c.walls[Tile(x,z)] ?? [] where wall.type==0 && wall.maxHeight>25 {
                let top=wall.base+wall.maxHeight+13
                if top<=height {continue}
                let centre=wall.shape.p
                let q=lerp(p,lead,nearestT(centre,p,lead))
                // Subtract the footprint's bounding radius to catch corners of
                // long buildings even if the flight path misses their centres.
                let range=distance(q,centre)-length(wall.shape.half)
                let weight=1-ease(8,27,range)
                height=max(height,mix(target,top,weight))
            }
        }}
        return height
    }

    private mutating func fly(_ dt:Float,_ target:V3,_ desired:V2,_ bearing:V2,_ ground:Float) {
        let drift=xz(target-base)
        var requested=desired+drift*0.54
        let top:Float=50
        if length_squared(requested)>sq(top) {requested=unit(requested)*top}
        let delta=requested-xz(velocity)
        let a=unit(delta)*min(10.7,length(delta)*1.53)
        let f=dir(yaw)
        let bank=clamp(-atan(dot(a,right(f))/14.5),-0.47,0.47)
        let tilt=clamp(-dot(a,f)/48-length(velocity)*0.0021,-0.26,0.18)
        roll+=(bank-roll)*min(1,dt*3.64)
        pitch+=(tilt-pitch)*min(1,dt*2.84)
        if length_squared(bearing)>0.01 {
            let turn=angle(yawOf(bearing)-yaw)
            yaw=angle(yaw+clamp(turn*1.93,-1.06,1.06)*dt)
        }
        let climb=clamp((target.y-base.y)*0.83,-7,12)
        velocity+=v3(a,clamp((climb-velocity.y)*1.74,-5.8,7.1))*dt
        base+=velocity*dt
        // Last resort for a sharp rise behind the aircraft while banking.
        if base.y<ground+17 {base.y=ground+17;velocity.y=max(velocity.y,0)}
        age+=dt
    }

    mutating func survey(_ c:Catalog,_ dt:Float,_ mark:TracePoint,_ reported:Float,_ cold:Float) {
        let f=dir(mark.yaw),r=right(f)
        let lost=ease(0,2.35,cold)
        let known=clamp(reported,-9,47)*(1-lost)
        // The orbit and the tightening figure eight under the beam are
        // independent. After losing contact we sweep the projected road,
        // then the verges. Pulling into a side street can work immediately.
        phase=angle(phase+dt*mix(0.192,0.326,lost))
        let along=clamp(reported*0.72,-7,27)
        let velocity=f*known
        let lead=mix(39+known*0.71,along,lost)
        let offset=r*(38*cos(phase))+f*(sin(phase)*31+lead)
        let overhead=mark.p+offset
        let tangent=f*(cos(phase)*7.4)-r*(sin(phase)*9.2)
        let floor=c.world.floorY(xz(base))
        let between=xz(base)+xz(self.velocity)*1.2
        let peak=max(floor,c.world.floorY(overhead),c.world.floorY(between),c.world.floorY(mark.p))
        let height=peak+41+4.5*sin(age*0.21)+lost*6
        let bearing=lerp(unit(mark.p-xz(base)),unit(velocity+tangent),0.74*ease(7,26,abs(known)))
        fly(dt,v3(overhead,Self.safeHeight(c,xz(base),xz(self.velocity),height)),velocity+tangent,bearing,floor)

        let arc=3*sin(age*1.73)+lost*(7+min(cold,10))*sin(age*1.18)
        let forward=mix(known*0.23,along*0.85+12*cos(age*0.76),lost)
        let point=mark.p+r*arc+f*forward
        let beam=v3(point,MeridianSentries.reportHeight(c,point,mark))-focus
        focus+=unit(beam)*min(length(beam)*min(1,dt*7.15),dt*77)
    }

    // A return to base is purely visual. It never keeps a hidden pursuit alive.
    mutating func depart(_ c:Catalog,_ dt:Float) {
        leaving=(leaving ?? 0)+dt
        let f=dir(yaw),floor=c.world.floorY(xz(base))
        let height=Self.safeHeight(c,xz(base),xz(velocity),base.y+11)
        fly(dt,v3(xz(base)+f*92,height),f*34,f,floor)
        focus+=velocity*dt
        onBeam=false
    }

    func sees(_ c:Catalog,_ target:V3)->Bool {
        guard intensity>0.58 else {return false}
        let from=emitter,offset=target-from
        let u=axis,travel=dot(offset,u)
        guard travel>1 && travel<211 && length_squared(offset-u*travel)<sq(travel*Self.aperture*0.91) else {return false}
        return MeridianSentries.clear(c,xz(from),xz(target),eye:from.y,target:target.y,aerial:true)
    }
}

extension Game {
    var observer:Kite? {state.law.getaway?.kite ?? outbound}
    func flyAway(_ dt:Float) {
        guard var craft=outbound else {return}
        craft.depart(catalog,dt)
        outbound=(craft.leaving ?? 0)>15 ? nil:craft
    }

    // Returns only the amount to withhold from this tick's search timer.
    // Never reuse a COW copy of Getaway across calls that update sightings.
    func airSearch(_ law:inout Law,_ dt:Float)->Float {
        guard law.level==3,law.elapsed>1.25,var call=law.getaway,let mark=law.report,
              state.job==nil,!state.aboard else {return 0}
        if call.kite==nil {emit("Kite inbound")}
        var craft=call.kite ?? Kite.inbound(catalog,mark)
        outbound=nil
        craft.survey(catalog,dt,mark,law.reportedSpeed ?? 0,law.seen ? 0:law.cold)
        var pause:Float=0
        var inBeam=false
        if !law.seen && craft.reserve>0 && state.driving && call.reported==PatrolSubject(state) {
            let height=min(1.48,(state.car?.model.height ?? 1.5)*0.78)
            let socket=v3(state.pos,catalog.standingY(state.pos,state.storey)+height)
            if craft.sees(catalog,socket) {
                pause=min(craft.reserve,dt)
                craft.reserve=max(0,craft.reserve-pause)
                inBeam=true
            }
        }
        if inBeam && !craft.onBeam {emit("Kite • reported car in the light")}
        craft.onBeam=inBeam;call.kite=craft;law.getaway=call
        return pause
    }
}
