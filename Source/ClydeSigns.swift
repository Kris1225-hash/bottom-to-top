import simd

struct ClydeFingerpost {
    enum Arrow:String {
        case turnLeft="←",forward="↑",turnRight="→"
        init(_ inward:V2,_ outward:V2) {
            let across=dot(right(inward),outward)
            self=across < -0.34 ? .turnLeft:across > 0.34 ? .turnRight:.forward
        }
    }
    struct Row {
        let name:String
        let exit:LaneRef
        let arrow:Arrow
    }
    struct Choice {
        let key:String
        let via:LaneRef
        let rows:[Row]
    }
    let choice:Choice
    let along:Float
    let route:LaneRef
    let advance:Float
    let base:V3
    let facing:V2
    var p:V2 {xz(base)}
    var yaw:Float {yawOf(facing)}
    let letter:Float=0.31
    let width:Float=3.58
    let bottom:Float=2.37
    let spacing:Float=0.49
    var top:Float {bottom+Float(choice.rows.count)*spacing+0.07}
    var foot:OBB {OBB(p,V2(repeating:0.27),yaw)}
    var plate:OBB {OBB(p,V2(width,0.24),yaw)}
    var rows:[Row] {choice.rows}

    static let pool=Canting.footprint
    static let hall=OBB(Canting.hall,V2(33,21))
    static let yard=OBB(Canting.yard,V2(108,79))
    static let taxi=OBB(Canting.at(70,48.3),V2(39,22))

    static func elevation(_ c:Catalog,_ p:V2)->Float {c.groundMesh(p)}
    func eye(_ c:Catalog,_ back:Float,_ inner:Bool=false)->(RoadSample,Float) {
        let r=c.world.roads[route.id]
        let offset=inner && r.style.dual ? r.style.width*0.127:r.style.lane
        let m=r.sample(along-back,reverse:route.reverse,offset:-offset)
        return (m,c.world.asphalt(m.p).y+1.24)
    }

    static func choices(_ w:Network)->[Choice] {
        func arm(_ node:String,_ head:String)->LaneRef? {
            w.links[node]?.first{w.head($0)==head}
        }
        guard let street=w.links["west1"]?.first(where:{w.roads[$0.id].code=="CLYDESIDE"}) else {return []}
        let cross=w.head(street)
        var result=[Choice]()
        func add(_ key:String,_ j:String,_ from:String,_ labels:[(String,String)]) {
            guard let back=arm(j,from) else {return}
            let via=back.flipped,r=w.roads[via.id]
            let head=r.sample(r.meters-2,reverse:via.reverse).f
            let rows=labels.compactMap { title,to -> Row? in
                guard let exit=arm(j,to) else {return nil}
                let depart=w.roads[exit.id].sample(7.5,reverse:exit.reverse).f
                return Row(name:title,exit:exit,arrow:Arrow(head,depart))
            }
            if rows.count==labels.count {result.append(Choice(key:key,via:via,rows:rows))}
        }
        add("a8-south","west0","hamilton",[("CANTING BASIN","quay-fitting0"),("PLATERS HALL","quay-fitting0")])
        add("a8-west","west0","west1",[("CANTING BASIN","quay-fitting0"),("PLATERS HALL","quay-fitting0")])
        add("boulevard-west",cross,"west1",[("CANTING BASIN","quay-ferryRd0"),("TRAM WORKS","quay-saw0")])
        add("boulevard-east",cross,"glasgow",[("CANTING BASIN","quay-ferryRd0"),("TRAM WORKS","quay-saw0")])
        add("basin-south","platS","quay-fitting1",[("CANTING BASIN","quay-forgeSt0"),("PLATERS HALL","quay-canting0")])
        add("basin-north","platN","quay-ferryRd0",[("CANTING BASIN","quay-forgeSt6"),("PLATERS HALL","quay-canting5")])
        add("basin-return",cross,"quay-ferryRd0",[("NORTH  M80","quay-saw0"),("TRAM WORKS","quay-saw0")])
        add("tram-entry","tramS","quay-saw0",[("TRAM WORKS","quay-foundry0"),("FINNIE ST","quay-finnie0"),("NORTH  M80","quay-tank0")])
        add("tram-north","tramN","quay-kelvin0",[("TRAM WORKS","quay-foundry6"),("CANTING BASIN","quay-tank0")])
        add("north-exit","west3","quay-kelvin2",[("NORTH  M80","west4")])
        add("north-entry","west3","west4",[("TRAM WORKS","quay-kelvin2")])
        return result
    }
}

extension Catalog {
    private func clydeLamps(_ p:V2)->[V2] {
        let local=Tile(p)
        var poles=[V2]()
        for z in -1...1 {for x in -1...1 {
            for s in world.drawing[local.offset(x,z)] ?? [] {
                let road=world.roads[s.id],a=road.points[s.index]
                guard s.index%6==3,distance_squared(a.p,p)<sq(66),!road.ring else {continue}
                let section=world.surface(road,s.index)
                if !section.urban || section.intersection || section.bridge {continue}
                if let zebra=zebras[road.id],abs(zebra.s-a.s)<5.2 {continue}
                for side:Float in [-1,1] {
                    let lateral=side*(road.style.width*0.5+1.49)
                    if let lamp=roadGuide.lamp(self,road,a,lateral) {poles.append(lamp.p)}
                }
            }
        }}
        return poles
    }

    func clydeSignClearsGround(_ sign:ClydeFingerpost)->Bool {
        let p=sign.p,head=sign.plate
        let district=[ClydeFingerpost.pool,ClydeFingerpost.hall,ClydeFingerpost.yard,ClydeFingerpost.taxi]
        guard district.allSatisfy({$0.penetration(head) < -0.31}),
              !conflictsWithReservation(head,0.20),
              !busy(p,0.28),!isBridge(p),inlet(p)>13,
              world.span(p,margin:0.59)==nil else {return false}
        for shift:Float in [-1.80,-0.89,0,0.89,1.80] {
            let sample=p+head.r*shift
            if world.edgeDistance(sample)<0.89 || isBridge(sample) {return false}
            if sign.base.y+sign.bottom-world.contactY(sample)<2.16 {return false}
        }
        for lateral:Float in [-0.30,0,0.30] {for longitudinal:Float in [-0.30,0,0.30] {
            let u=p+head.r*lateral+sign.facing*longitudinal
            let walk=walkSurfaces[Tile(u,32)]?.contains(where:{$0.height(at:u) != nil})==true
            // The wider Glasgow setts are a ground material, not a
            // pedestrian route. Still exclude actual laid approaches.
            if world.edgeDistance(u)<2.65 || walk || stairCovers(u,0.05) ||
                !clearForFoot(u,0.19) {return false}
        }}
        if driveways.contains(where:{$0.intersects(sign.foot)}) {return false}
        if vehicles.contains(where:{head.penetration($0.box) > -0.7}) {return false}
        if markers.contains(where:{head.distanceTo($0.p)<2.7}) {return false}
        if zebras.values.contains(where:{
            distance_squared(p,$0.p)<sq(9.5) ||
            head.penetration(OBB($0.p,V2($0.half*2+5.7,8),yawOf($0.f))) > -0.4
        }) {return false}
        let local=Tile(p,32)
        for z in -1...1 {for x in -1...1 {
            if (walls[local.offset(x,z)] ?? []).contains(where:{head.penetration($0.shape) > -0.20}) {return false}
        }}
        if abs(groundMesh(p+sign.facing*0.14)-groundMesh(p-sign.facing*0.14))>0.37 {return false}
        return true
    }

    func clydeSignVisible(_ sign:ClydeFingerpost,_ back:Float,_ inner:Bool=false)->Bool {
        clydeSignVisible(sign,back,inner,clydeLamps(sign.p))
    }

    private func clydeSignVisible(_ sign:ClydeFingerpost,_ back:Float,_ inner:Bool,_ poles:[V2])->Bool {
        guard sign.along>back+1 else {return false}
        let (sample,height)=sign.eye(self,back,inner)
        let sight=sign.p-sample.p,d=length(sight)
        guard dot(sample.f,unit(sight))>0.80,dot(sign.facing,-unit(sight))>0.75,
              sign.letter*760/d>7.1 else {return false}
        let aim=sign.base.y+(sign.bottom+sign.top)*0.5
        for x:Float in [-1.28,0,1.28] {
            let target=sign.p+right(sign.facing)*x
            guard clearSight(sample.p,target,height,aim,aerial:true) else {return false}
            let direction=target-sample.p,n=length_squared(direction)
            if poles.contains(where:{u in
                let t=dot(u-sample.p,direction)/n
                return t>0.03 && t<1 && distance_squared(u,sample.p+direction*t)<sq(0.16)
            }) {return false}
        }
        return true
    }

    // A junction can be reached through a short spline segment. Look
    // upstream on the same named road only until the previous decision.
    func clydeApproach(_ choice:ClydeFingerpost.Choice)->[(LaneRef,Float)] {
        let w=world
        let name=w.roads[choice.via.id].code
        var refs=[(choice.via,Float(0))]
        while refs.count<4,let (ref,ahead)=refs.last {
            let road=w.roads[ref.id]
            if ahead+road.meters>=104 {break}
            let back=w.links[w.tail(ref)]?.filter{$0.id != ref.id} ?? []
            guard back.count==1,w.roads[back[0].id].code==name else {break}
            refs.append((back[0].flipped,ahead+road.meters))
        }
        return refs
    }

    func placeClydeSigns() {
        let w=world
        for choice in ClydeFingerpost.choices(w) {
            var found:ClydeFingerpost?
            // Check the near verge first. Give way to another constraint
            // before shifting a sign to the far side.
            for side:Float in [-1,1] {
                for gap:Float in [28,32,24,36,21,41,18,45,16,50,13.5,55,59,64,70] {
                    for (ref,ahead) in clydeApproach(choice) {
                        let road=w.roads[ref.id]
                        let at=road.meters-(gap-ahead)
                        guard at>25 && at<road.meters-3 else {continue}
                        let here=road.sample(at,reverse:ref.reverse)
                        let lamps=clydeLamps(here.p)
                        for offset:Float in [3.16,3.48,3.82,4.15,4.55,4.92,5.40] {
                            let p=here.p+right(here.f)*side*(road.style.width*0.5+offset)
                            let model=ClydeFingerpost(choice:choice,along:at,route:ref,advance:gap,
                                                      base:v3(p,ClydeFingerpost.elevation(self,p)),facing:-here.f)
                            guard !clydeSigns.contains(where:{distance_squared(p,$0.p)<sq(6.0)}),
                                  clydeSignClearsGround(model),
                                  lamps.allSatisfy({model.plate.distanceTo($0)>0.29}),
                                  clydeSignVisible(model,19,false,lamps),
                                  clydeSignVisible(model,24,false,lamps) else {continue}
                            if road.style.dual && !clydeSignVisible(model,19,true,lamps) {continue}
                            found=model;break
                        }
                        if found != nil {break}
                    }
                    if found != nil {break}
                }
                if found != nil {break}
            }
            if let found {clydeSigns.append(found)}
        }
    }
}
