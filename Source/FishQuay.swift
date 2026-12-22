import Foundation
import simd

/// A private quay below Harbour Road. The old road graph, slip, pier and
/// tide are independent of the retaining walls and the two service drives.
enum FishQuay {
    static let level:Float=4.55
    static let market=V2(431.0,993.5)
    static let marketBody=OBB(market,V2(47,22))
    static let publicDoor=V2(428.9,1004.5)
    static let publicApproach=V2(428.9,1012.1)
    static let loading=OBB(V2(460,993),V2(10,20))
    static let bays=[V2(459.73,986.6),V2(459.73,998.3)]
    static let bayYaw:Float=pi/2
    static let vanHold=V2(460.5,993.4)
    static let office=OBB(V2(396.25,1011.30),V2(9.05,7.85))
    static let phone=V2(401.00,1009.24)
    static let phoneStand=V2(402.20,1009.24)
    static let boat=V2(443.8,965.9)
    static let boatYaw:Float=pi/2
    static let quayEdge:Float=969
    static let stoneBottom:Float = -5.8
    static let stairX:ClosedRange<Float>=460.7...464.1
    static let stairTread:Float=0.296
    static let stairFall:Float=0.193
    static let stairCount=19
    static let landingDepth:Float=1.13
    static let stairFoot=quayEdge-stairTread*Float(stairCount)
    static let stairLevel=level-stairFall*Float(stairCount)

    // Clockwise in map x/z when viewed from deck. The southeast return
    // parallels the sloping ferry ramp with a strip of open water.
    static let deck=[
        V2(389,969),V2(477,969),V2(477,1001),V2(469,1013),
        V2(458,1020),V2(400,1020),V2(389,1008)
    ]
    static let deckBounds=OBB(V2(433,994.5),V2(88,51))
    static let cornerRails:[(V2,V2)] = [
        (V2(474.81,974.9),V2(474.81,998.75)),
        (V2(474.81,998.75),V2(472.91,1001.8)),
        (V2(389.82,970.5),V2(389.82,987.0))
    ]
    static let wheelStops = [
        (V2(390,969.23),V2(448.4,969.23)),
        (V2(451.6,969.23),V2(stairX.lowerBound-0.20,969.23)),
        (V2(stairX.upperBound+0.20,969.23),V2(476.8,969.23))
    ]
    static let quaySign=V2(419.8,1016.31)
    static let bollards:[V2]=[
        V2(407,970.03),V2(418.6,970.03),V2(438.1,970.03),
        V2(452.07,970.03),V2(468.3,970.08)
    ]
    static let lamps:[V2]=[
        V2(402.45,975.30),V2(455.67,972.7),V2(417.82,1015.45),
        V2(447.85,1015.10),V2(474.10,992.1)
    ]
    static let rings:[Float]=[412.7,427.2,438.4,450.2,466.7]
    static let gullFeet:[V3]=[v3(bollards[0],level+0.817),v3(bollards[2],level+0.817),
                              v3(bollards[3],level+0.817)]

    enum End:CaseIterable {case west,east
        var station:Float {self == .west ? 95:161}
        var label:String {self == .west ? "Fish Quay / west":"Fish Quay / east"}
    }

    struct Mouth {
        let centre:V2
        let tangent:V2
        let station:Float
        let width:Float
        var outward:V2 {right(tangent)}
        var sill:V2 {centre+outward*8.62}
        var level:Float {grade(sill.y)+0.095+roadLift}
        let roadLift:Float

        // The sample stations are copied from the unchanged Harbour Road.
        // A CPU check measures the connection against Network itself.
        init(_ end:End) {
            station=end.station;width=4.22
            if end == .west {
                centre=V2(370.34158,1043.4733)
                tangent=V2(0.97726244,0.21203323)
            } else {
                centre=V2(433.22552,1063.2421)
                tangent=V2(0.92636603,0.3766244)
            }
            roadLift=Float(211%7)*0.0018
        }
    }

    struct Sheet {
        let a,b,c,d:V3
        let low,high:V2
        let rim:[V2]

        init(_ a:V3,_ b:V3,_ c:V3,_ d:V3) {
            self.a=a;self.b=b;self.c=c;self.d=d
            let corners=[xz(a),xz(b),xz(c),xz(d)]
            low=corners.reduce(corners[0],simd_min)
            high=corners.reduce(corners[0],simd_max)
            rim=corners
        }

        func height(_ p:V2)->Float? {
            if any(p .< low-0.001) || any(p .> high+0.001) {return nil}
            func interpolate(_ i:V3,_ j:V3,_ k:V3)->Float? {
                let r=xz(j-i),s=xz(k-i),d=p-xz(i)
                let area=cross2(r,s)
                guard abs(area)>0.001 else {return nil}
                let u=cross2(d,s)/area,v=cross2(r,d)/area
                if min(u,v)<(-0.0005) || u+v>1.0005 {return nil}
                return i.y+(j.y-i.y)*u+(k.y-i.y)*v
            }
            return interpolate(a,b,c) ?? interpolate(a,c,d)
        }
    }

    struct Access {
        let end:End
        let mouth:Mouth
        let track:[RoadSample]
        let heights:[Float]
        let sheets:[Sheet]

        var length:Float {track.last!.s}
        var destination:V2 {track.last!.p}
        var shoulders:[(V3,V3)] {
            sheets.indices.dropFirst(3).flatMap { i -> [(V3,V3)] in
                let sheet=sheets[i]
                return [(sheet.a,sheet.b),(sheet.d,sheet.c)].filter { a,b in
                    !FishQuay.insideDeck(xz(a)) && !FishQuay.insideDeck(xz(b))
                }
            }
        }
        func centre(near p:V2)->V2 {
            track.min{distance_squared($0.p,p)<distance_squared($1.p,p)}!.p
        }

        init(_ end:End) {
            self.end=end
            let m=Mouth(end)
            mouth=m
            let start=m.sill
            let keys:[V2]
            if end == .west {
                keys=[start,start+m.outward*6.2,V2(373,1017),V2(376,1002),
                      V2(385.2,992),V2(400.9,992.7)]
            } else {
                keys=[start,start+m.outward*5.7,V2(443.7,1039.0),V2(452.9,1025.9),
                      V2(463.9,1014.4),V2(468.5,1006.0)]
            }
            func tangent(_ i:Int)->V2 {
                if i==0 {return m.outward}
                return unit(keys[min(i+1,keys.count-1)]-keys[max(i-1,0)])
            }
            var points=[start]
            for i in 0..<keys.count-1 {
                let a=keys[i],d=keys[i+1],gap=distance(a,d)
                let b=a+tangent(i)*(gap*0.32),c=d-tangent(i+1)*(gap*0.29)
                let n=max(2,Int(ceil(gap/2.6)))
                for k in 1...n {
                    let t=Float(k)/Float(n),q=1-t
                    points.append(a*(q*q*q)+b*(3*t*q*q)+c*(3*t*t*q)+d*(t*t*t))
                }
            }
            var distanceAlong:Float=0,track=[RoadSample]()
            for i in points.indices {
                if i>0 {distanceAlong+=distance(points[i],points[i-1])}
                let f=i==0 ? m.outward:unit(points[min(i+1,points.count-1)]-points[i-1])
                track.append(RoadSample(p:points[i],f:f,s:distanceAlong))
            }
            self.track=track
            // Keep a long uniform running grade and ease both ends so
            // the loaded van never grounds on a breakover at either lip.
            func eased(_ t:Float)->Float {
                let shoulder:Float=0.10
                if t<shoulder {return t*t/(2*shoulder*(1-shoulder))}
                if t>1-shoulder {return 1-sq(1-t)/(2*shoulder*(1-shoulder))}
                return (t-shoulder*0.5)/(1-shoulder)
            }
            let firstDeck=track.first {point in
                [-3.60,0,3.60].contains {side in
                    FishQuay.insideDeck(point.p+right(point.f)*side)
                }
            }
            let grading=max(32,(firstDeck?.s ?? distanceAlong)-2.20)
            let levels=track.map{mix(m.level,FishQuay.level,eased(sat($0.s/grading)))}
            heights=levels
            func edge(_ i:Int,_ side:Float)->V3 {
                let q=track[i],r=right(q.f)
                let width=mix(m.width,3.46,ease(1.5,9,q.s))
                let across=side*width
                let p=q.p+r*across
                // The pavement inherits the exact camber at the road's
                // outside edge and goes level across the descending lane.
                let lip=(grade(p.y)-grade(start.y))*(1-ease(0,4.5,q.s))
                return v3(p,levels[i]+lip)
            }
            sheets=(0..<track.count-1).map{i in
                Sheet(edge(i,-1),edge(i+1,-1),edge(i+1,1),edge(i,1))
            }
        }
    }

    static let west=Access(.west)
    static let east=Access(.east)
    static let drives=[west,east]
    static let climbBounds=OBB(V2(419,1022),V2(128,82))

    static func insideDeck(_ p:V2)->Bool {
        guard deckBounds.distanceTo(p)<0.002 else {return false}
        return deck.indices.allSatisfy{i in
            let a=deck[i],b=deck[(i+1)%deck.count]
            return cross2(b-a,p-a) >= -0.006
        }
    }

    static func stairs(_ p:V2)->Float? {
        guard stairX.contains(p.x),p.y<quayEdge && p.y>=stairFoot-landingDepth else {return nil}
        let t=Int((quayEdge-p.y)/stairTread)+1
        return level-stairFall*Float(min(t,stairCount))
    }

    /// The same exposed plane supports feet, wheels and the scene camera.
    static func surface(_ p:V2)->Float? {
        guard p.x>357 && p.x<478 && p.y>962 && p.y<1060 else {return nil}
        if insideDeck(p) {return level}
        if let step=stairs(p) {return step}
        if climbBounds.distanceTo(p)<0.01 {
            for branch in drives {
                for sheet in branch.sheets {
                    if let y=sheet.height(p) {return y}
                }
            }
        }
        return nil
    }

    static func seaClearance(_ p:V2)->Float {
        guard p.x>365 && p.x<506 && p.y>939 && p.y<1044 else {return 40}
        if insideDeck(p) || stairs(p) != nil {return -0.55}
        var closest:Float=40
        for i in deck.indices {
            let a=deck[i],b=deck[(i+1)%deck.count],d=b-a
            let q=a+d*sat(dot(p-a,d)/length_squared(d))
            closest=min(closest,distance(p,q))
        }
        let steps=OBB(V2((stairX.lowerBound+stairX.upperBound)*0.5,(quayEdge+stairFoot-landingDepth)*0.5),
                      V2(stairX.upperBound-stairX.lowerBound,quayEdge-stairFoot+landingDepth))
        return min(closest,steps.distanceTo(p))
    }

    static func matches(_ road:Road)->Bool {road.a=="quay0" && road.b=="quay1"}

    static func kerbScale(_ road:Road,_ along:Float,_ side:Float)->Float {
        guard side>0 && matches(road) else {return 1}
        return drives.reduce(1){old,drive in
            min(old,ease(drive.mouth.width,drive.mouth.width+2.45,abs(along-drive.mouth.station)))
        }
    }

    /// Clip an edge to one convex slab. The deck runs anti-clockwise,
    /// while a drive panel can wind either way around the bend.
    static func covered(_ a:V2,_ b:V2,by polygon:[V2])->ClosedRange<Float>? {
        let o=polygon[0],sign:Float=cross2(polygon[1]-o,polygon[2]-o)<0 ? -1:1
        var l:Float=0,r:Float=1
        for i in polygon.indices {
            let p=polygon[i],d=polygon[(i+1)%polygon.count]-p
            let x=sign*cross2(d,a-p),y=sign*cross2(d,b-p)
            if x<0 && y<0 {return nil}
            if (x<0) != (y<0) {
                let t=x/(x-y)
                if x<0 {l=max(l,t)} else {r=min(r,t)}
            }
        }
        return r-l>0.00001 ? l...r:nil
    }

    // Trim retaining walls exactly at the ramp shoulders. Dropping a whole
    // panel at the midpoint leaves a triangular daylight gap at each join.
    static let banks:[(V2,V2)] = {
        var parts=[(V2,V2)]()
        for i in 3..<deck.count {
            let a=deck[i],b=deck[(i+1)%deck.count]
            let covered=drives.flatMap(\.sheets).compactMap{Self.covered(a,b,by:$0.rim)}
                .sorted{$0.lowerBound<$1.lowerBound}
            var u:Float=0
            func add(_ v:Float) {
                if v-u>0.0001 {parts.append((lerp(a,b,u),lerp(a,b,v)))}
            }
            for span in covered {add(span.lowerBound);u=max(u,span.upperBound)}
            add(1)
        }
        return parts
    }()

    static func install(_ c:Catalog) {
        // No seeding is changed. Reserve the private ground only after
        // all existing plots, stalls, parked cars and telephones exist.
        c.reserve(OBB(V2(431.5,991.8),V2(82,44)))
        c.reserve(marketBody)
        c.reserve(office)
        for access in drives {
            for (a,b) in zip(access.track,access.track.dropFirst()) {
                c.reserve(OBB((a.p+b.p)*0.5,V2(7,distance(a.p,b.p)),yawOf(b.p-a.p)))
            }
        }
        c.addWall(office,3.9,level,0,solid:true)
        for p in bollards {c.addWall(OBB(p,V2(0.56,0.56)),0.82,level)}
        for p in lamps {c.addWall(OBB(p,V2(0.40,0.40)),5.10,level)}
        for (a,b) in cornerRails {barrier(c,a,b,0.27,1.04)}
        for (a,b) in wheelStops {barrier(c,a,b,0.24,0.27,3)}
        for offset:Float in [-1.34,1.34] {
            c.addWall(OBB(quaySign+V2(offset,0),V2(0.107,0.10)),1.86,level)
        }
        for (a,b) in banks {
            let n=max(1,Int(ceil(distance(a,b)/2.0)))
            for i in 0..<n {
                let p=lerp(a,b,Float(i)/Float(n)),q=lerp(a,b,Float(i+1)/Float(n))
                let h=c.groundMesh((p+q)*0.5)
                if abs(h-level)>0.55 {
                    let shape=OBB((p+q)*0.5,V2(0.15,distance(p,q)+0.006),yawOf(q-p))
                    c.addWall(shape,max(0.64,abs(h-level)),min(level,h))
                }
            }
        }
        for access in drives {
            for (a,b) in access.shoulders {
                let mid=(a+b)*0.5,base=min(a.y,b.y)
                let outside=xz(mid)+unit(xz(mid)-access.centre(near:xz(mid)))*0.26
                let terrain=c.groundMesh(outside)
                let difference=terrain-mid.y
                let curb=difference < -0.87 ? Float(0.72) : 0.19
                let h=curb+abs(b.y-a.y)
                c.addWall(OBB(xz(mid),V2(0.14,distance(xz(a),xz(b))+0.009),yawOf(xz(b-a))),h,base,
                          difference < -0.87 || difference>0.89 ? 0:3)
            }
        }
        for x in [stairX.lowerBound,stairX.upperBound] {
            let depth=quayEdge-stairFoot+landingDepth
            c.addWall(OBB(V2(x,quayEdge-depth*0.5),V2(0.11,depth)),level-stairLevel+0.93,stairLevel)
        }
    }
    private static func barrier(_ c:Catalog,_ a:V2,_ b:V2,_ thickness:Float,_ height:Float,_ type:Int=0) {
        c.addWall(OBB((a+b)*0.5,V2(thickness,distance(a,b)+0.01),yawOf(b-a)),height,level,type)
    }
}
