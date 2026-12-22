import Foundation
import simd

/// Local activity at the street press. These poses observe the street
/// simulation without steering it, reserving floor or consuming a random draw.
enum SellerLife {
    static let readerLookRadius:Float=36
    static let vendorLookRadius:Float=43
    static let stallFloor:Float=0.240
    static let counter:Float=1.061
    static let operatorFoot=V2(-0.10,-0.305)
    static let stopLength:Float=2.5

    struct Activity {
        let raise,bend,fold,extend:Float
        let reach:Float
        let vendor:Bool
        let age:Float

        static func skim(_ elapsed:Float)->Self {
            let age=clamp(elapsed,0,stopLength)
            let raise=ease(0.10,0.52,age)*(1-ease(1.86,2.38,age))
            let fold=ease(0.41,0.76,age)*(1-ease(1.49,1.96,age))
            let bend=0.31*raise+0.095*fold
            return Activity(raise:raise,bend:bend,fold:fold,extend:0,
                            reach:ease(0.035,0.18,age)*(1-ease(2.19,2.48,age)),
                            vendor:false,age:age)
        }

        static func square(_ elapsed:Float,looking:Float)->Self {
            let age=elapsed
            let lift=ease(0.74,1.17,age)*(1-ease(3.13,3.57,age))
            let shift=ease(1.54,2.61,age)
            let travel=ease(1.20,1.53,age)*(1-ease(2.73,3.11,age))
            return Activity(raise:lift,bend:0.24*lift*(1-looking*0.66),
                            fold:shift,extend:travel,reach:lift,vendor:true,age:age)
        }
    }

    struct Vendor {
        let p:V3
        let yaw,height,glance:Float
        let clothing:Int
        let hands:Activity
    }

    static func vendor(_ place:PaperPlace,clock:Float,customer:V2?) -> Vendor? {
        guard place.kind == .kiosk else {return nil}
        let forward=dir(place.yaw),across=right(forward)
        let span=Float(9+place.id%5)
        let age=(clock+Float(place.id%17)*0.71).truncatingRemainder(dividingBy:span)
        let lean=0.035*sin(clock*0.89+Float(place.id%13))
        let point=place.p+across*(operatorFoot.x+lean)+forward*operatorFoot.y
        var interest:Float=0,turn:Float=0
        if let customer {
            let toward=customer-place.p,d=length(toward)
            let side=dot(toward,across),front=dot(toward,forward)
            if front>0.83 && d<7 {
                interest=(1-ease(2.5,7,d))*(1-ease(2.2,5.1,abs(side)))
                turn=clamp(angle(yawOf(customer-point)-place.yaw),-0.62,0.62)
            }
        }
        let glance=mix(0.12*sin(age*0.63+lean),turn,interest)
        return Vendor(p:v3(point,place.h+stallFloor+0.006),yaw:place.yaw,
                      height:0.936+Float(place.id%3)*0.013,glance:glance,
                      clothing:(place.id*3+7)%43,hands:.square(age,looking:interest))
    }

    struct Reader {
        let walker:Int
        let place:Int
        let elapsed:Float
        let distance:Float
        var hands:Activity {.skim(elapsed)}
    }

    static func readingReach(_ place:PaperPlace)->Float {place.kind == .kiosk ? 26:13.5}

    static func localPlaces(_ places:[PaperPlace],eye:V2)->[PaperPlace] {
        places.filter {
            distance_squared($0.p,eye)<sq(max(vendorLookRadius,readerLookRadius+readingReach($0)))
        }
    }

    /// Both ways along an existing walking line must stay open. Exclude
    /// driveways, road crossings, the counter approach and wall defects.
    static func clearRest(_ atlas:Catalog,_ place:PaperPlace,_ p:V2,_ yaw:Float)->Bool {
        let f=dir(yaw)
        guard distance_squared(p,place.p)<sq(readingReach(place)),
              distance_squared(p,place.stand)>sq(1.25),
              place.box.distanceTo(p)>0.88,
              (place.boardBox?.distanceTo(p) ?? 3)>0.62 else {return false}
        let ground=atlas.contactY(p)
        guard ground>0.82 else {return false}
        for q in [p-f*0.82,p,p+f*0.85] {
            guard atlas.world.pedestrianEdge(q)>0.66,!atlas.driveway(q),
                  !MeridianSentries.enters(q,radius:0.42),
                  length_squared(atlas.obstruction(q,0.43))<0.000003,
                  abs(atlas.contactY(q)-ground)<0.19 else {return false}
            let nearest=atlas.world.nearest(q)
            if let zebra=atlas.zebras[nearest.id],distance_squared(zebra.p,q)<sq(5.5) {return false}
        }
        return true
    }

    // Spatial phase and the existing walker colour pick occasional readers.
    // The values stay fixed throughout a stop; sampling order has no effect.
    static func takesCopy(_ walker:Walker,_ place:PaperPlace)->Bool {
        let x=Int((walker.p.x*2.1).rounded(.down))
        let z=Int((walker.p.y*2.1).rounded(.down))
        let key=(x &* 397) ^ (z &* 293) ^ (walker.clothing &* 113) ^ (place.id &* 37)
        let hash=UInt(bitPattern:key &* 524287) ^ (UInt(bitPattern:key)>>7)
        return hash%7<2
    }

    static func reader(_ atlas:Catalog,places:[PaperPlace],people:[Walker],eye:V2,
                       excluding:(Int)->Bool={_ in false})->Reader? {
        guard !places.isEmpty else {return nil}
        var best:Reader?
        for (i,w) in people.enumerated() {
            let elapsed = -w.timer
            guard 0<elapsed && elapsed<stopLength && w.panic<=0 && w.kerb==nil &&
                  w.garden==nil && w.quay==nil && distance_squared(w.p,eye)<sq(readerLookRadius) else {continue}
            let candidates=places.filter{distance_squared($0.p,w.p)<sq(readingReach($0))}
            guard let place=candidates.min(by:{distance_squared($0.p,w.p)<distance_squared($1.p,w.p)}),
                  takesCopy(w,place),!excluding(i),clearRest(atlas,place,w.p,w.yaw) else {continue}
            let distance=distance_squared(place.p,w.p)
            if let old=best,old.elapsed>elapsed || (old.elapsed==elapsed && old.distance<=distance) {continue}
            best=Reader(walker:i,place:place.id,elapsed:elapsed,distance:distance)
        }
        return best
    }
}
