import Foundation
import simd

/// The 07:55 service at Harbour Parade. Coordinates are metres, +Z forward and -X towards the kerb.
enum ParadeCoach {
    static let width:Float = 2.54
    static let length:Float = 11.55
    static let height:Float = 3.53
    static let wheelRadius:Float = 0.496
    static let frontAxle:Float = 2.94
    static let rearAxle:Float = -3.29
    static let saloon:Float = 1.105
    static let doorRear:Float = 3.77
    static let doorFront:Float = 4.80
    static let doorTop:Float = 2.58
    static let doorSill:Float = 0.335
    static let hingeX:Float = -1.237
    static let leafLength:Float = (doorFront-doorRear)*0.5
    static let landingZ:Float = 4.19
    static let stopTime = "07:55"
    static let via = "CARLAND"
    static let seatRowZ:[Float] = [2.60,1.70,0.80,-0.10,-1.00,-1.90,-2.80,-3.70,-4.60]
    static let seatX:[Float] = [-0.955,-0.495,0.495,0.955]
    static let treads:[Tread] = [
        Tread(left:-1.236,right:-0.931,height:doorSill),
        Tread(left:-0.931,right:-0.627,height:0.591),
        Tread(left:-0.627,right:-0.324,height:0.847),
        Tread(left:-0.324,right:0.265,height:saloon)
    ]

    struct Tread {
        var left,right,height:Float
        var middle:Float {(left+right)*0.5}
    }

    struct Boarding {
        /// Grounded marks under the animator's control before entering the stairwell.
        let board,kerb,foot:V3
        /// Feet plant on the actual treads at these four heights.
        let first,second,third,landing,aisle:V3
        let towardsDoor,downAisle:Float
        var points:[V3] {[board,kerb,foot,first,second,third,landing,aisle]}
    }

    struct Pose {
        var basis:Basis
        var opening:Float = 0
        var distance:Float = 0
        var speed:Float = 0
        var steer:Float = 0
        var lights = true
        var brakes = true

        var yaw:Float {yawOf(xz(basis.z))}
        /// One conservative box for cars. Register with the current scene pose only.
        var vehicleBox:OBB {OBB(xz(basis.p),V2(ParadeCoach.width,ParadeCoach.length),yaw)}
        var canBoard:Bool {opening>=0.86 && speed<0.05}
        var stepLights:Bool {opening>0.08}

        /// Optional foot collision during physical boarding. The host owns step heights and the transition into the saloon.
        var footWalls:[OBB] {
            if !canBoard {return [vehicleBox]}
            let halfNose=ParadeCoach.length*0.5
            func box(_ x:Float,_ z:Float,_ w:Float,_ d:Float)->OBB {
                OBB(xz(basis.at(V3(x,0,z))),V2(w,d),yaw)
            }
            let back=ParadeCoach.doorRear,fore=ParadeCoach.doorFront
            let interior:Float = 1.27
            var walls = [box(0,(back-halfNose)*0.5,2*interior,back+halfNose),
                         box(0,(fore+halfNose)*0.5,2*interior,halfNose-fore),
                         box((0.27+interior)*0.5,(back+fore)*0.5,interior-0.27,fore-back)]
            // Scripted riders switch to coach-local coordinates at the landing.
            let leaves=ParadeCoach.leaves(self)
            for b in [leaves.0,leaves.1] {
                walls.append(OBB(xz(b.at(V3(0,0,-ParadeCoach.leafLength*0.5))),
                                 V2(0.078,ParadeCoach.leafLength),yawOf(xz(b.z))))
            }
            return walls
        }
    }

    fileprivate struct Knot {
        let z,x,slope:Float
        init(_ z:Float,_ x:Float,_ slope:Float) {self.z=z;self.x=x;self.slope=slope}
    }

    fileprivate struct Segment {
        let a,b:Knot
        var span:Float {b.z-a.z}

        func sample(_ z:Float)->V2 {
            let u=sat((z-a.z)/span),v=1-u
            let d=b.x-a.x
            let x=a.x+d*u*u*(3-2*u)+span*u*v*(a.slope*v-b.slope*u)
            let dx=6*d*u*v/span+a.slope*v*(1-3*u)+b.slope*u*(3*u-2)
            return V2(x,dx)
        }

        func metres(_ z:Float)->Float {
            // Integrate along the axle's path, including lateral tyre travel.
            let h=(z-a.z)/8
            guard h>0 else {return 0}
            var total:Float=0
            for i in 0...8 {
                let d=sample(a.z+Float(i)*h).y
                let weight:Float=i==0 || i==8 ? 1:i%2==0 ? 2:4
                total+=sqrt(1+d*d)*weight
            }
            return total*h/3
        }
    }

    struct Leg {
        let duration:Float
        let incoming:Bool
        fileprivate let rail:[Segment]
        fileprivate let prefix:[Float]
        var length:Float {prefix.last!}

        fileprivate init(_ points:[Knot],duration:Float,incoming:Bool) {
            self.duration=duration;self.incoming=incoming
            rail=zip(points,points.dropFirst()).map {Segment(a:$0.0,b:$0.1)}
            var lengths:[Float]=[0]
            for part in rail {lengths.append(lengths.last!+part.metres(part.b.z))}
            prefix=lengths
        }

        fileprivate func section(_ z:Float)->Int {
            rail.firstIndex(where:{z<=$0.b.z}) ?? rail.count-1
        }

        fileprivate func lane(_ z:Float)->V2 {rail[section(z)].sample(z)}
    }

    // Both rails use rear-axle stations in the existing kerb frame. The approach
    // begins in the apron after the cut because furniture and a tree occupy
    // the earlier inlet. The pull-out uses the longer centre-mouth merge.
    static let arrival=Leg([
        Knot(-14.180,-5.220,0),Knot(-12.281,-5.010,0.173),Knot(-10.385,-4.800,0)
    ],duration:4.30,incoming:true)

    static let departure=Leg([
        Knot(-10.385,-4.800,0),Knot(-6.560,-3.794,0.553),Knot(-2.550,-1.390,0.603),
        Knot(1.067,0.310,0.356),Knot(7.023,1.520,0.028),Knot(15.3,2.200,0.055),
        Knot(25,2.820,0.031),Knot(32,3.140,0.029)
    ],duration:11.0,incoming:false)

    static let doorSeconds:Float = 0.92

    private static func settle(_ p:V2,_ f:V2,_ ground:(V2)->Float)->Basis {
        let axleTrack:Float=1.998
        let span=frontAxle-rearAxle
        let offset=right(f)*axleTrack*0.5
        let front=p+f*frontAxle,rear=p+f*rearAxle
        let fl=ground(front-offset),fr=ground(front+offset)
        let rl=ground(rear-offset),rr=ground(rear+offset)
        let back=(rr+rl)*0.5,fore=(fr+fl)*0.5
        let y=mix(back,fore,-rearAxle/span)
        let pitch=atan2(fore-back,span)
        let roll=atan2((fr+rr-fl-rl)*0.5,axleTrack)
        return Basis(v3(p,y),yawOf(f),pitch,roll)
    }

    static func parked(_ stop:HarbourStop, opening:Float = 0, lights:Bool = true)->Pose {
        let ground=stop.coach.mark.world.y
        let frame=settle(stop.coach.p,dir(stop.coach.yaw)){ p in
            var top:Float = -.infinity
            for panels in stop.paving.values {
                for panel in panels {
                    if let h=panel.slab.height(at:p) {top=max(top,h)}
                }
            }
            return top.isFinite ? top:ground
        }
        return Pose(basis:frame,opening:opening.isFinite ? sat(opening):0,distance:arrival.length,lights:lights)
    }

    /// Door motion is separate from the driving legs. Supply local opening or closing time.
    static func door(_ stop:HarbourStop, elapsed:Float, closing:Bool = false)->Pose {
        let u=ease(0,doorSeconds,elapsed.isNaN ? 0:elapsed)
        return parked(stop,opening:closing ? 1-u:u)
    }

    /// Scene path from one lane merge. Previous and following traffic remain the host's responsibility.
    static func moving(_ stop:HarbourStop,_ c:Catalog,_ leg:Leg,elapsed:Float)->Pose {
        let end=sat(elapsed.isNaN ? 0:elapsed/leg.duration)
        if (leg.incoming && end>=1) || (!leg.incoming && end<=0) {return parked(stop)}
        let u=leg.incoming ? 1-pow(1-end,1.8):pow(end,1.65)
        let start=leg.rail.first!.a.z,last=leg.rail.last!.b.z
        let z=mix(start,last,u)
        let i=leg.section(z)
        let loc=leg.rail[i].sample(z)
        let axle=stop.kerb.point(loc.x,z)
        let f=unit(stop.kerb.front+stop.kerb.rightward*loc.y)
        let middle=axle-f*rearAxle
        let roll=settle(middle,f,c.contactY)
        let blend=ease(0.036,0.86,leg.incoming ? last-z:z-start)
        let b:Basis
        if blend<1 {
            let rest=parked(stop).basis
            let pitch=atan2(mix(rest.z.y,roll.z.y,blend),lengthHorizontal(roll.z))
            let bank=atan2(mix(rest.x.y,roll.x.y,blend),lengthHorizontal(roll.x))
            b=Basis(v3(middle,mix(rest.p.y,roll.p.y,blend)),yawOf(f),pitch,bank)
        } else {b=roll}
        let dz:Float=0.45
        let curvature=(atan(leg.lane(z+dz).y)-atan(leg.lane(z-dz).y))/(2*dz*sqrt(1+loc.y*loc.y))
        let steer=atan(curvature*(frontAxle-rearAxle))*ease(0,0.58,min(z-start,last-z))
        let velocity=leg.incoming ? 1.8*pow(1-end,0.8):1.65*pow(end,0.65)
        let speed=velocity*(last-start)/leg.duration*sqrt(1+loc.y*loc.y)
        let travel=(leg.incoming ? 0:arrival.length)+leg.prefix[i]+leg.rail[i].metres(z)
        return Pose(basis:b,distance:travel,speed:speed,steer:steer,brakes:leg.incoming && end>0.63)
    }

    private static func lengthHorizontal(_ v:V3)->Float {sqrt(v.x*v.x+v.z*v.z)}

    static func leaves(_ pose:Pose)->(Basis,Basis) {
        let fold=sat(pose.opening)*1.485
        let first=pose.basis.moved(V3(hingeX,0,doorFront),-fold)
        let second=pose.basis.moved(.zero,fold)
        return (first,Basis(p:first.at(V3(0,0,-leafLength)),x:second.x,y:second.y,z:second.z))
    }

    static func boarding(_ stop:HarbourStop,_ c:Catalog)->Boarding {
        let basis=parked(stop).basis
        func ground(_ x:Float)->V3 {
            let p=xz(basis.at(V3(x,0,landingZ)))
            return v3(p,c.contactY(p)+0.006)
        }
        func step(_ i:Int)->V3 {
            let tread=treads[i]
            return basis.at(V3(tread.middle,tread.height,landingZ))
        }
        return Boarding(board:stop.board.world,kerb:ground(-2.15),foot:ground(-1.56),
                        first:step(0),second:step(1),third:step(2),landing:step(3),
                        aisle:basis.at(V3(0,saloon,3.43)),
                        towardsDoor:angle(stop.coach.yaw+pi/2),downAisle:angle(stop.coach.yaw+pi))
    }

    /// Facing the nose, at the floor datum used by the existing seated actor rig.
    static func passengerSeat(_ pose:Pose,row:Int,place:Int)->Basis? {
        guard seatRowZ.indices.contains(row),seatX.indices.contains(place) else {return nil}
        return pose.basis.moved(V3(seatX[place],saloon,seatRowZ[row]+0.044))
    }
}
