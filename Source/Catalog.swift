import Foundation
import simd

enum Vehicle:Int,CaseIterable,Codable {
    case hatch, coupe, van, rally, taxi, classic, patrol, truck, wren, cairn
    var name:String {["Midge GT","Vesper S","Parcel 83","Marten RX","Harbour Cab","Kestrel ’71","Division 6","Atlas Freight","Wren 24","Cairn Six"][rawValue]}
    var detail:String {["FRONT DRIVE • HATCH","REAR DRIVE • SPORT","DIESEL • COURIER","ALL WHEEL • RALLY","HYBRID • CAB","REAR DRIVE • CLASSIC","INTERCEPTOR","HAULAGE","LOW ENTRY • MIDIBUS","TWIN TURBO • STRAIGHT SIX"][rawValue]}
    var maxSpeed:Float {[43,66,36,55,44,52,59,31,26,CairnSix.maximumSpeed][rawValue]}
    var power:Float {[10.7,16.9,7.2,14,9.6,12.2,15.4,5.6,5.1,CairnSix.power][rawValue]}
    var grip:Float {[1.06,1.13,0.85,1.22,1,0.89,1.12,0.78,0.91,1.18][rawValue]}
    var turn:Float {[1.1,0.96,0.85,1.12,1,0.92,1,0.74,0.81,0.99][rawValue]}
    var mass:Float {[1,1.25,1.9,1.3,1.48,1.6,1.53,2.6,2.54,1.54][rawValue]}
    var width:Float {[1.85,2.02,2.08,1.96,1.93,2.02,1.97,2.34,2.36,CairnSix.width][rawValue]}
    var length:Float {[3.94,4.6,5.35,4.22,4.68,4.92,4.75,7.2,7.36,CairnSix.length][rawValue]}
    var height:Float {[1.57,1.27,2.45,1.52,1.69,1.42,1.54,3.22,3.155,CairnSix.height][rawValue]}
    var tone:Float {[1.03,1.24,0.76,1.16,0.92,0.8,1.07,0.62,0.67,1.15][rawValue]}
    var paint:Int {[0xef492d,0xffb526,0xe9dfbd,0x38a7bc,0x20333c,0x7bb48d,0xe5edf0,0xc54938,0xf9ae33,CairnSix.factoryColour][rawValue]}
}
// All dimensions are measured on the near Blender body. Hinge, leading
// rake and latch line differ even on vehicles that share seat furniture.
struct DoorShape {
    func pivot(_ side:Float)->V3 {V3((x-0.049)*side,belt,hinge)}
    func leaf(_ root:Basis,_ side:Float,_ open:Float)->Basis {
        let h=pivot(side)
        return root.moved(h,-side*open).moved(-h)
    }

    let vehicle:Vehicle
    let x,back,hinge,top,sill,belt,roof:Float
    var swing:Float {hinge-back}
    var tall:Bool {vehicle == .van || vehicle == .truck || vehicle == .wren}
    init(_ v:Vehicle) {
        vehicle=v
        switch v {
        case .hatch:(x,back,hinge,top,sill,belt,roof)=(0.865,-0.327,0.714,0.126,0.277,0.856,1.428)
        case .coupe:(x,back,hinge,top,sill,belt,roof)=(0.915,-0.418,0.698,0.170,0.217,0.774,1.086)
        case .van:(x,back,hinge,top,sill,belt,roof)=(0.985,0.523,1.221,1.203,0.494,1.173,2.284)
        case .rally:(x,back,hinge,top,sill,belt,roof)=(0.867,-0.343,0.797,0.176,0.311,0.894,1.306)
        case .taxi:(x,back,hinge,top,sill,belt,roof)=(0.915,-0.170,0.855,0.552,0.312,0.947,1.438)
        case .classic:(x,back,hinge,top,sill,belt,roof)=(0.895,-0.790,0.157,-0.349,0.309,0.853,1.269)
        case .patrol:(x,back,hinge,top,sill,belt,roof)=(0.918,-0.280,0.818,0.363,0.284,0.868,1.298)
        case .truck:(x,back,hinge,top,sill,belt,roof)=(1.14,2.025,3.017,3.017,1.206,1.843,2.586)
        case .wren:(x,back,hinge,top,sill,belt,roof)=(1.154,1.959,3.031,3.031,0.510,1.176,2.322)
        case .cairn:(x,back,hinge,top,sill,belt,roof)=CairnSix.door
        }
    }
}
let paints=[0xd52e31,0xffb637,0xdee9ec,0xa2bcd4,0x295275,0x43c7bd,0x23423b,0x252732,0xb15a74,0x6b6589,0xf35c36,0x5090bd,0xe8d1a2]
struct Parked:Codable {
    var id:Int
    var p:V2
    var yaw:Float
    var model:Vehicle
    var color:Int
    var hp:Float=100
    var rim:Int?
    var wear:PanelWear?
    var storey:MultiStorey.Support?
    var box:OBB {OBB(p,V2(model.width,model.length),yaw)}
}
enum SiteType:String,Codable {
    case job, drop, switchbox, garage, postcard, finish, tower, port, cache, record, vault, sprint, board, studio, sound
    var range:Float {
        switch self {
        case .garage,.sprint,.port:return 6
        case .drop:return 4.5
        case .tower:return 4
        case .studio:return 1.88
        default:return 3.2
        }
    }
}
struct Site {
    let id:String
    let type:SiteType
    let title:String
    let p:V2
    let yaw:Float
    let story:Int
    var radius:Float {type.range}
}
enum Feature:Int {
    case cottage,city,mill,office,croft,garage,lighthouse,pub,tower,station,windmill,stone,chimney,castle,silo,pylon,arch,works,warehouse,chapel,bridge,stadium,pier,tree,pine,oak,rock,phone,sculpture,crane,monument,dish,beacon,shed,canopy,cliff,keepTower,bandstand,service,cathedral,wheal
}
struct Lot {
    var kind:Feature
    var p:V2
    var yaw:Float
    var size:V3
    var seed:Int
    var sign:String=""
    var height:Float=0
    var canopyScale:Float=0
    var basketLift:Float?
    var keepsSkyline=false
    var northernFacade:NorthernFacade?
    var onArcade:Bool {
        abs(p.y-8574.3)<0.5 && abs(p.x-5430)<20 && (kind == .office || kind == .city)
    }
    var body:OBB {OBB(p,V2(size.x,size.z),yaw)}
}
struct Wall {
    var shape:OBB
    var maxHeight:Float
    var base:Float
    var solid:Bool=false
    var lampID:Int?=nil
    var screensCamera:Bool {solid || type==0 || type==9 || type==10 || type==11}
    var type:Int // 0 building, 1 island, 2 tree, 3 vehicle barrier, 4 equipment, 5 street furniture, 6 household items, 7 Redway, 8 highway sign, 9 Steel Valley, 10 rail boundary, 11 steel stock, 13 recovery yard fittings, 14 coast book and boundary
}
struct Landmark {
    let name:String
    let p:V2
    let level:Int
}
final class Catalog {
    let world:Network
    var tiles=[Tile:[Lot]]()
    var aprons=[Tile:[Forecourt]]()
    var cairnSheetFloors=[Forecourt]()
    var stairFlagstones=[Tile:[StairFlagstones]]()
    var cornishFootways=[Tile:[Forecourt]]()
    private(set) var shillingYard:ShillingYard?
    private(set) var keastLane:KeastLane?
    var zebras=[Int:Zebra]()
    var zebraTiles=[Tile:[Zebra]]()
    var stands=[Tile:[StreetStand]]()
    var planters=[Tile:[TownPlanter]]()
    private(set) var miltonBoulevards=MiltonBoulevards()
    private(set) var breakawayPoles=[Int:MiltonLamp]()
    private(set) var mooringGardens=MiltonBoulevards()
    private(set) var mkReturns=MKReturns()
    private(set) var harbourStop:HarbourStop?
    private(set) var wickPost:WickPost.Layout?
    private(set) var paperPlaces=[PaperPlace]()
    private(set) var halfBoard:HalfBoard?
    private(set) var biscuitSites=[BiscuitSite]()
    private(set) var ragStalls=[RagStall]()
    private(set) var ragStallTiles=[Tile:[RagStall]]()
    var household=[Tile:[HouseholdItem]]()
    private var redways=false,riverStreet=false
    var redwayProps=[Tile:[Redway.Prop]]()
    var redwayWalks=[Redway.Walk]()
    var gardenRoutes=[Redway.GardenRoute]()
    var roadGuide=RoadGuide()
    var clydeSigns=[ClydeFingerpost]()
    let steel:SteelValley
    let haul:TowPath
    private(set) var keeper:HeadKeeper!
    var recoveryLots=[Tile:[RecoveryLot]]()
    let pastures=PastureCache()
    private(set) var walkSurfaces=[Tile:[Forecourt]]()
    private var terraces=[Tile:[SiteLevel]]()
    private var contourLimit=[Tile:Int]()
    var walls=[Tile:[Wall]]()
    var markers=[Site]()
    var grid=[GridCourse]()
    var kelham=MeltShop(level:0)
    var yards=[Tile:[YardItem]]()
    var millCourts=[Tile:[MillCourt]]()
    var millStock=[Tile:[YardItem]]()
    var motorwayEntries=[Int:MotorwayEntry]()
    var lookup=[String:Int]()
    var vehicles=[Parked]()
    var landmarks=[Landmark]()
    var lanterns=[V3]()
    var walks=[HeritageWalk]()
    var bells=[V2]()
    private(set) var windingHouse=V2.zero
    static let wheelRate:Float=0.92
    var studios=[BroadcastRoom]()
    var equipment=[Site]()
    var growers=[Site]()
    var driveways=[ServiceLane]()
    var start:V2=V2(-7.9,8)
    var kiosk:V2=V2.zero
    let carID=0
    var theftID=0
    private var reserved=[OBB]()
    private var reservedMap=[Tile:[OBB]]()
    private var adjusted=[OBB]()
    private var occupied=[Tile:[OBB]]()
    private var sequence=200
    init(_ w:Network) {
        world=w;steel=SteelValley(w);haul=TowPath(w)
        configure()
        offshore()
        let before=sequence
        sequence=240_000
        offshore(isles:true)
        sequence=before
        driveways=markers.filter{$0.type == .garage}.map{ServiceLane(w,$0)}
        populate()
        districtMotors()
        // The cathedral fits an open parcel behind the old terraces.
        // Reserve it after seeding the town so existing parking survives.
        let close=V2(326,1548)
        lot(.cathedral,close,pi+0.2,V3(27,46,49))
        landmarks.append(Landmark(name:"Truro Cathedral",p:close,level:2))
        // Include relocated landmarks for later grass, fences and shrubs.
        for plot in adjusted {reserve(plot)}
        if w.districts.contains(where:{$0.id=="scilly"}) {
            reserve(IslandStrip.limits)
            reserve(IslandStrip.outcrop)
            addWall(OBB(IslandStrip.watch,V2(8.4,7.4)),10,IslandStrip.h-1)
            IslandStrip.fence {a,b in
                let p=(a+b)*0.5
                addWall(OBB(p,V2(0.19,distance(a,b)+0.04),yawOf(b-a)),2.17,IslandStrip.h-0.2)
            }
        }
        for walk in walks {layPath(walk)}
        for lane in driveways {workshopDrive(lane)}
        // Preserve the original reservations so neighbouring lots and
        // parked vehicles remain in the same places in older road books.
        for (id,n) in [("fuse",Float(7)),("card8",Float(4))] {
            guard let i=lookup[id] else {continue}
            let m=markers[i]
            markers[i]=Site(id:m.id,type:m.type,title:m.title,p:m.p+dir(m.yaw)*n,yaw:m.yaw,story:m.story)
        }
        for room in studios {
            if room.id=="tideStudio" {studioForecourt(room)}
            lookup[room.id]=markers.count
            markers.append(Site(id:room.id,type:.studio,title:room.name+" studio",p:room.point(-1.3,-0.72),yaw:room.yaw,story:-1))
        }
        if let tide=studios.first(where:{$0.id=="tideStudio"}) {
            mark("fieldwork",.job,"Iron and bronze",tide.point(3.4,7.21),tide.yaw+pi,10)
        }
        for walk in walks {
            let yaw=walk.building.yaw
            let station=walk.record-dir(yaw)*Site.tripodGap
            mark(walk.key,.sound,walk.close ? "Truro bells":"Wheal South",station,yaw+pi,10)
        }
        for m in markers where m.fixture != nil {
            if m.type != .postcard {equipment.append(m)}
            let card=m.type == .postcard
            let size=card ? V2(1.02,0.12):m.type == .switchbox ? V2(1.07,0.62):V2(1.11,0.92)
            addWall(OBB(m.p,m.type == .sound ? V2(1.12,0.96):size,m.yaw),card ? 1.46:m.type == .sound ? 1.83:1.58,contactY(m.p),4)
        }
        growers=markers.filter{$0.story==12 && $0.id.hasPrefix("scilly/")}
        for m in growers {
            marketPaving(m)
            let p=m.till
            addWall(OBB(p,V2(2.08,0.76),m.yaw),1.07,contactY(p))
        }
        // Rails and the boarding line share the rendered ramp trajectory.
        for span in w.linkspans {
            let joints=span.joints(span.railEnd,3,false)
            for (d,next) in zip(joints,joints.dropFirst()) {
                let a=span.center(d),b=span.center(next)
                let length=distance(a,b)
                for sign:Float in [-1,1] {
                    let p=(a+b)*0.5+right(span.bow)*(sign*4.15)
                    let opening=span.railGap(sign,(d+next)*0.5)
                    addWall(OBB(p,V2(0.21,length+0.05),yawOf(b-a)),opening ? 0.28:1.03,span.height(d),opening ? 3:0)
                }
            }
            addWall(OBB(span.center(Linkspan.toe+0.03),V2(8.26,0.14),yawOf(span.bow)),0.32,Linkspan.deck)
        }
        for landing in w.landings {
            landing.obstacles {shape,h,y in addWall(shape,h,y,5)}
        }
        if w.jetty(.tresco) != nil {SoundWatch.install(self)}
        Coinage.install(in:self)
        FirthBank.install(self)
        dressStreets()
        paintCrossings()
        timeBeams()
        finishKelham()
        addDisplays()
        plantHighStreets()
        placeYardProps()
        // Place paths last so the existing road layout, shopfronts,
        // parking IDs and procedural planting are unchanged.
        redways=true
        Redway.install(self)
        var guide=RoadGuide()
        guide.build(self)
        roadGuide=guide
        for board in guide.signs {
            reserve(board.footprint)
            for foot in board.obstacles {addWall(foot,board.height+1.4,board.root.y-1.4,8)}
        }
        // Append after creating every legacy parking space and sign.
        riverStreet=true
        steel.install(self)
        layCourts()
        installCallboxes()
        installLifts()
        installVane()
        for kind in [true,false] {
            let lot=RecoveryLot(self,kind)
            lot.install(self)
            recoveryLots[Tile(lot.mid),default:[]].append(lot)
        }
        keeper=HeadKeeper(self)
        keeper.install(self)
        installCornishBanks()
        PennyBank.install(self)
        shillingYard=ShillingYard(self)
        shillingYard?.install(self)
        keastLane=KeastLane(self)
        keastLane?.install(self)
        PennyBank.sites(self)
        Canting.install(self)
        Canting.streets(self)
        Platers.install(self)
        TramWorks.install(self)
        Doocot.register(self)
        MultiStorey.install(self)
        ComfortZone.install(self)
        CodShop.install(self)
        layStairFlagstones()
        placeYardProps(clyde:true)
        LongStay.install(self)
        CairnSheets.install(self)
        // Every plot and terrain modifier must be present for the LOD survey.
        halfBoard=HalfBoard(w)
        halfBoard?.install(in:self)
        protectFoundations()
        placeClydeSigns()
        miltonBoulevards=MiltonBoulevards.make(self)
        breakawayPoles=Dictionary(uniqueKeysWithValues:miltonBoulevards.tiles.values.flatMap(\.lamps).map{($0.poleID,$0)})
        miltonBoulevards.reserveStreetFurniture(self,breakaway:true)
        ComfortZone.jobSites(self)
        mooringGardens=MooringGarden.make(self)
        mooringGardens.reserveStreetFurniture(self)
        mkReturns=MKReturns.make(self)
        paperPlaces=PaperRoute.places(self)
        PaperRoute.installWalls(paperPlaces,in:self)
        biscuitSites=BiscuitSites.places(self)
        BiscuitSites.install(biscuitSites,in:self)
        ragStalls=RagMarket.install(in:self)
        ragStallTiles=Dictionary(grouping:ragStalls,by:{Tile(xz($0.origin))})
        FishQuay.install(self)
        SaleRoom.install(self)
        harbourStop=HarbourStop(self)
        SaleRoom.jobs(self)
        harbourStop?.install(in:self)
        // The lay-by uses the surveyed gap on the verge. Install it last so
        // existing garages, car IDs and deterministic plot selections survive.
        if let post=WickPost.Layout(self) {
            wickPost=post
            installWickPostLayby(post)
            for (foot,h) in zip(post.postFeet,post.footHeights) {
                addWall(foot,1.45-h,post.face.p.y+h,5)
            }
        }
    }
    func site(_ id:String)->Site { markers[lookup[id]!] }
    func reserve(_ shape:OBB) {
        reserved.append(shape)
        let t=Tile(shape.p)
        let pad=Int(ceil((max(shape.half.x,shape.half.y)+24)/Tile.side))
        for j in -pad...pad {for i in -pad...pad {reservedMap[t.offset(i,j),default:[]].append(shape)}}
    }
    func conflictsWithReservation(_ b:OBB,_ gap:Float)->Bool {
        reservedMap[Tile(b.p)]?.contains{$0.penetration(b) >= -gap} == true
    }
    func busy(_ p:V2,_ radius:Float)->Bool {
        let t=Tile(p)
        if let list=reservedMap[t],list.contains(where:{$0.distanceTo(p)<radius}) {return true}
        if let list=occupied[t],list.contains(where:{$0.distanceTo(p)<radius}) {return true}
        return false
    }
    @discardableResult func mark(_ id:String,_ type:SiteType,_ title:String,_ p:V2,_ yaw:Float=0,_ story:Int = -1)->V2 {
        lookup[id]=markers.count
        markers.append(Site(id:id,type:type,title:title,p:p,yaw:yaw,story:story))
        let r:Float=type == .garage ? 18:10
        reserve(OBB(p,V2(r,r),yaw))
        return p
    }
    func addWall(_ b:OBB,_ h:Float,_ base:Float,_ type:Int=0,solid:Bool=false,lampID:Int?=nil){
        let t=Tile(b.p,32)
        let pad=Int(ceil((length(b.half)+6)/32))
        for j in -pad...pad {for i in -pad...pad {walls[t.offset(i,j),default:[]].append(Wall(shape:b,maxHeight:h,base:base,solid:solid,lampID:lampID,type:type))}}
    }
    // Keep the random draws for footprints and neighbours stable. Wall height
    // is assigned separately, from the built form of the local high street.
    static func envelope(_ kind:Feature,_ p:V2,_ dims:V3,_ key:Int,_ special:Bool)->V3 {
        var size=dims
        let z=p.y
        let roll=(key &* 17 + 23)%13
        let trim=Float(key%5)*0.098
        let two:Float=5.84+trim,three:Float=8.45+trim
        let house=roll<8 ? two:three
        if kind == .city || kind == .office {
            if Canting.here(p,91) && z>22200 {size.y=12.34+trim}
            else if p.x < -11000 {size.y=two}
            else if p.x < -3500 {size.y=special ? 17.1:roll<4 ? two:three}
            else if z<2500 {size.y=house}
            else if z<7850 {size.y=roll==0 ? 11.3:house}
            else if z<9430 {
                if special {size.y=min(dims.y, dims.x>50 ? 23:32)}
                else {
                    let centre=abs(p.x-5490)<180 && abs(z-8570)<355
                    let floors=centre && roll==0 ? 6:(centre ? 3+key%2:2+key%2)
                    size.y=Float(floors)*3.34+trim
                }
            } else if z<12800 {size.y=house}
            else if z<20250 {size.y=roll<3 ? 11.7+trim:house}
            else if z<25000 {size.y=roll<3 ? 12.1+trim:three}
            else if z>31400 {size.y=4.6+trim}
            else {size.y=house}
        } else if kind == .croft || kind == .cottage {
            if p.x < -11000 || (p.x > -3500 && z>25400) {size.y=3.35+Float(roll%4)*0.38}
            else {size.y=min(6.32,max(4.82,size.y))}
        }
        return size
    }
    func lot(_ kind:Feature,_ p:V2,_ yaw:Float,_ dimensions:V3,_ sign:String="",solid:Bool=true,special:Bool=true,ground:Float?=nil,reservation:V2?=nil,
             seed fixedSeed:Int?=nil,keepsSkyline:Bool=false,northernFacade:NorthernFacade?=nil) {
        if fixedSeed==nil {sequence+=1}
        let seed=fixedSeed ?? sequence
        var size=Catalog.envelope(kind,p,dimensions,seed,special)
        // Keep the original parcel for seeded scatter and parking even
        // when a landmark is offset or a return wall needs trimming.
        let centre=reservation ?? p
        let parcel=OBB(centre,V2(size.x,size.z),yaw)
        let parcelKey=Tile(centre)
        if !special && kind.hasFoundation,let earlier=occupied[parcelKey] {
            var inset:Float=0
            for shape in earlier where length_squared(shape.p-p)<sq(length(parcel.half)+length(shape.half)) {
                let cut=parcel.penetration(shape)
                if cut>0 {inset=max(inset,min(cut+0.35,0.9))}
            }
            size.x-=2*inset;size.z-=2*inset
        }
        let h=ground ?? siteDatum(kind,p,size,yaw)
        // A plot is reserved and graded from the road. Give the whole
        // building its final facing before siting signs, doors and aprons.
        let backToMotorway:Bool
        if !special && Canting.here(p,91) && (kind == .city || kind == .office) {
            let near=world.nearest(p)
            backToMotorway=near.id>=0 && world.roads[near.id].style == .motorway && near.edge<30
        } else {backToMotorway=false}
        let facing=northernFacade?.turnsAway==true || backToMotorway ? angle(yaw+pi):yaw
        let obj=Lot(kind:kind,p:p,yaw:facing,size:size,seed:seed,sign:northernFacade?.home==nil ? sign:"",
                    height:h,keepsSkyline:keepsSkyline,northernFacade:northernFacade)
        let body=obj.body
        let key=Tile(p)
        for k in -1...1 {for j in -1...1 {occupied[parcelKey.offset(j,k),default:[]].append(parcel)}}
        if !special && (MultiStorey.replaces(p,kind) || ComfortZone.replaces(p,kind) || CodShop.replaces(p,kind)) {return}
        // The access routes to the Clyde cross a few older tree belts.
        // Keep their survey reservations, never the trunks in a live lane.
        if (kind == .oak || kind == .pine || kind == .tree),Canting.here(p),
           world.edgeDistance(p)<2.54,world.plotEdge(p)>=2.5 {return}
        // Retain the lot reservation so a dock change cannot move a later
        // parked car or reshuffle a player's saved district.
        if !special && world.span(p,margin:length(body.half)+0.5) != nil {return}
        if !special && driveways.contains(where:{$0.intersects(body)}) {return}
        if !special && IslandStrip.clear(body) {return}
        if kind == .pier && world.span(p,margin:6) != nil {
            reserve(OBB(p,V2(size.x+5,size.z+5),yaw))
            return
        }
        tiles[key,default:[]].append(obj)
        if kind.hasFoundation {gradeSite(obj)}
        if kind == .lighthouse {lanterns.append(LighthousePlan(obj).lantern)}
        if kind == .cathedral || kind == .keepTower {bells.append(p)}
        if kind == .wheal {windingHouse=p}
        if kind == .wheal || kind == .cathedral {walks.append(HeritageWalk(obj,world))}
        if !special || (kind == .station && sign != "TIDE FM") {connectPavement(obj,key)}
        if solid {
            let tree = kind == .tree || kind == .pine || kind == .oak
            if sign=="FORGE 06" {addKelham(obj)}
            else if kind == .station {addStudio(obj)}
            else if kind == .wheal || kind == .cathedral {wallsOfMonument(obj)}
            else if tree {addWall(OBB(p,V2(repeating:0.56)),size.y,h,2)}
            else if obj.frontage?.tenement==true {closeWalls(obj)}
            else {addWall(body,size.y,h)}
        }
        if special {
            reserve(OBB(centre,V2(size.x+5,size.z+5),yaw))
            if reservation != nil {adjusted.append(body)}
        }
    }
    @discardableResult func park(_ kind:Vehicle,_ p:V2,_ yaw:Float,_ color:Int?=nil)->Int {
        let id=vehicles.count
        let car=Parked(id:id,p:p,yaw:yaw,model:kind,color:color ?? kind.paint)
        vehicles.append(car)
        reserve(OBB(p,V2(kind.width+2.2,kind.length+2.5),yaw))
        return id
    }
    func roadside(_ key:String,_ along:Float,_ side:Float)->(V2,Float) {
        let a=world.place(key,along,side)
        return (a.p,yawOf(a.f))
    }
    func configure() {
        let w=world
        func rs(_ key:String,_ s:Float,_ x:Float)->(V2,Float){roadside(key,s,x)}
        func landmark(_ name:String,_ p:V2,_ level:Int=1){landmarks.append(Landmark(name:name,p:p,level:level))}
        func post(_ key:String,_ s:Float,_ x:Float,_ name:String) {
            let (p,y)=rs(key,s,x);_=mark("card"+String(markers.filter{$0.type == .postcard}.count),.postcard,name,p,y)
        }
        func workshop(_ key:String,_ s:Float,_ x:Float,_ name:String) {
            let (p,y)=rs(key,s,x)
            let yaw=y+(x<0 ? pi/2:-pi/2)
            _=mark("shop"+String(markers.filter{$0.type == .garage}.count),.garage,name,p,yaw)
            lot(.garage,p-dir(yaw)*10,yaw,V3(15,5,8),name)
        }
        func on(_ id:String,_ type:SiteType,_ title:String,_ key:String,_ s:Float,_ x:Float,_ story:Int) {
            let (p,y)=rs(key,s,x);_=mark(id,type,title,p,y,story)
        }
        reserve(OBB(V2(-3,13),V2(25,32)))
        park(.hatch,V2(-5.38,15.5),0)
        park(.van,V2(7.5,24),-0.14,0x389896)
        park(.classic,V2(8.4,33),-0.2)
        park(.coupe,V2(-12,49),0.45,0xf9b62b)
        kiosk=mark("reel",.job,"Dead air",V2(-9.9,12),0,0)
        lot(.pub,V2(-20.2,16),pi/2,V3(17,5.9,13),"THE LAST STOP")
        lot(.lighthouse,V2(17,-13),-0.25,V3(7,24,7),"LIZARD")
        lot(.cottage,V2(29,-8),-0.45,V3(12,5,9),"COASTGUARD")
        lot(.tower,V2(-49,-6),0,V3(5,27,5))
        lot(.station,V2(22,50),-pi/2,V3(19,5,10),"SOUTHWAVE")
        lot(.phone,V2(-8,27),pi,V3(1.15,2.5,1.15))
        lot(.monument,V2(7.6,4),pi,V3(1.2,2.9,1.2),"THE LIZARD")
        landmark("Lizard Point",V2(17,-13),2)
        _=mark("westTape",.drop,"Kynance slipway",w.nodes["surf1"]!+V2(1,8),0,0)
        _=mark("eastTape",.drop,"The cliff studio",w.nodes["east1"]!+V2(-8,2),0,0)
        lot(.dish,w.nodes["east1"]!+V2(-21,6),2.4,V3(8,12,8))
        lot(.station,w.nodes["surf1"]!+V2(0,23),pi,V3(15,5,9),"TIDE FM")
        lot(.pier,V2(-401,257),pi/2,V3(9,1,82),"",solid:false)
        landmark("Kynance Wharf",w.nodes["jetty1"]!)
        workshop("downs",60,-10,"TIN CAN")
        post("lizard",0,-31,"Land’s edge")
        post("church",62,12,"Serpentine")
        let (tin,ty)=rs("downs",5,40)
        lot(.chimney,tin,ty,V3(7,29,7))
        lot(.wheal,tin+V2(14,1),ty,V3(17,12.5,11),"WHEAL SOUTH")
        let (c,cy)=rs("helstonn",51,-33)
        lot(.chapel,c,cy,V3(13,10,24))
        landmark("St Michael’s",c)
        on("toll",.job,"Borrowed time","truron",80,-8,1)
        on("safe",.drop,"Moorland lock-up","tamar",38,-9,1)
        let safe=site("safe")
        lot(.garage,safe.p-right(dir(safe.yaw))*12,safe.yaw+pi/2,V3(12,5,8),"NO QUESTIONS")
        let (red,ry)=rs("truron",89,-6.6)
        park(.rally,red,ry)
        park(.coupe,w.nodes["quay2"]!+V2(-6,-4),0,0x8e243e)
        for n in 0..<4 {lot(.windmill,V2(965+Float(n)*80,1690+Float(n%2)*83),0.7,V3(5,53,5))}
        for (k,s) in [("tamar",Float(36)),("moor",Float(110)),("tor",Float(33))] {
            let (u,yaw)=rs(k,s,-26)
            let base=k=="tamar" ? u-right(dir(yaw))*12:u
            // Broad, weathered tor layers. The first one sits by the
            // lock-up. Keep it below the eaves and leave its footprint.
            let top:Float=k=="tamar" ? 3.74:k=="moor" ? 5.36:4.34
            lot(.stone,base,yaw,V3(8,top,6),reservation:base==u ? nil:u)
        }
        post("moor",40,-16,"Dartmoor mist")
        workshop("exetern",151,-11,"RED SOIL")
        let (stones,_)=rs("stones",0,-49)
        landmark("Stone circle",stones,2)
        for i in 0..<17 {
            let a=Float(i)*tau/17
            lot(.stone,stones+dir(a)*14,a,V3(2.6,5.6,1.9))
            if i%4 != 0 {lot(.arch,stones+dir(a+pi/17)*13.8,a+pi/17,V3(6,1.25,2.1),"",solid:false,ground:w.terrain(stones)+5.2)}
        }
        post("stones",0,-24,"Standing room")
        on("dash",.sprint,"Chalk run","amesburyn",80,-2,2)
        on("gateA",.record,"River split","marl",0,0,2)
        _=mark("gateB",.record,"Forest split",V2(4460,5590),0,2)
        on("timing",.record,"Vale timing line","vale",34,0,2)
        let (ox,yaw)=rs("oxfordn",67,-46)
        lot(.chapel,ox,yaw,V3(18,18,32))
        lot(.keepTower,ox+V2(-17,1),yaw,V3(11,35,11))
        post("oxfordn",64,-16,"Dreaming spires")
        workshop("bicester",-67,11,"BICESTER MOTORS")
        on("wire",.job,"Grid failure","h8n",55,-11,3)
        _=mark("gridWest",.switchbox,"West relay",V2(5211,8554),pi/2,3)
        _=mark("gridEast",.switchbox,"East relay",V2(5648,8771),-pi/2,3)
        on("gridFinish",.drop,"The roof feed","h4n",55,11,3)
        for (i,p) in [V2(5211,8554),V2(5648,8771)].enumerated(){
            let s:Float=i==0 ? 1:-1
            lot(.dish,p+V2(14*s,0),-s*pi/2,V3(8,15,8))
            lot(.shed,p+V2(6*s,14),pi,V3(11,4,5))
            reserve(OBB(p-V2(s*9,0),V2(26,13)))
        }
        lot(.office,V2(5538,8470),pi,V3(103,12,52),"THE CENTRE")
        lot(.office,V2(5520,8562),pi,V3(56,52,43),"VOLT")
        lot(.office,V2(5590,8562),pi,V3(43,69,36),"")
        lot(.stadium,V2(5310,8310),0,V3(116,19,87),"MK ARENA")
        landmark("The Centre",V2(5538,8470),2)
        for k in 0..<5 {let p=V2(5140-Float(k)*8,8680+Float(k%2)*7);lot(.sculpture,p,-0.6+Float(k),V3(1,1.63,3))}
        _=mark("cows",.postcard,"Concrete herd",V2(5140,8675))
        workshop("h5n",71,-12,"V6 AUTO")
        park(.coupe,V2(5442,8370),0.1,0x8bdc80)
        park(.rally,V2(5418,8896),pi)
        park(.taxi,V2(5682,8697),pi)
        post("leicester",92,-18,"Motorway miles")
        for k in 0..<5 {
            let (p,y)=rs("soar",Float(k)*72,-126-Float(k%2)*84)
            lot(.silo,p,y,V3(41,55,41))
        }
        workshop("sherwood",-152,-14,"PIT LANE")
        on("metal",.job,"Hot metal","sheffieldn",66,-9,4)
        _=mark("yardKey",.vault,"Furnace office",V2(4704,13558),pi,4)
        lot(.works,V2(4703,13580),pi,V3(30,9,26),"FORGE 06")
        lot(.chimney,V2(4729,13585),0,V3(5,46,5))
        lot(.chimney,V2(4738,13585),0,V3(5,52,5))
        landmark("Kelham Works",V2(4703,13580),2)
        theftID=park(.classic,V2(4721,13548),pi/2,0xff6e28)
        _=mark("getaway",.cache,"The copper Kestrel",vehicles[theftID].p,pi/2,4)
        on("buyer",.drop,"Leeds breakers","leeds",100,-13,4)
        let buyer=site("buyer")
        lot(.warehouse,buyer.p-right(dir(buyer.yaw))*15,buyer.yaw+pi/2,V3(22,7,11),"YORK TRADE")
        for i in 0..<4 {
            let p=V2(4940+Float(i)*24,13395)
            lot(.silo,p,0,V3(17,21,17))
        }
        lot(.crane,V2(4977,13301),0.52,V3(5,43,5))
        post("furnace",-56,-12,"Steel sunsets")
        workshop("wetherby",32,-14,"NORTHBOUND")
        let (dales,dy)=rs("bowes",-60,-67)
        lot(.castle,dales,dy,V3(35,18,27))
        landmark("Bowes Keep",dales)
        post("bowes",0,-19,"Norman stones")
        on("passJob",.job,"High water","greta",69,-8,5)
        _=mark("passTrail",.record,"Smuggler’s ridge",w.nodes["ridge3"]!,0,5)
        on("passRoad",.record,"The A66 crest","summit",0,0,5)
        on("passDrop",.drop,"Eden rescue hut","eden",60,-8,5)
        workshop("penrithn",92,-12,"M6 REPAIRS")
        post("gretna",80,-16,"Across the line")
        for n in 0...6 {
            let (p,y)=rs("beattock",Float(n)*75,-113-Float(n%3)*84)
            lot(.windmill,p,y,V3(5,64,5))
        }
        lot(.crane,V2(833,22739),0,V3(5,56,5))
        lot(.crane,V2(758,22720),0.6,V3(5,49,5))
        workshop("glasgow",103,-15,"CLYDE SIDE")
        let (st,sy)=rs("stirling",-51,-98)
        lot(.castle,st,sy,V3(48,25,30))
        landmark("Stirling Castle",st,2)
        post("stirling",32,-29,"The old crown")
        workshop("perthn",114,-11,"THE BOTHY")
        on("listen",.job,"The quiet mile","pitlochry",35,-8,6)
        on("deer",.record,"Forest gate","blair",0,0,6)
        on("ridgeLine",.drop,"Summit receiver","pass",47,-9,6)
        let relay=site("ridgeLine")
        lot(.tower,relay.p-right(dir(relay.yaw))*11,relay.yaw,V3(5,32,5))
        park(.rally,w.nodes["pitlochry"]!+V2(-7,-7),-0.6,0xec483a)
        post("pass",3,-18,"Cloud line")
        post("loch",62,21,"The mirror")
        workshop("aviemore",43,-11,"SPEY SERVICE")
        let (cs,csy)=rs("nesss",-60,41)
        lot(.castle,cs,csy,V3(37,21,24))
        landmark("Inverness Castle",cs)
        landmark("Kessock Bridge",V2(800,31400),2)
        post("black",-31,-22,"Black Isle")
        workshop("brora",80,-11,"LAST FUEL")
        on("broadcast",.job,"One last signal","wick",28,-8,7)
        on("fuse",.switchbox,"North coast fuse","groats",15,10,7)
        on("dial",.switchbox,"Headland dial","brough",20,-10,7)
        on("air",.drop,"The lantern","head",8,11,7)
        post("mey",30,17,"Northern light")
        let end=w.nodes["head"]!
        _=mark("end",.finish,"Dunnet Head",end+V2(-2,7),0)
        lot(.lighthouse,end+V2(17,15),pi-0.19,V3(8,25,8),"DUNNET HEAD")
        lot(.cottage,end+V2(30,9),pi,V3(12,5,9))
        lot(.monument,end+V2(-8,11),pi,V3(2,2.7,2),"DUNNET HEAD")
        lot(.tower,end+V2(-26,17),0,V3(6,31,6))
        landmark("Dunnet Head",end,2)
        reserve(OBB(end,V2(34,40)))
        for port in w.ports {
            let p=port.from+V2(0,9)
            _=mark(port.scene,.port,port.destination,p,0)
            lot(.crane,p+V2(19,20),0.55,V3(5,26,5))
            landmark(port.port,p)
        }
        for circle in w.circles {
            // Island collisions are circular and handled separately by the solver.
            reserve(OBB(circle.center,V2(repeating:2*circle.radius+11)))
        }
    }
}

extension Catalog {
    // Retain the three parked IDs from the earlier junction. Their new
    // bays are offset from the rebuilt lane and kept clear of houses.
    private func wendronBays() {
        func bay(_ to:String,_ along:Float,_ side:Float,_ model:Vehicle,_ colour:Int) {
            let arm=world.links["wendron"]!.first{world.head($0)==to}!
            let point=world.roads[arm.id].sample(along,reverse:arm.reverse,offset:side*5.8)
            park(model,point.p,yawOf(point.f)+(side>0 ? pi:0),colour)
        }
        bay("helstonw",55,1,.classic,0x23423b)
        bay("croft0",27,-1,.rally,0x5090bd)
        bay("croft0",68,-1,.van,0x252732)
    }
    func populate(){
        let w=world
        var rng=RNG(28474719)
        let pubs=["THE LANTERN","THE BLACK HARE","HALF WAY","THE SEAGULL","THE SPINDLE","THE ANCHOR","OLD OAK","THE STAG","THE MILL","THE PIT"]
        let shops=["HARBOUR","MEWS & CO","ARCADE","THE CO-OP","BAKERY","SIX TO TEN","NORTHLINE","GROCER","PENNINE","RECORDS","CAFE","GALLERY","TASTY","OFF LICENCE","COD SHOP","WORKSHOP","LAUNDRY","BOOKS","POST","GROOVE"]
        var wendron=false
        for road in w.roads.prefix(w.plotRoadCount) where !road.ring {
            // Keep the original B3297 layout checkpoint at the first
            // untouched road segment. This keeps the layout of other
            // towns and the IDs in existing road books stable.
            if road.a=="tin0" {
                wendron=true
                sequence=100_000
                wendronBays()
            }
            if road.a=="croft1" && road.b=="croft2" {
                wendron=false
                rng=RNG(resuming:5_197_791_669_278_190_411)
                sequence=5360
            }
            let style=road.style
            for side:Float in [-1,1] {
                var s=rng.range(12,29)
                while s<road.meters-9 {
                    let sample=road.sample(s)
                    let f=sample.f,lat=right(f)*side
                    let town=w.town(sample.p)
                    let gap:Float = style == .motorway ? 14:0
                    let margin=style.width*0.5+gap
                    let yaw=yawOf(-lat)
                    let z=sample.p.y
                    if isBridge(sample.p) {s+=22;continue}
                    if let t=town {
                        let kind=t.kind
                        let city=kind==1 || kind==2
                        let industry=kind==3
                        let country=kind==4
                        let width=rng.range(city ? 12:8,industry ? 27:city ? 21:14)
                        let depth=rng.range(8,industry ? 21:city ? 17:12)
                        let height:Float=city ? rng.range(8,kind==2 ? 29:38) : industry ? rng.range(6,15):rng.range(4.5,7.1)
                        let base=sample.p+lat*(margin+depth/2+rng.range(3.9,city ? 9.2:6.8))
                        let size=V3(width,height,depth)
                        let clearance=length(xz(size))*0.47
                        if !busy(base,clearance) && w.plotEdge(base)>clearance && plotInlet(base)>20 && (abs(w.terrain(base,edge:w.plotEdge(base),plotSurvey:true)-grade(z))<4) {
                            var which:Feature=city ? rng.pick([.office,.city,.city]):industry ? rng.pick([.works,.warehouse,.mill,.mill]):country ? .croft:.cottage
                            var sign=""
                            if rng.chance(0.085) && !city {which = .pub;sign=rng.pick(pubs)}
                            else if city || industry || rng.chance(0.19) {sign=rng.pick(shops)}
                            let northern=NorthernFacade.firstRow(t,style,which,base,size,sequence+1)
                            lot(which,base,yaw,size,sign,special:false,northernFacade:northern)
                            if !wendron && style != .motorway && rng.chance(0.16) && vehicles.count<(sample.p.x < -3500 ? 452:375) {
                                let a=sample.p+lat*(margin+1.9)
                                if !busy(a,2.2) && w.plotEdge(a)>1.25 {
                                    park(rng.pick([.van,.coupe,.hatch,.taxi,.classic,.rally]),a,yawOf(f)+(side>0 ? pi:0),rng.pick(paints))
                                }
                            }
                            if city && rng.chance(0.69) {
                                let other=base+lat*(depth+17)
                                if !busy(other,16) && w.plotEdge(other)>14 && plotInlet(other)>34 {
                                    lot(.office,other,yaw,V3(rng.range(15,26),rng.range(17,61),rng.range(12,24)),"",special:false)
                                }
                            }
                        }
                        s+=width+rng.range(1,city ? 6:industry ? 9:5)
                    } else {
                        let gap=margin+rng.range(13,22)
                        let base=sample.p+lat*gap
                        if rng.chance(0.22) && !busy(base,11) && w.plotEdge(base)>10 && plotInlet(base)>24 {
                            let kind:Feature=z>19800 ? .croft:rng.pick([.cottage,.shed,.warehouse])
                            lot(kind,base,yaw,V3(rng.range(9,16),rng.range(4,7),rng.range(7,12)),"",special:false)
                        }
                        s+=rng.range(35,107)
                    }
                }
                // Solid trunks and visible treelines are generated from the same seeds.
                var t=rng.range(2,11)
                while t<road.meters {
                    let frame=road.sample(t)
                    let r=w.regions[w.regionID(frame.p.y)]
                    let inTown=w.town(frame.p) != nil
                    let pitch=inTown ? Float(14):mix(6,16,1-sat(r.forest))
                    let gap=style.width/2+(inTown ? rng.range(2.3,4.5):rng.range(3.4,18))
                    let pos=frame.p+right(frame.f)*(gap*side)
                    let alpine=pos.y>20000 || (pos.y>17000 && pos.y<18600)
                    if rng.chance(inTown ? 0.37:0.73*r.forest) && !busy(pos,1.75) && w.plotEdge(pos)>2.5 && plotInlet(pos)>18 && !isBridge(pos) {
                        let which:Feature = alpine && rng.chance(0.77) ? .pine:rng.pick([.oak,.tree,.tree])
                        let h=rng.range(4.5,inTown ? 8:alpine ? 14:10)
                        let rad=h*(which == .pine ? 0.38:0.57)
                        lot(which,pos,rng.range(0,tau),V3(rad,h,rad),"",special:false)
                    }
                    t+=pitch*rng.range(0.63,1.43)
                }
            }
        }
    }
    // Clip an eye-to-eye line against the building volumes. Marching
    // in metre steps can see straight through a 40 cm market wall.
    func clear(_ a:V2,_ b:V2)->Bool {
        if distance_squared(a,b)<sq(0.15) {return true}
        return clearSight(a,b,contactY(a)+1.34,contactY(b)+1.34)
    }
    // Clip a true 3D segment against every building and its roof. The
    // overhead observer also has to see past bridges, fences and trunks.
    func clearSight(_ a:V2,_ b:V2,_ eye:Float,_ target:Float,aerial:Bool=false)->Bool {
        let span=distance(a,b)
        let low=simd_min(a,b),high=simd_max(a,b)
        let start=Tile(low,32),end=Tile(high,32)
        for z in start.z...end.z {for x in start.x...end.x {
            guard let group=walls[Tile(x,z)] else {continue}
            // Every shape is registered in the tile containing its centre
            // and across the full extent of its footprint.
            for wall in group where wall.type==0 || wall.solid || (aerial && (wall.screensCamera || wall.type==2)) {
                let box=wall.shape
                let extent=abs(box.r)*box.half.x+abs(right(box.r))*box.half.y
                if any(box.p+extent .< low) || any(box.p-extent .> high) {continue}
                let p=box.local(a),v=box.local(b)-p
                var enter:Float=0,leave:Float=1
                func slab(_ origin:Float,_ delta:Float,_ bottom:Float,_ top:Float)->Bool {
                    if abs(delta)<0.00001 {return origin>=bottom && origin<=top}
                    let u=(bottom-origin)/delta,t=(top-origin)/delta
                    enter=max(enter,min(u,t));leave=min(leave,max(u,t))
                    return enter<leave
                }
                if slab(p.x,v.x,-box.half.x,box.half.x) &&
                   slab(p.y,v.y,-box.half.y,box.half.y) &&
                   slab(eye,target-eye,wall.base,wall.base+wall.maxHeight) {return false}
            }
        }}
        // Ridge lines can conceal a turn on an open moor.
        if span>8 {
            let n=Int(ceil(span/5))
            for i in 1..<n {
                let u=Float(i)/Float(n)
                let point=lerp(a,b,u),height=mix(eye,target,u)
                if world.floorY(point)>height+0.08 {return false}
                if aerial && isBridge(point) && world.edgeDistance(point)<1.2 &&
                   world.contactY(point)>height {return false}
            }
        }
        return true
    }
    // A wall and a narrow object can push in opposite directions. A
    // net correction of zero does not establish free space for a spawn.
    func clearForFoot(_ p:V2,_ radius:Float,absent:[Int:LampFall]?=nil)->Bool {
        if LongStay.blocks(p,radius) {return false}
        if world.circles.contains(where:{distance_squared($0.center,p)<sq($0.island+radius)}) {return false}
        return !(walls[Tile(p,32)] ?? []).contains {wall in
            guard wall.type != 3 && wall.shape.distanceTo(p)<radius else {return false}
            return wall.lampID.flatMap{absent?[$0]}==nil
        }
    }
    func obstruction(_ p:V2,_ radius:Float,absent:[Int:LampFall]?=nil)->V2 {
        var contact=LampContact(absent:absent)
        return obstruction(p,radius,&contact)
    }
    func obstruction(_ p:V2,_ radius:Float,_ contact:inout LampContact)->V2 {
        var offset=V2.zero
        for c in world.circles where distance_squared(c.center,p)<sq(c.island+radius) {
            let f=p-c.center
            let u=length(f)>0.001 ? unit(f):V2(0,-1)
            offset+=u*(c.island+radius-length(f))
        }
        if let group=walls[Tile(p,32)] {
            for e in group where e.type != 3 || radius>0.7 {
                if let id=e.lampID {
                    if contact.absent?[id] != nil {continue}
                    let shove=e.shape.push(p+offset,radius:radius)
                    contact.touched(id,shove)
                    offset+=shove
                } else {offset+=e.shape.push(p+offset,radius:radius)}
            }
        }
        return offset+LongStay.waterPush(p+offset,radius)
    }
}

// Each shop apron uses the same triangle split for geometry and contact.
// The road edge can curve relative to the front wall. Its two ends are
// sampled independently and overlap the footway just below the top face.
struct Forecourt {
    let a,b,c,d:V3
    let f:V2
    let width,left,rightDepth:Float
    let stone:Int
    let capLeft,capRight:Bool
    var capEnd=false
    var service=false
    var terrainLift:Float=0
    func height(at p:V2)->Float? {
        let local=p-xz(a)
        let u=dot(local,right(f))/width
        if u < -0.001 || u>1.001 {return nil}
        // Subtract the slant of the near edge before finding the
        // diagonal. Both the road and the wall may be oblique.
        let v=dot(local,f)-u*dot(xz(d-a),f)
        if v < -0.001 || v>mix(left,rightDepth,u)+0.001 {return nil}
        if v>rightDepth*u {return a.y+(c.y-a.y)*u+(b.y-a.y)*(v-rightDepth*u)/left}
        return mix(a.y,d.y,u)+(c.y-d.y)*v/rightDepth
    }
}
extension Catalog {
    func paved(_ p:V2)->Bool {
        if FishQuay.surface(p) != nil {return true}
        if halfBoard?.surface(p) != nil {return true}
        if miltonBoulevards.height(p) != nil || mooringGardens.height(p) != nil {return true}
        if ComfortZone.surface(p) != nil || CodShop.surface(p) != nil {return true}
        if Canting.yardFloor(p) || Canting.surface(p) != nil {return true}
        if redways && Redway.near(p,4) {
            if Redway.onPath(p) || redwayWalks.contains(where:{$0.shape.distanceTo(p)<=0}) {return true}
        }
        if SteelValley.nearby(p,42),millCourts[Tile(p)]?.contains(where:{$0.shape.distanceTo(p)<=0})==true {return true}
        if FirthBank.surface(p) != nil {return true}
        return walkSurfaces[Tile(p,32)]?.contains(where:{$0.height(at:p) != nil})==true
    }
    func contactY(_ p:V2)->Float {
        let y=contactBeforeMilton(p)
        if let walk=miltonBoulevards.height(p) ?? mooringGardens.height(p) {return max(y,walk)}
        return y
    }
    func contactBeforeMilton(_ p:V2)->Float {
        if let h=FishQuay.surface(p) {return SaleRoom.inside(p) ? SaleRoom.floor(p):h}
        if let h=halfBoard?.surfaceHeight(p) {return h}
        if let h=ComfortZone.surface(p) ?? CodShop.surface(p) {return h}
        if let s=MultiStorey.approach(p),let h=MultiStorey.height(at:.init(p:p,support:s)) {return h}
        if let feet=LongStay.walkHeight(p) {return feet}
        if LongStay.isWater(p) {return LongStay.bed}
        if let y=Canting.surface(p) {return y}
        if Platers.apron.distanceTo(p)<=0 {return Platers.level}
        if TramWorks.near(p) {return TramWorks.deck}
        if let deck=FirthBank.surface(p) {return deck}
        if HillLoch.contains(p,5) || (Headland.reach(p)>0 && inlet(p)<42) {return groundMesh(p)}
        if let deck=world.walkway(p) {return deck}
        if SoundWatch.inside(p) {return SoundWatch.level}
        if MeltShop.inside(p) {return kelham.level}
        if let room=studio(p) {
            if room.inside(p) {return room.level+0.14}
            let q=room.local(p)
            if q.x >= -7.45 && q.x <= -4.95 && q.y>=4.48 && q.y<5.36 {
                return room.level+(q.y<4.95 ? 0.14:0.07)
            }
        }
        let edge=world.edgeDistance(p)
        var y=edge>2.62 && !LizardYard.contains(p) && world.span(p)==nil ? ground(p,edge):world.contactY(p)
        if edge>2.62 && FirthBank.near(p) {y=groundMesh(p)}
        if redways && Redway.near(p) {
            if Redway.onPath(p,0.08) {y=Redway.surface(p,groundMesh(p))}
            else if edge>2.62 {
                y=groundMesh(p)
                if redwayWalks.contains(where:{$0.shape.distanceTo(p)<=0}) {y+=0.019}
            }
        }
        if let slabs=walkSurfaces[Tile(p,32)] {
            for slab in slabs {
                if let top=slab.height(at:p) {
                    let floor=slab.terrainLift>0 ? max(top,groundMesh(p)+slab.terrainLift):top
                    y=max(floor,y)
                }
            }
        }
        return y
    }
    private func finishKelham() {
        // The old outdoor office marker reserved this yard during seeding.
        // Keep the reservation but place the interaction at the controls.
        if let index=lookup["yardKey"] {
            markers[index]=Site(id:"yardKey",type:.vault,title:"Crane controls",p:MeltShop.operate,yaw:0,story:4)
        }
        industrialYards()
        for m in markers where m.type == .garage || m.id=="buyer" {
            let near=world.nearest(m.p,extended:true)
            guard near.id>=0,world.roads[near.id].style == .motorway else {continue}
            let title=m.type == .garage ? "SERVICE":"BREAKERS"
            motorwayEntries[near.id]=MotorwayEntry(mid:near.along,side:sign(near.side),radius:m.type == .garage ? 6.6:11.5,title:title)
        }
    }
    func setDetail(_ p:V2) {contourLimit[Tile(p)]=0}
    func install(_ slab:Forecourt,_ tile:Tile) {
        aprons[tile,default:[]].append(slab)
        walkSurface(slab)
    }
    func walkSurface(_ slab:Forecourt) {
        let a=slab.a,b=slab.b,c=slab.c,d=slab.d
        let lo=Tile(xz(simd_min(simd_min(a,b),simd_min(c,d))),32)
        let hi=Tile(xz(simd_max(simd_max(a,b),simd_max(c,d))),32)
        for x in lo.x...hi.x {for z in lo.z...hi.z {walkSurfaces[Tile(x,z),default:[]].append(slab)}}
    }
    // Tide FM faces the inside of a curved junction. Sweep the front
    // steps out to the diagonal footway, skirting the tape handoff.
    private func studioForecourt(_ room:BroadcastRoom) {
        let tile=Tile(room.origin)
        contourLimit[tile]=0
        func lane(_ x:Float)->[V3] {
            var lo:Float=6.90,hi:Float=15.81
            for _ in 0..<12 {
                let mid=(lo+hi)/2
                let h=world.nearest(room.point(x,mid))
                if h.edge<(world.surface(world.roads[h.id],h.section).walk ? 2.36:1.07) {hi=mid} else {lo=mid}
            }
            let splits=[Float(4.41)]+(0...5).map{mix(6.74,lo,Float($0)/5)}
            return splits.map { z in
                let p=room.point(x,z),e=world.nearest(p)
                let lip=grade(p.y)+0.153+world.roads[e.id].surfaceLift
                let underlying=max(groundMesh(p),ground(p,e.edge))
                let y=underlying+(z>6 ? 0.079:0.043)
                return v3(p,e.edge<2.66 ? max(lip,underlying+0.032):y)
            }
        }
        let w:Float=1.6
        var a=lane(-7.62)
        for i in 1...8 {
            let b=lane(-7.62+w*Float(i))
            for row in 0..<(a.count-1) {
                let v=a[row],q=a[row+1],u=b[row],p=b[row+1]
                install(Forecourt(a:v,b:q,c:p,d:u,f:room.axis,width:w,left:distance(xz(q),xz(v)),rightDepth:distance(xz(p),xz(u)),
                                  stone:i==2 || i==1 ? 0xc9bda0:0xadab9f,capLeft:i==1,capRight:i==8,capEnd:row==a.count-2),tile)
            }
            a=b
        }
    }
    // Ride all the way to the shutter at the height of the physical flags.
    // Across a hill, stations at 1.35 metre intervals follow the graded mesh.
    private func workshopDrive(_ lane:ServiceLane) {
        let f=lane.forward,r=right(f)
        let n=max(4,Int(ceil((lane.length+5.91)/1.35)))
        let spans=6
        let width=lane.radius*2/Float(spans)
        func point(_ i:Int,_ j:Int)->V2 {
            let u=Float(i)*width-lane.radius
            let z=mix(-6.03,lane.length,Float(j)/Float(n))
            return lane.at+f*z+r*u
        }
        for i in 0...spans {for j in 0...n {contourLimit[Tile(point(i,j))]=0}}
        func column(_ i:Int)->[V3] {
            (0...n).map{j in
                let p=point(i,j)
                let edge=world.edgeDistance(p)
                let top=max(groundMesh(p),ground(p,edge))
                let lip=edge<2.69 ? world.contactY(p)+0.008:top+0.074
                return v3(p,max(lip,top+0.028))
            }
        }
        var left=column(0)
        for i in 1...spans {
            let row=column(i)
            for j in 0..<n {
                let a=left[j],b=left[j+1],c=row[j+1],d=row[j]
                install(Forecourt(a:a,b:b,c:c,d:d,f:f,width:width,left:distance(xz(b),xz(a)),rightDepth:distance(xz(c),xz(d)),
                                  stone:0x707573,capLeft:i==1,capRight:i==spans,capEnd:j==n-1,service:true),Tile(xz((a+c)/2)))
            }
            left=row
        }
    }
    func driveway(_ p:V2)->Bool {
        if halfBoard?.surface(p) != nil {return true}
        if ComfortZone.surface(p) != nil || CodShop.surface(p) != nil {return true}
        if FirthBank.surface(p) != nil {return true}
        return walkSurfaces[Tile(p,32)]?.contains(where:{$0.service && $0.height(at:p) != nil})==true
    }
    func vergeClear(_ a:V2,_ b:V2)->Bool {
        guard world.vergeClear(a,b) else {return false}
        let n=max(2,Int(ceil(distance(a,b)/1.5)))
        for k in 0...n {
            let p=lerp(a,b,Float(k)/Float(n))
            if reservedMap[Tile(p)]?.contains(where:{$0.distanceTo(p)<0.73})==true || paved(p) {return false}
        }
        return true
    }
    private func connectPavement(_ lot:Lot,_ tile:Tile) {
        let full:Bool
        switch lot.kind {
        case .city,.office,.pub,.works,.mill,.garage,.warehouse,.station:full=true
        case .cottage,.croft:full = !lot.sign.isEmpty
        default:return
        }
        let f=dir(lot.yaw),r=right(f)
        // Continue under the display cases to the back of the arcade.
        // The V6 crossing clips a corner of the walk by the north pier.
        let inset:Float=lot.onArcade ? lot.size.z*(2.24/14):0.14
        let front=lot.p+f*(lot.size.z*0.5-inset)
        let centre=world.nearest(front)
        guard centre.id>=0 && centre.edge>2.73 && centre.edge<11.3 &&
                world.surface(world.roads[centre.id],centre.section).walk &&
                !LizardYard.contains(front,1) else {return}
        let span=full || lot.kind == .cottage ? lot.size.x+0.26:min(lot.size.x*0.71,6.4)
        let segments=Int(ceil(span/(lot.onArcade ? 1.52:5.5))),width=span/Float(segments)
        let ink=lot.p.y<4100 ? [0xb5ad99,0xa9a396,0xc0b8aa]:[0xa69f95,0x979791,0xa1a299]
        let color=ink[lot.seed%ink.count]
        func sample(_ u:Int)->(V3,V3,Float)? {
            let point=front+r*(Float(u)*width-span/2)
            // At the back of a deep reveal the next cross street can
            // be nearer. Project from the outer pier to keep the walk
            // connected to the street that actually serves this entrance.
            let probe=lot.onArcade ? point+f*inset:point
            let hit=world.nearest(probe)
            guard hit.id==centre.id,hit.edge>2.69,hit.edge<12 else {return nil}
            let slope=dot(unit(hit.pos-probe),f)
            guard slope>0.91 else {return nil}
            let stretch=(hit.edge-2.42)/slope+(lot.onArcade ? inset:0)
            let end=point+f*stretch
            let e=world.nearest(end)
            guard e.id==hit.id,e.edge>=1.96,e.edge<2.61,
                  lot.onArcade || world.surface(world.roads[e.id],e.section).walk else {return nil}
            let endY=grade(end.y)+0.155+world.roads[e.id].surfaceLift
            let startY=max(lot.height+0.079,grade(point.y)+0.09)
            if abs(endY-startY)>0.13+stretch*0.21 {return nil}
            return (v3(point,startY),v3(end,endY),stretch)
        }
        var prior=sample(0)
        for k in 1...segments {
            let next=sample(k)
            defer {prior=next}
            guard let (a,b,left)=prior,let (d,c,rd)=next else {continue}
            let mid=xz((b+c)*0.5)
            if world.edgeDistance(mid)<1.92 {continue}
            let patch=Forecourt(a:a,b:b,c:c,d:d,f:f,width:width,left:left,rightDepth:rd,
                                stone:color,capLeft:k==1,capRight:k==segments,capEnd:lot.onArcade)
            install(patch,tile)
        }
    }
}

extension Feature {
    var hasFoundation:Bool {
        switch self {
        case .cottage,.croft,.office,.city,.pub,.garage,.warehouse,.mill,.works,.station,.lighthouse,.shed,.chapel,.castle,.keepTower,.silo,.stadium,.cathedral,.wheal:return true
        default:return false
        }
    }
}
private struct SiteLevel {
    let footprint:OBB
    let level:Float
    let verge:Float
}
extension Catalog {
    // The atlas chooses plots using natural terrain. Only after placement
    // do we cut a terrace for the footprint, preserving the road network,
    // plot seeds, collision extents and the contents of old save files.
    private func siteDatum(_ kind:Feature,_ p:V2,_ size:V3,_ yaw:Float)->Float {
        let natural=world.terrain(p)
        if !kind.hasFoundation {return natural}
        let doorstep=p+dir(yaw)*(size.z*0.5)
        let rise=clamp((world.edgeDistance(doorstep)-3.2)*0.095,0.04,2.4)
        let datum=grade(doorstep.y)
        return clamp(mix(natural,world.terrain(doorstep),0.68),datum-rise,datum+rise)
    }
    private func gradeSite(_ lot:Lot) {
        gradeFootprint(lot.body,lot.height)
    }
    func gradeFootprint(_ footprint:OBB,_ level:Float,verge:Float=15) {
        let span=length(footprint.half)+verge+1
        let lo=Tile(footprint.p-span,32),hi=Tile(footprint.p+span,32)
        let entry=SiteLevel(footprint:footprint,level:level,verge:verge)
        for z in lo.z...hi.z {for x in lo.x...hi.x {terraces[Tile(x,z),default:[]].append(entry)}}
    }
    func ground(_ p:V2,_ edge:Float)->Float {
        let ground=graded(p,edge)
        if edge>0.66,let h=CodShop.surface(p) {return min(h-0.119,ground)}
        if ComfortZone.near(p,6),edge>0.4 {return ComfortZone.ground(p,ground)}
        if MultiStorey.near(p,5),edge>0.4 {return MultiStorey.ground(p,ground)}
        if TramWorks.near(p,11) {return TramWorks.ground(p,edge,ground)}
        if Canting.near(p,23) {return Canting.ground(p,edge,ground)}
        if riverStreet && SteelValley.nearby(p,28) {return steel.landscape(p,ground)}
        if redways && edge>2.62 && Redway.near(p) {return Redway.ground(p,ground)}
        if edge>2.7 && FirthBank.near(p) {return FirthBank.depth(p,ground)}
        return halfBoard?.terrain(p,ground,edge) ?? ground
    }
    private func graded(_ p:V2,_ edge:Float)->Float {
        let terrain=world.terrain(p,edge:edge)
        guard edge>2.65,let candidates=terraces[Tile(p,32)],
              !LizardYard.contains(p),world.span(p,margin:1.5)==nil,(!isBridge(p) || edge>6) else {return terrain}
        var blend:Float=0,target:Float=0,strength:Float=0
        for site in candidates {
            let d=site.footprint.distanceTo(p)
            if d>site.verge {continue}
            blend=max(blend,1-ease(min(3.1,site.verge*0.5),site.verge,d))
            let weight=sq(max(0,1-d/site.verge))/max(0.1,sq(max(0,d)))
            target+=site.level*weight
            strength+=weight
        }
        if strength==0 {return terrain}
        let mixAmount=blend*ease(2.65,4.9,edge)
        return mix(terrain,target/strength-0.028,mixAmount)
    }
    // Reserve fine terrain only on cells where a coarser approximation
    // can break the building plinth or cover a door. Sample the same grid
    // vertices that the streaming workers use and share the answers across
    // neighbouring plots. Each mixed-resolution boundary keeps its skirt.
    private func protectFoundations() {
        var heights=[Tile:Float]()
        func sample(_ p:V2)->Float {
            let key=Tile(p,4)
            if let h=heights[key] {return h}
            let h=ground(p,world.edgeDistance(p))
            heights[key]=h
            return h
        }
        for list in tiles.values {
            for site in list where site.kind.hasFoundation {
                let body=site.body
                let half=abs(body.r*body.half.x)+abs(right(body.r)*body.half.y)
                let lo=Tile(site.p-half,8),hi=Tile(site.p+half,8)
                // A diagonal footprint can clip a fourth tile without any
                // corner inside it. Visit every intersected 8 m square.
                for i in lo.x...hi.x {for j in lo.z...hi.z {
                    let p=V2(Float(i)*8+4,Float(j)*8+4)
                    if body.distanceTo(p)>5.66 {continue}
                    let key=Tile(p)
                    var limit=contourLimit[key] ?? 2
                    // A 16 m cell with four level corners can still straddle
                    // a steep 8 m ridge. Validate every selectable mesh in
                    // order, regardless of which parcel visits this tile first.
                    if limit==0 {continue}
                    for detail in 1...limit {
                        let pitch:Float=detail==1 ? 8:16
                        let base=floor(p/pitch)*pitch
                        let samples=[sample(base),sample(base+pitch),sample(base+V2(pitch,0)),sample(base+V2(0,pitch))]
                        if samples.contains(where:{abs($0-site.height)>=0.85}) {limit=detail-1;break}
                    }
                    if limit<2 {contourLimit[key]=limit}
                }}
            }
        }
    }
    func terrainLOD(_ key:Tile,_ lod:Int)->Int {
        let p=key.mid
        // Match the four-metre retaining wall profile in all quay tiles.
        if key.lo.x<=477 && key.lo.x+Tile.side>=364 &&
            key.lo.y<=1060 && key.lo.y+Tile.side>=962 {return 0}
        if Canting.near(p,Tile.side*0.5+29) || TramWorks.near(p,Tile.side*0.5+14) {return 0}
        if (p.y<153 && p.y > -183 && abs(p.x)<417) ||
            (p.y>35700 && p.y<36534 && abs(p.x-1440)<451 && abs(inlet(p))<324) {return 0}
        return min(lod,contourLimit[key] ?? 2)
    }
    // At a four metre pitch the diagonal runs from the lower left to upper
    // right. Match that exact plane for trunks, shrubs and diagnostic probes.
    func groundMesh(_ p:V2,_ pitch:Float=4)->Float {
        let origin=floor(p/pitch)*pitch
        let t=(p-origin)/pitch
        func sample(_ q:V2)->Float {ground(q,world.edgeDistance(q))}
        let a=sample(origin),c=sample(origin+pitch)
        if t.y>=t.x {
            let b=sample(origin+V2(0,pitch))
            return a+(b-a)*t.y+(c-b)*t.x
        }
        let d=sample(origin+V2(pitch,0))
        return a+(d-a)*t.x+(c-d)*t.y
    }
}

// The harbour lights are smaller than the towers at the ends of the
// mainland. Scale their beam origins with the same optical centre.
struct LighthousePlan {
    let north:Bool
    let scale:V3
    let lantern:V3
    var name:String {north ? "dunnet":"lizard"}
    init(_ lot:Lot) {
        north=lot.p.y>30000
        scale=lot.size/(north ? V3(8,25,8):V3(7,24,7))
        lantern=v3(lot.p,lot.height+scale.y*(north ? 20.45:19.95))
    }
}

// Shared local coordinates for both walk-in studios. The unit floor plan
// comes from the Tide FM Blender mesh. Southwave has a wider footprint.
struct BroadcastRoom {
    let name,id:String
    let origin:V2
    let yaw,level:Float
    let scale:V2
    let axis:V2
    init(_ lot:Lot) {
        name=lot.sign=="TIDE FM" ? "Tide FM":"Southwave"
        id=lot.sign=="TIDE FM" ? "tideStudio":"southStudio"
        origin=lot.p;yaw=lot.yaw;level=lot.height;scale=xz(lot.size)/V2(15,9);axis=dir(lot.yaw)
    }
    func point(_ x:Float,_ z:Float)->V2 {origin+right(axis)*(x*scale.x)+axis*(z*scale.y)}
    func local(_ p:V2)->V2 {V2(dot(p-origin,right(axis)),dot(p-origin,axis))/scale}
    func inside(_ p:V2)->Bool {
        let q=local(p)
        return abs(q.x)<7.44 && abs(q.y)<4.5 && (q.x<5.5 || q.y<2.5 || length_squared(q-V2(5.5,2.5))<4)
    }
    var outside:V2 {point(-6.18,5.81)}
    func atDesk(_ p:V2)->Bool {
        let q=local(p)
        return q.y<0.2 && q.y > -2.7 && q.x > -3.67 && q.x<1.2
    }
}
extension Catalog {
    func studio(_ p:V2,_ radius:Float=13)->BroadcastRoom? {
        guard p.y<400 && abs(p.x)<448 else {return nil}
        for room in studios where distance_squared(room.origin,p)<radius*radius {return room}
        return nil
    }
    private func addStudio(_ lot:Lot) {
        let room=BroadcastRoom(lot)
        studios.append(room)
        // Keep cars clear of the threshold. Walkers and the chase camera
        // collide with the individual returns and can go through the gap.
        addWall(lot.body,lot.size.y,lot.height,3)
        func block(_ x0:Float,_ x1:Float,_ z0:Float,_ z1:Float,_ h:Float=5.2) {
            let center=room.point((x0+x1)/2,(z0+z1)/2)
            let size=V2(x1-x0,z1-z0)*room.scale
            addWall(OBB(center,size,room.yaw),h,room.level)
        }
        block(-7.5,-7.24,-4.5,4.5)
        block(7.24,7.5,-4.5,2.74)
        block(-7.5,7.5,-4.5,-4.23)
        block(-7.5,-7.11,4.22,4.5)
        block(-5.25,5.68,4.22,4.5)
        for i in 0..<4 {
            let angle=(Float(i)+0.5)*pi/8
            let c=V2(5.5,2.5)+dir(angle)*1.9
            addWall(OBB(room.point(c.x,c.y),V2(0.94*room.scale.x,0.24),room.yaw+angle),5.2,room.level)
        }
        block(-3.7,1.1,0.02,1.80,1.57)
        block(6.87,7.25,-3.80,1.50,1.92)
        block(3.20,5.40,-4.25,-3.42,0.98)
        block(-7.25,-7.20,2.33,4.19,2.70)
    }
}

extension Site {
    // Where the courier stands, in front of the model's working face.
    static let tripodGap:Float=1.88
    var interaction:V2 {fixture==nil ? p:p-dir(yaw)*(type == .sound ? Self.tripodGap:1.37)}
    var fixture:String? {
        if id=="reel" || id=="fieldwork" {return "tape"}
        if type == .sound {return "fieldkit"}
        if type == .postcard {return "postcard"}
        if type == .switchbox {return "relay"}
        return nil
    }
}

struct ServiceLane {
    let id:String
    let at,forward:V2
    let length,radius:Float
    let footprint:OBB
    init(_ w:Network,_ m:Site) {
        id=m.id;at=m.p;forward=dir(m.yaw)
        let hit=w.nearest(m.p,extended:true)
        length=max(1,hit.edge-0.19)
        radius=4.34
        footprint=OBB(m.p+forward*(length/2-3.02),V2(radius*2,length+6.04),m.yaw)
    }
    func intersects(_ shape:OBB)->Bool {
        let a=footprint,b=shape,delta=b.p-a.p
        if abs(delta.x)>length+42 || abs(delta.y)>length+42 {return false}
        for axis in [a.r,right(a.r),b.r,right(b.r)] {
            let ra=a.half.x*abs(dot(axis,a.r))+a.half.y*abs(dot(axis,right(a.r)))
            let rb=b.half.x*abs(dot(axis,b.r))+b.half.y*abs(dot(axis,right(b.r)))
            if abs(dot(delta,axis))>ra+rb+0.25 {return false}
        }
        return true
    }
}

// Each approach gives the atlas a point on the carriageway and the walker
// a continuous strip of paving to the real +Z threshold. No new edges or
// parking IDs are needed in a saved route.
struct HeritageWalk {
    let building:Lot
    let close:Bool
    let door,record,kerb:V2
    var key:String {close ? "bronze":"iron"}
    var towardsRoad:V2 {unit(kerb-record)}
    var fromRoad:Float {distance(kerb,record)}
    init(_ lot:Lot,_ world:Network) {
        building=lot
        close=lot.kind == .cathedral
        let front=dir(lot.yaw)
        door=lot.p+front*(close ? 24.5:2.66)
        record=door+front*(close ? 3.0:5.84)
        let hit=world.nearest(record,extended:true)
        kerb=record+unit(hit.pos-record)*(hit.edge-1.24)
    }
}
extension Catalog {
    private func wallsOfMonument(_ lot:Lot) {
        let f=dir(lot.yaw)
        func wall(_ lo:Float,_ hi:Float,_ back:Float,_ face:Float,_ height:Float) {
            let centre=lot.p+right(f)*((lo+hi)*0.5)+f*((back+face)*0.5)
            addWall(OBB(centre,V2(hi-lo,face-back),lot.yaw),height,lot.height)
        }
        if lot.kind == .cathedral {
            wall(-9.51,9.51,18.42,24.5,32.4)
            wall(-8.38,8.38,0.45,18.52,19.95)
            wall(-13.46,13.46,-6.62,0.59,21)
            wall(-4.51,4.51,-7.52,1.52,46)
            wall(-7.48,7.48,-17.61,-6.46,20.2)
            wall(-4.25,4.25,-23.95,-17.55,17.4)
        } else {
            wall(-4.73,2.72,-4.55,2.65,12.3)
            wall(-8.42,-4.57,-4.1,1.13,3.42)
            wall(2.56,8.34,0,2.62,5.92)
        }
    }
    private func layPath(_ walk:HeritageWalk) {
        let front=dir(walk.building.yaw)
        let close=walk.close
        func paving(_ start:V2,_ end:V2,_ width:Float,_ plaza:Bool) {
            let f=unit(end-start),len=distance(start,end)
            reserve(OBB((start+end)*0.5,V2(width+1.35,len+0.5),yawOf(f)))
            let n=Int(ceil(len/1.12)),spans=Int(ceil(width/1.15))
            let depth=len/Float(n),stride=width/Float(spans)
            func column(_ i:Int)->[V3] {
                let x=Float(i)*stride-width/2
                return (0...n).map{j in
                    let p=start+right(f)*x+f*(Float(j)*depth)
                    for side in [-1,1] {
                        contourLimit[Tile(p+right(f)*Float(side)*1.5)]=0
                    }
                    let edge=world.edgeDistance(p)
                    let natural=max(ground(p,edge),groundMesh(p))
                    let kerb=edge<2.7 ? world.contactY(p)+0.014:natural
                    return v3(p,max(kerb,natural+(plaza ? 0.107:0.065)))
                }
            }
            var previous=column(0)
            for i in 1...spans {
                let current=column(i)
                for j in 0..<n {
                    let a=previous[j],b=previous[j+1],c=current[j+1],d=current[j]
                    let edge=i==1 || i==spans
                    let stone=close ? (edge ? 0x8f8b80:plaza ? 0xaaa59a:0xb8b4a9):(edge ? 0x8f816d:plaza ? 0x9a8e7a:0xb3a185)
                    let slab=Forecourt(a:a,b:b,c:c,d:d,f:f,width:stride,left:depth,rightDepth:depth,stone:stone,
                                        capLeft:i==1,capRight:i==spans,capEnd:j==n-1)
                    install(slab,Tile(xz((a+c)*0.5)))
                }
                previous=current
            }
        }
        paving(walk.record,walk.kerb,close ? 2.85:2.32,false)
        // Continue underneath the recessed doors, including each tower
        // entrance, so grass cannot show between the stone returns.
        paving(walk.door-front*(close ? 1.84:0.32),walk.record+front*(close ? 2.5:2.05),close ? 20.74:17.25,true)
    }
}

extension Catalog {
    // The farm tables and the cargo offices share a counter and a
    // dropped paving apron. Sample the actual triangles under each flag
    // and taper the public edge into the kerb rather than using a plane.
    func marketPaving(_ m:Site) {
        let forward=dir(m.yaw),side=right(forward)
        let origin=m.till
        let span=m.cargoOffice ? 9:6
        let width:Float=1.036,start:Float=m.cargoOffice ? -4.46:-1.13
        let rows=m.cargoOffice ? 8:5
        let count=Float(span)
        func column(_ k:Int)->[V3] {
            let x=(Float(k)-count*0.5)*width
            let front=origin+side*x
            let hit=world.nearest(front)
            let raised=hit.id>=0 && world.surface(world.roads[hit.id],hit.section).walk
            let gap:Float=raised ? 2.3:1.15
            let depth=min(6.83,max(1.42,hit.edge-gap))
            var points=[V3]()
            for j in 0...rows {
                let z=mix(start,depth,Float(j)/Float(rows))
                let p=front+forward*z
                let e=world.nearest(p)
                let datum=max(groundMesh(p),ground(p,e.edge))
                let y=e.edge<2.54 ? max(datum+0.036,world.contactY(p)+0.013):datum+0.046
                points.append(v3(p,y))
                contourLimit[Tile(p)]=0
            }
            return points
        }
        var left=column(0)
        for i in 1...span {
            let right=column(i)
            for k in 0..<rows {
                let a=left[k],b=left[k+1],c=right[k+1],d=right[k]
                let kerb=i==1 || i==span
                let flags=Forecourt(a:a,b:b,c:c,d:d,f:forward,width:width,
                        left:distance(xz(a),xz(b)),rightDepth:distance(xz(c),xz(d)),
                        stone:kerb ? 0xb4a593:(m.id=="scilly/end" ? 0x828686:0x9d9887),
                        capLeft:i==1,capRight:i==span,capEnd:k==rows-1)
                install(flags,Tile(xz(a+c)*0.5))
            }
            left=right
        }
        if m.cargoOffice {
            let office=m.officeWall
            addWall(office,4.51,contactY(origin))
            addWall(OBB(origin+side*2.7+forward*0.343,V2(1.2,0.65),m.yaw),0.34,contactY(origin))
            reserve(office)
            addWall(OBB(m.cart,V2(1.53,0.87),m.yaw-0.13),1.29,contactY(m.cart))
        }
    }
}
