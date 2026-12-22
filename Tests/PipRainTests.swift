import Foundation
import simd

extension Assemblies {
    static func pipRainChecks(_ art:ArtLibrary)throws {
        func require(_ condition:Bool,_ message:String)throws {
            if !condition {throw GameError.message("Two pips rain • "+message)}
        }
        let bay=V2(-5.38,15.50),dry=V2(-7.06,15.30)
        func height(_ p:V2)->Float {grade(p.y)+LizardYard.lift(p)}
        let parking=Basis(v3(bay,height(bay)))
        let yard=PipRain.Yard(parked:parking,dryCircle:dry,height:height)
        let anchor=PipRain.openingPour(parking)
        func steady(_ t:Float)->PipRain.Pour? {t<5 ? anchor:nil}
        func swing(_ t:Float)->PipRain.Pour? {
            guard t<5 else {return nil}
            var p=anchor
            p.centre+=V3(0.28*sin(1.48*t),0.072*sin(2.26*t),0.21*sin(1.79*t))
            p.normal=unit(p.normal+V3(0.22*sin(1.38*t),0.16*sin(1.27*t),0))
            return p
        }

        let track=PipRain.Cache(models:art)
        let first=track.frame(clock:0,pour:steady,yard:yard)
        let front=V3(-8.30,height(V2(-8.30,22.60))+1.10,22.60)
        let looking=unit(parking.at(V3(0,1.0,0))-front)
        let close=anchor.centre+V3(-0.61,0.12,0.20)
        let closeLook=unit(anchor.centre+V3(0,-0.22,0.38)-close)
        try require(first.drops.count>160 && first.drops.count<=PipRain.dropLimit,
                    "pre-roll does not establish a rain curtain")
        try require(first.condition.body>100 && first.condition.glass>0 && first.condition.ground>25,
                    "opening calibration misses the roof, glass or paving")
        try require(distance(anchor.centre,parking.at(V3(-0.30,2.60,-2.05)))<0.00001 &&
                    abs(length(anchor.normal)-1)<0.00001 && anchor.radius==0.050,
                    "rose datum changed")

        for drop in first.drops {
            try require(drop.velocity.y.isFinite && drop.birth<=0 && drop.end>drop.birth,
                        "invalid launch data")
            if let hit=drop.impact {
                try require(distance(drop.point(hit.clock),hit.point)<0.0035,
                            "landing point is off the ballistic arc")
                try require(abs(length(hit.normal)-1)<0.001 && hit.clock-drop.birth<PipRain.maxFlight,
                            "invalid collision normal or flight time")
                if hit.surface == .ground {
                    try require(abs(hit.point.y-height(xz(hit.point)))<0.00001,
                                "impact has drifted from the actual Lizard Yard paving height")
                }
            }
        }

        let camera=Viewpoint(eye:front,target:front+looking,fov:0.47)
        let seen=first.drops.count {drop in
            guard drop.end>0,let p=camera.project(drop.point(0)) else {return false}
            return abs(p.x)<0.94 && abs(p.y)<0.94
        }
        try require(seen>95,"opening photo crops out the falling water")
        let closeMesh=Mesh(),wideMesh=Mesh(),filmMesh=Mesh()
        closeMesh.pipRainAir(first,eye:close,forward:closeLook,detail:0)
        wideMesh.pipRainAir(first,eye:front,forward:looking,detail:0)
        filmMesh.pipWetGround(first,yard:yard)
        try require((600...1900).contains(closeMesh.count/3) && (450...1600).contains(wideMesh.count/3),
                    "near/wide streak and splash budget changed")
        try require((400...1700).contains(filmMesh.count/3),"wet patch area or tessellation is out of budget")
        try require(closeMesh.v.allSatisfy{$0.mat==Paint.rotorWash.rawValue},
                    "a droplet leaked into a lit/opaque material")
        for i in stride(from:0,to:filmMesh.count,by:3) {
            let a=filmMesh.v[i].pos,b=filmMesh.v[i+1].pos,c=filmMesh.v[i+2].pos
            for point in [a,b,c] {
                try require(abs(point.y-height(xz(point))-0.0026)<0.00002,"wet film floats above the forecourt")
            }
            for weight:V3 in [V3(1,1,1)/3,V3(0.8,0.1,0.1),V3(0.1,0.8,0.1),V3(0.1,0.1,0.8)] {
                let p=a*weight.x+b*weight.y+c*weight.z
                try require(!first.film.sheltered(xz(p)),"liquid sheet enters a dry footprint")
            }
        }
        try require(first.film.strength(at:bay)==0 && first.film.strength(at:dry)==0
                    && first.film.strength(at:dry+V2(-0.34,0.03))>0.025,
                    "dry body or disc is invisible in its wet neighbourhood")

        let reference=PipRain.Cache(models:art)
        for t in [0.32,1.61,3.24,5.41,7.20,4.27,0.54,3.24] as [Float] {
            let direct=reference.frame(clock:t,pour:swing,yard:yard)
            let separate=PipRain.Cache(models:art).frame(clock:t,pour:swing,yard:yard)
            try require(direct.drops.map(\.seed)==separate.drops.map(\.seed) &&
                        direct.drops.map(\.velocity)==separate.drops.map(\.velocity) &&
                        direct.impacts.map(\.point)==separate.impacts.map(\.point) &&
                        direct.condition.total==separate.condition.total,
                        "scrubbing changes rain history at \(t)")
            let a=Mesh(),b=Mesh()
            a.pipRainAir(direct,eye:close,forward:closeLook)
            b.pipRainAir(separate,eye:close,forward:closeLook)
            try require(a.v.map(\.pos)==b.v.map(\.pos) && a.v.map(\.tint)==b.v.map(\.tint),
                        "near camera geometry changes across seeks at \(t)")
        }

        let moving=PipRain.Cache(models:art)
        let changed=PipRain.Yard(parked:parking,dryCircle:dry,height:height,car: {t in
            if t<2 {return PipRain.Car(shell:parking)}
            if t<4 {return PipRain.Car(shell:parking.moved(V3(0,0,(t-2)*3)),door:0.3)}
            return nil
        })
        _=moving.frame(clock:3.05,pour:steady,yard:yard)
        moving.invalidate(from:2)
        let branched=moving.frame(clock:6,pour:steady,yard:changed)
        let recomputed=PipRain.Cache(models:art).frame(clock:6,pour:steady,yard:changed)
        try require(branched.impacts.map(\.point)==recomputed.impacts.map(\.point) &&
                    branched.condition.total==recomputed.condition.total,
                    "input branch kept prospective hits on the old Midge")
        try require(branched.drops.isEmpty && branched.car==nil &&
                    branched.film.strength(at:bay)==0 && branched.film.strength(at:dry)==0,
                    "dry marks moved with the car or new water escaped the stopped can")
        let late=track.frame(clock:8,pour:steady,yard:yard)
        try require(late.drops.isEmpty && late.impacts.isEmpty && late.film.strength(at:dry)==0 && late.sincePour>2.9,
                    "stopped water has a stale projectile or splash")
        let momentum=PipRain.Cache(models:art).frame(clock:0,pour:{t in
            var q=anchor;q.centre+=V3(0.72*t,0,0);return q
        },yard:yard)
        let launch=first.drops.filter{$0.birth==0 && !$0.runoff}
        let shifted=momentum.drops.filter{$0.birth==0 && !$0.runoff}
        try require(launch.count==7 && shifted.count==launch.count,"launch rate is not deterministic at full flow")
        for (a,b) in zip(launch,shifted) {
            try require(distance(b.velocity-a.velocity,V3(0.72,0,0))<0.00005,"water lost launch momentum")
        }
        let pane=Mesh()
        let port=parking.at(V3(-1.30,1.32,-0.08))
        pane.pipRainOnCar(first,eye:port)
        try require(pane.count>12 && pane.count<1600,"rivulets miss the entry glass or overdraw the sleeping insert")
    }
}
