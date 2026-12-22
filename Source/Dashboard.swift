import Foundation
import simd

enum Page:Equatable {case title,tickets,play,pause,atlas,album,tapes,help,photo,confirm}
struct Panels {
    var page:Page = .title
    var previous:Page = .title
    var seconds:Float=0
    var cursor=0
    var quality=1
    var hasSave=false
    var latest:Archive?
    var day=DayTicketBook()
    var album=Album()
    var tapeArchive=false
    var tapeRow=0
    var atlasRow=0
    var atlasGroup=0
    var zoom:Float=1
    var pan=V2.zero
    var showHUD=true
    var padGuide=false
    var sony=false
    var padActive=false
    // The on-screen prompts follow the last deliberate input. A connected
    // controller sitting on a table must not override a keyboard player.
    func padName(_ control:String)->String {
        guard sony else {return control}
        switch control {
        case "A":return "CROSS"
        case "B":return "CIRCLE"
        case "X":return "SQUARE"
        case "Y":return "TRIANGLE"
        case "LB":return "L1"
        case "RB":return "R1"
        case "LT":return "L2"
        case "RT":return "R2"
        case "MENU":return "OPTIONS"
        case "VIEW":return "CREATE"
        default:return control
        }
    }
    func hint(_ keyboard:String,_ control:String)->String {padActive ? padName(control):keyboard}
    func legend(_ labels:String)->String {
        labels.components(separatedBy:" / ").map(padName).joined(separator:" / ")
    }
    var timing=false
    var stat=""
    var audio=true
    var photoGuide=true
    var modalTime:Float=0
    var status=""
    var statusSeconds:Float=0
    var supportsRT=true
    var resumeSec:Float=0
    var contactClock:Float=0
    var preset:Quality {Quality.all[quality]}
    func promptText(_ original:String)->String {
        guard padActive else {return original}
        if original=="Get out on foot  /  F" {return "Get out on foot  /  "+padName("Y")}
        if original=="Use F to drive the Kestrel" {return "Use "+padName("Y")+" to drive the Kestrel"}
        if original.hasPrefix("E in the green") {return padName("A")+original.dropFirst()}
        if original.hasPrefix("F   /   ") {return padName("Y")+original.dropFirst()}
        return original
    }
    var titleItems:[String] {(hasSave ? ["Continue","New journey"]:["Start journey"])+["Day tickets","Controls","Quality","Quit"]}
    func pauseItems(_ g:Game)->[String] {
        if g.mode != .street || g.lens != nil {
            var items=["Resume","Controls","Quality","Audio"]
            if g.state.job != nil {items+=["Restart job","Abandon job"]}
            return items
        }
        var choices=["Resume","Road atlas","Postcards","Save journey","Load manual save","Tape box"]
        if g.state.job != nil {choices+=["Restart job","Abandon job"]}
        if g.state.ride != nil {choices+=["End lift"]}
        if g.state.blackbird?.order != nil {choices+=["Cancel Bev’s order"]}
        return choices+["Return to road","Controls","Quality","Audio","Show HUD","Frame timings","Title screen"]
    }
    func rowHeight(_ g:Game)->Float {min(48,546/Float(pauseItems(g).count))}
    func atlasGroups(_ g:Game)->[String] {
        if g.state.aboard {return ["Pilot chart"]}
        let tabs=["Jobs","Services","Cards","Ports"]
        return g.world.district(g.state.pos)==nil ? tabs+["Deer"]:tabs
    }
    func tabWidth(_ g:Game)->Float {480/Float(atlasGroups(g).count)}
    func atlasItems(_ g:Game)->[Site] {
        let c=g.catalog, w=g.world, p=g.state.pos
        if g.state.aboard {return g.chartSites}
        let available:[Site]
        switch atlasGroup {
        case 1:
            let nearLoft=g.state.loftBook?.errand==nil ? Doocot.south:Doocot.north
            let nearby=g.berthSites+c.markers.filter{$0.type == .studio || $0.id==OldFerry.id || $0.id==nearLoft}
            available=nearby+g.liftSites+c.markers.filter{$0.type == .garage}.map(g.blackbirdAtlasSite)+c.markers.filter{$0.callBox}
        case 2:available=c.markers.filter{$0.type == .postcard}
        case 3:available=c.markers.filter{$0.type == .port}
        case 4:available=SurveyLens.sites
        default:
            let active=(g.liftGoal ?? g.blackbirdGoal()).map{[$0]} ?? (g.state.job?.goals ?? []).map{g.objective($0)}
            available=active+c.markers.filter{$0.type == .job || $0.type == .sprint || $0.type == .finish}
        }
        let local=available.filter{w.sameLand(p,$0.p)}
        if !local.isEmpty {return local}
        return [c.site(w.district(p)?.localPier ?? "end")]
    }
    mutating func cycleQuality(_ n:Int=1){let top=supportsRT ? 4:3;quality=(quality+n+top)%top}
}
func money(_ n:Int)->String {
    let k=n/1000
    return "£"+(k>0 ? String(k)+String(format:",%03d",n%1000):String(n))
}
func siteColor(_ m:Site)->Int {
    if m.liftStop {return mint}
    if m.callBox {return coral}
    switch m.type {
    case .finish:return orange
    case .studio:return coral
    case .garage:return skyBlue
    case .postcard:return lemon
    case .port:return grayText
    case .job,.sprint:return mint
    default:return lemon
    }
}
func siteCode(_ m:Site)->String {
    if m.id==PennyBank.crank {return "Q"}
    if m.id==PennyBank.main {return "L"}
    if m.id==PennyBank.first {return "£"}
    if m.id==PennyBank.second {return "W"}
    if m.id==PennyBank.call {return "T"}
    if m.id==PennyBank.gate {return "!"}
    if m.liftStop {return "2"}
    if m.callBox {return "T"}
    switch m.type {
    case .job,.sprint:return String(format:"%02d",m.story+1)
    case .finish:return "N"
    case .studio:return "FM"
    case .garage:return "+"
    case .postcard:return "*"
    case .port:return "F"
    case .board:return Doocot.isLoft(m.id) ? "L":m.id==OldFerry.id ? "D":"P"
    default:return "!"
    }
}
func clockString(_ hours:Float)->String {String(format:"%02d:%02d",Int(hours)%24,Int(hours*60)%60)}
extension Canvas {
    func draw(_ g:Game,_ view:Viewpoint,_ ui:Panels) {
        switch ui.page {
        case .title:title(g,ui)
        case .tickets:dayTickets(g,ui)
        case .pause,.confirm:pause(g,ui)
        case .help:help(ui)
        case .atlas:atlas(g,ui)
        case .album:postcards(g,ui)
        case .tapes:tapeBox(g,ui)
        case .photo:
            if ui.photoGuide {
                fade(0,752,1600,148,tar,0,0.93)
                let at=g.visible
                let sky=at.rain>0.76 ? "RAIN":at.rain>0.12 ? "DRIZZLE":at.wet>0.18 ? "CLEARING":"CLEAR"
                text("PHOTO MODE",45,816,16,mint,.black,.left,1,1.5)
                text(clockString(at.hours)+"   /   "+sky+"   /   "+String(Int(view.fov*180/pi))+"°",45,844,15,parchment,.mono)
                if ui.padActive {
                    text("RIGHT STICK  Orbit      LEFT STICK  Distance and lens      ↑  Hour      ↓  Weather      "+ui.padName("Y")+"  Reset",1548,816,15,parchment,.bold,.right)
                    text(ui.padName("X")+"  Hide guide      "+ui.padName("A")+"  Save PNG      "+ui.padName("B")+"  Back to journey",1548,844,15,mint,.bold,.right)
                } else {
                text("DRAG  Orbit      W S  Distance      Q E  Lens      T  Hour      R  Weather      0  Reset",1548,816,15,parchment,.bold,.right)
                text("H  Hide guide      P  Save PNG      ESC  Back to journey",1548,844,15,mint,.bold,.right)
                }
            }
        case .play:
            if g.mode == .street && g.littleLight != nil {return}
            if let fit=g.fitting {clothesShop(g,ui,fit)}
            else if let tin=g.biscuitPage,let visit=g.biscuitVisit {tinMenu(g,ui,tin,visit)}
            else if let sheet=g.reader {broadsheet(g,ui,sheet)}
            else if let lens=g.lens {surveyPanel(g,view,ui,lens)}
            else if g.mode == .street,let d=g.state.demo,let page=d.page {dealerPanel(g,ui,d,page,view)}
            else if view.salesInsert,g.state.demo?.stage == .settle {
                fade(0,765,1600,135,0x061219,0,0.68)
                airCaption(g,ui,view)
                let receive=(ui.padActive ? ui.padName("A"):"E")+"   Collect receipt"
                text(receive,1542,821,19,parchment,.bold,.right)
            }
            else if view.salesInsert,let d=g.state.demo {examPanel(g,ui,view,d)}
            else if let lamp=g.state.show,g.mode == .street {showPanel(ui,g.state,lamp)}
            else if g.mode == .street,let b=g.state.penny,b.moving {bankPanel(g,ui,b,view)}
            else if let b=g.visible.sale,g.mode == .street {saleOverlay(g,ui,b,view)}
            else if let b=g.state.boxOffice,b.locked,g.mode == .street {boxPanel(g,ui,b,view)}
            else if g.atLoft && g.mode == .street,let round=g.loft.round {loftCard(g,ui,round,view)}
            else if g.state.atOche && g.mode == .street,let d=g.state.darts {dartPanel(g,ui,d,view)}
            else if g.state.atDeck && g.mode == .street,let disc=g.state.pressing {sleeveBoard(g,ui,disc,view)}
            else if g.state.atScope && g.mode == .street,let r=g.state.sounds {receiver(g,ui,r)}
            else if let page=g.state.tow?.page,g.mode == .street {carbonCopy(ui,page)}
            else if ui.showHUD && g.flightView && g.mode == .street {flightCard(g,ui)}
            else if view.streetInsert && g.visible.february?.visit != nil && g.mode == .street {
                if ui.showHUD {
                    airCaption(g,ui,view)
                    if let (_,hint)=g.wickChoice {text(ui.hint("E","A")+"    "+hint,800,827,19,parchment,.bold,.center)}
                }
            }
            else if let p=g.visible.morning,(!p.openedHUD || view.streetInsert) && g.mode == .street {
                morningPanel(g,ui,p,view)
            }
            else if ui.showHUD && g.mode == .street {street(g,view,ui);cornerCaption(g,view);airCaption(g,ui,view)}
            if let machine=g.crane,let j=g.state.job {craneBoard(g,view,ui,machine,j)}
            else if let board=g.relay,let j=g.state.job {circuit(board,j,ui)}
            else if let tape=g.recorder,let j=g.state.job {fieldPanel(tape,j,ui)}
            else if let desk=g.desk {console(desk,ui,g.state.job)}
            else if let v=g.passage {if ui.showHUD {crossingCard(v,ui)}}
            else if g.mode != .street {dialog(g,ui)}
        }
        if ui.timing && ui.page != .title {
            panel(542,10,516,29,5,tar,0.85)
            text(ui.stat,800,18,12,mint,.mono,.center,1,0,0,488)
        }
        if ui.statusSeconds>0 {
            panel(480,789,640,48,8,tar,0.94)
            text(ui.status,800,804,16,mint,.bold,.center,1,0,0,600)
        }
    }
    func compass(_ p:V2,_ size:Float,_ a:Float,_ c:Int) {
        let f=V2(sin(a),-cos(a)),r = -right(f)
        tri(p+f*size,p-r*size*0.72-f*size*0.78,p-f*size*0.46,c)
        tri(p+f*size,p+r*size*0.72-f*size*0.78,p-f*size*0.46,c)
    }
    func antlers(_ p:V2,_ radius:Float,_ tint:Int) {
        disc(p,radius+1.5,tar,0.93,18)
        let k=radius*0.1
        for side:Float in [-1,1] {
            func at(_ x:Float,_ y:Float)->V2 {p+V2(side*x*k,y*k)}
            let base=at(1,-0.5),branch=at(5.8,-3.3)
            line(base,branch,1.8*k,tint)
            line(branch,at(7,-7),1.9*k,tint)
            line(at(3.7,-2),at(2.4,-6.8),1.7*k,tint)
            tri(at(0,-1.1),at(4,0),at(0,7.8),tint)
            tri(at(2,2.4),at(3,0.7),at(7.6,0.4),tint)
        }
    }
    // In the cabin keep the driving directions with the minimap, leaving
    // the rear-view mirror and the road over the dashboard clear.
    func seatCard(_ from:Int,_ bottom:Float) {
        for k in from..<v.count {
            let pos=v[k].pos
            v[k].pos.x=38+(pos.x-38)*0.926
            v[k].pos.y=591+(pos.y-bottom)*0.926
        }
    }
    func mini(_ g:Game,_ view:Viewpoint){
        let s=g.state,w=g.world
        let base=V2(158,742),radius:Float=112
        let f=unit(xz(view.forward)),r=right(f)
        let scale:Float=s.cycling ? 1.57:s.aboard ? mix(1.58,0.43,ease(1,18,abs(s.speed))):s.driving ? mix(1.23,0.67,sat(abs(s.speed)/35)):2.54
        func map(_ p:V2)->V2 {
            let d=p-s.pos
            return base+V2(dot(d,r),-dot(d,f))*scale
        }
        disc(base,radius+8,tar,0.88,96)
        disc(base,radius,0x26383a,0.94,96)
        clip=radius
        shoreline(base,s.pos,r,f,scale,V2(repeating:radius+1),13,true)
        let span=radius/scale+37
        let t=Tile(s.pos)
        let pad=Int(ceil(span/Tile.side))
        for j in -pad...pad {for i in -pad...pad {
            let tile=t.offset(i,j)
            if let lots=g.catalog.tiles[tile] {
                for lot in lots where lot.size.x>5 && lot.kind != .tree && lot.kind != .pine && lot.kind != .oak {
                    let a=map(lot.p)
                    if distance_squared(a,base)>sq(radius+21) {continue}
                    let along=dir(lot.yaw)
                    let z=V2(dot(r,along),-dot(f,along))*(lot.size.z*scale*0.5)
                    let x=V2(dot(r,right(along)),-dot(f,right(along)))*(lot.size.x*scale*0.5)
                    quad(a-x-z,a+x-z,a+x+z,a-x+z,0x465357)
                }
            }
            if let list=w.drawing[tile] {
                for seg in list {
                    let a=map(seg.a),b=map(seg.a+seg.delta)
                    if distance_squared(a,base)>sq(radius+16) {continue}
                    let width=max(3.3,seg.half*scale*2)
                    let d=unit(b-a)*1.28
                    line(a-d,b+d,width,0x879390)
                }
            }
        }}
        patrolCoverage(g,map,span)
        redwayLines(map,scale,s.pos,span)
        if FirthBank.near(s.pos,span) {
            ferryLine(map,scale)
        }
        if s.pos.y<3600 {
            chartDocks(g,base,scale,map)
        }
        if s.aboard && g.routeEnabled && g.goal != nil {
            chartLine(g.nav.points,map,base,scale)
        }
        if g.routeEnabled && g.goal != nil && !s.aboard && !SoundWatch.onIsland(s.pos) {
            var prev=map(s.pos)
            for p in g.nav.points.prefix(130) {
                let next=map(p)
                line(prev,next,5.2,lemon)
                disc(next,2.6,lemon,1,7)
                prev=next
                if distance_squared(next,base)>sq(328){break}
            }
        }
        for (i,h) in g.herds.enumerated() where abs(h.origin.y-s.pos.y)<span {
            let location=map(h.origin)
            if distance_squared(location,base)>sq(102) || distance_squared(location,base)<sq(21) {continue}
            let need=SurveyLens.unrecorded(i,s.sightings ?? 0)
            antlers(location,11.5,need.hind || need.stag ? lemon:mint)
        }
        if let lap=s.trial,let rival=s.rival(lap.east),let pose=rival.pose(lap.elapsed) {
            let p=map(V2(pose.x,pose.y))
            if distance_squared(p,base)<sq(99) {
                compass(p,10,angle(pose.z-yawOf(f)),tar)
                compass(p,8,angle(pose.z-yawOf(f)),parchment)
            }
        }
        for a in g.traffic {let p=map(a.p);if distance_squared(p,base)<sq(radius) {disc(p,2.45,0x344443)}}
        if s.law.level>0 && !s.law.seen,let spot=s.law.report {
            let p=map(spot.p)
            if distance_squared(p,base)>sq(15) && distance_squared(p,base)<sq(96) {
                let r=Float(10)+sin(s.clock*4)*2
                ring(p,r,3.4,tar)
                ring(p,r,1.65,lemon)
                disc(p,2.85,lemon)
            }
        }
        for m in g.catalog.markers where abs(m.p.y-s.pos.y)<span && g.streetSite(m) {
            let p=map(m.id=="getaway" ? g.objective(m.id).p:m.p)
            if distance_squared(p,base)<sq(109) && distance_squared(p,base)>sq(14) {
                disc(p,8.2,tar);disc(p,6.5,siteColor(m))
                text(siteCode(m),p.x,p.y-3.2,6.4,tar,.black,.center)
            }
        }
        if let m=g.goal {
            let goal=map(m.p)
            if s.aboard && distance_squared(goal,base)<sq(99) {
                ring(goal,8.7,2,lemon)
                disc(goal,3.4,lemon)
            }
            if s.blackbird?.order != nil && distance_squared(goal,base)<sq(92) {blackbirdPin(goal)}
            let v=goal-base
            if length(v)>92 {
                let bearing=s.aboard && g.nav.next>8 ? map(s.pos+dir(s.yaw+g.nav.turn)*35)-base:v
                pin(base+unit(bearing)*98,lemon,6.4)
            }
        }
        if let stand=s.plover.stand,distance_squared(stand,s.pos)<sq(122) {
            let p=map(stand)
            disc(p,7.8,tar);disc(p,5.6,mint);disc(p,2.6,tar)
        }
        if s.ride==nil, s.job==nil, s.blackbird?.order==nil, s.pos.x > -3500 {
            for i in Lift.line.indices where s.liftOffered(i) {
                let p=g.catalog.site(Lift.line[i].marker).p
                if distance_squared(p,s.pos)<sq(span),distance_squared(base,map(p))<sq(102) {pipMark(map(p))}
            }
        }
        if !s.motoring {
            for car in s.parked where distance_squared(car.p,s.pos)<sq(50) {
                let p=map(car.p);disc(p,4.8,tar);disc(p,3.3,parchment)
            }
        }
        patrolUnits(g,map,base,f)
        compass(base,14,angle(s.yaw-yawOf(f)),tar)
        compass(base,10.8,angle(s.yaw-yawOf(f)),mint)
        clip=0
        ring(base,radius+0.9,2.6,parchment,0.72,97)
        let north=base+V2(-f.x,-f.y)*133
        disc(north,12,tar);text("N",north.x,north.y-5.6,11,parchment,.black,.center)
        if s.motoring {
            let q=s.cycling ? s.plover.energy:sat(s.integrity/100)
            arc(base,117.5,5,pi*0.24,pi*0.76,0x202e38)
            arc(base,117.5,5,pi*0.24,pi*(0.24+q*0.52),q<0.3 ? coral:mint)
        }
    }
    func street(_ g:Game,_ view:Viewpoint,_ ui:Panels){
        let s=g.state
        let w=g.world
        fade(0,0,1600,182,0x091624,0.32,0)
        fade(0,644,1600,256,0x051420,0,0.39)
        if s.aboard {boatHUD(g,view,ui);return}
        if let j=s.job,let trip=j.shift,trip.insert != nil {dutyCard(g,ui,j,trip);return}
        let foot=g.goal.map{[$0]} ?? []
        let tags=s.sounds != nil ? foot:(s.job?.goals.map{g.objective($0)} ?? foot)
        let studio=g.catalog.studio(s.pos)
        let inside=studio?.inside(s.pos)==true
        for m in tags where (!inside || m.id==studio?.id) && s.trial==nil {
            let d=distance(m.p,s.pos)
            if d>400 || d<3.5 {continue}
            let door=m.id=="yardKey" && !MeltShop.inside(s.pos)
            let exit=m.id=="getaway" && MeltShop.inside(s.pos)
            let quay=m.id==OldFerry.id && !OldFerry.inside(s.pos)
            let sitePosition=quay ? OldFerry.door:door || exit ? MeltShop.door:m.type == .studio && !inside ? (g.catalog.studio(m.p)?.outside ?? m.p):m.p
            let pos=v3(sitePosition,g.catalog.contactY(sitePosition)+(m.id==OldFerry.id ? 1.79:m.type == .studio ? 2.14:2.65)+sin(s.clock*2.5)*0.11)
            guard let q=view.project(pos),abs(q.x)<0.96,q.y<0.73,q.y>(-0.58) else {continue}
            let x=800+q.x*800,y=450-q.y*450
            let color=m.id==g.goal?.id ? lemon:mint
            let a:Float=clamp(23-d*0.05,10,21)
            quad(V2(x,y-a),V2(x+a,y),V2(x,y+a),V2(x-a,y),tar,0.92)
            let r=a*0.77
            quad(V2(x,y-r),V2(x+r,y),V2(x,y+r),V2(x-r,y),color)
            text(siteCode(m),x,y-5.5,11,tar,.black,.center)
            if d>13 {
                let label=metric(d)
                let width=font.width(label,12,.bold)+21
                panel(x-width/2,y-a-31,width,27,5,tar,0.9)
                text(label,x,y-a-24,12,parchment,.bold,.center)
            }
        }
        if !inside && s.job == nil && !s.firstCar,let car=s.parked.first,distance_squared(car.p,s.pos)<sq(65),let q=view.project(w.groundPoint(car.p,2.34)),abs(q.x)<0.96 {
            let x=800+q.x*800,y=450-q.y*450
            if y>134 && y<660 && distance_squared(s.pos,car.p)>10 {
                panel(x-61,y-20,122,34,6,tar,0.87)
                text("MIDGE GT",x,y-10,13,parchment,.black,.center,1,1)
                tri(V2(x-7,y+13),V2(x+7,y+13),V2(x,y+20),mint)
            }
        }
        mini(g,view)
        let code=w.nearest(s.pos)
        let current=code.id>=0 ? w.roads[code.id].code:"OFF ROAD"
        let walk=g.catalog.walks.first{distance_squared($0.record,s.pos)<sq(15)}
        let works=distance_squared(s.pos,MeltShop.center)<sq(43) && (MeltShop.inside(s.pos) || g.catalog.driveway(s.pos))
        let breakers=distance_squared(s.pos,g.catalog.site("buyer").p)<sq(15) && g.catalog.driveway(s.pos)
        let road=FirthBank.onDrive(s.pos) != nil ? "FERRY ROAD":works ? "KELHAM WORKS":breakers ? "LEEDS BREAKERS":walk.map{$0.close ? "CATHEDRAL CLOSE":"WHEAL SOUTH"} ?? (inside ? "RECORDING STUDIO":studio?.id=="tideStudio" && g.catalog.paved(s.pos) ? "KYNANCE  /  TIDE FM":LizardYard.contains(s.pos) ? (s.pos.x<0 ? "LAST STOP  /  A3083":"SOUTHWAVE  /  A3083"):code.edge>2 ? "OFF ROAD":current)
        let place=inside ? (studio?.name ?? "Studio"):(g.lastArea.isEmpty ? w.area(s.pos):g.lastArea)
        let noticeSpace:Float=g.noticeClock>0 && !g.notice.isEmpty ? 233:335
        let labelWidth=min(noticeSpace,font.width(place,23,.black)+20)
        text(place,298,805,23,0x061319,.black,.left,0.92,0,0.08,labelWidth)
        text(place,296,803,23,parchment,.black,.left,1,0,0.08,labelWidth)
        let location=gridLocation(s) ?? (Redway.onPath(s.pos,0.4) ? "REDWAY":distance_squared(s.pos,Redway.lantern)<sq(10) ? "COURTYARD CINEMA":g.atRemoteStation ? (SoundWatch.inside(s.pos) ? "SOUND WATCH":"SLIPWAY"):g.landing != nil ? "PONTOON":road)
        text(location+"   /   "+w.county(s.pos).uppercased(),298,840,12,mint,.black,.left,1,1.5,0,noticeSpace)
        let mounted=view.seat != nil
        if let crate=s.job?.flowers,let job=s.job {flowerGauge(g,ui,crate,job.quality)}
        let card=v.count
        if let lap=s.trial {gridHUD(g,lap,mounted)}
        else if let job=s.job,let trip=job.shift {dutyCard(g,ui,job,trip)}
        else if let job=s.job {
            let tint=job.contract.tint
            panel(38,36,436,127,11,tar,0.9)
            box(39,49,5,97,tint)
            text(job.contract.name.uppercased(),62,54,22,parchment,.black,.left,1,0,0.08,276)
            if job.sale?.ticking==false || job.sale?.deal == .saw || job.demo?.stage == .settle || job.change?.inTransit==false || job.boxOffice?.timed==false {text("OFF CLOCK",454,57,12,mint,.black,.right,1,1.16)}
            else {text(duration(job.time),454,54,18,job.time<=25 ? coral:lemon,.mono,.right)}
            let task:String
            if let crate=job.flowers {
                if crate.travelling {task=crate.secure ? "Drive carefully to St Mary’s Airport":"Secure the flowers or risk a loose load"}
                else {task=distance(s.pos,g.goal?.p ?? s.pos)<65 ? "Carry the crate to Air Freight":"Carry the flowers to a vehicle"}
            } else {task=job.goalText(s.law.level>0)}
            text(task,62,92,15,parchment,.plain,.left,1,0,0,390)
            var status=metric(g.nav.distance)+"   "+(g.goal?.title ?? "")
            if let tail=job.tail {status=towStatus(g,tail,status,ui)}
            if job.id==Redway.job {
                if g.nav.choice.hasSuffix("/plover") {status=metric(g.nav.distance)+"    Plover"}
                else if job.stage==0 && job.film?.open != true {status+="    /    "+ui.hint("G","→")+"    Switch"}
                else if job.stage==1 {status+="    /    "+(job.film?.printTitle ?? "Film")}
            }
            if let b=job.boxOffice {
                if b.goals.count>1 {status+="    /    "+ui.hint("G","→")+"    Switch"}
                if b.stage == .cab {
                    if b.spinning {axleMeter(b)}
                    else if !b.turned && !b.sliding && !b.shoved {
                        status=ui.hint("W","RT")+"   Shunt   /   "+ui.hint("E","A")+"   Turn    •    Clock starts on the move"
                    }
                }
                if b.stage == .run && s.law.level>0 {
                    status=b.confirmed ? "Stop cancelled   /   Call verified":b.canRing ? "Phone through   /   "+ui.hint("B","LB")+"   Horn":"Turn away from the hall   /   Try the A8"
                }
                if b.stage == .passenger {status="Go round to the nearside, on foot"}
                if b.stage == .desk {status="Front of house   /   Red talkback mic"}
            }
            if let b=job.change {
                if b.goals.count>1 {status+="    /    "+ui.hint("G","→")+"    Switch"}
                else if b.stage == .keys {status="Alarm starts when you take the keys"}
                else if b.stage == .cabinet {status=b.hand==true ? "Hand crank    /    \(b.bangs) of 3 knocks":"Electric    /    Full volume"}
                else if b.stage == .driving {status=metric(g.nav.distance)+"   /   "+(b.money==true ? "Parcel 83":"Win")+"    •    \(Int(s.integrity))%"}
            }
            if [0,5,9].contains(job.id) {status+="    /    CASE \(Int(job.quality))%"}
            if job.id==6 && job.stage==1 {status="OVER LIMIT   "+String(format:"%.1f / 5.0s",job.over)}
            if let d=job.demo,let word=gridCue(d,g,ui) {status=word}
            if let b=job.sale {
                status=g.saleStatus
                if b.goals.count>1 {status=status.replacingOccurrences(of:"Switch route",with:ui.hint("G","→")+"   Switch")}
            }
            text(status.uppercased(),62,127,12,tint,.bold,.left,1,0.6,0,381)
            box(58,152,396,3,0x304047)
            let budget=job.pressing==nil ? job.contract.seconds:Pressing.duration
            if let sale=job.sale,!sale.ticking || sale.deal == .saw {
                for i in 0..<10 {
                    let full=Float(i)*10<sale.haul
                    box(58+Float(i)*39.6,152,37.1,3,full ? (sale.haul<35 ? coral:tint):0x455156)
                }
            } else if let b=job.boxOffice,!b.timed {
                let steps=[BoxStage.yard,.inside,.cab,.run,.passenger,.hall,.desk,.window]
                for (i,k) in steps.enumerated() {
                    box(58+Float(i)*49.5,152,46.5,3,k.rawValue<=b.stage.rawValue ? tint:0x455156)
                }
            } else if let b=job.change,!b.inTransit {
                let count=OpeStage.escape.rawValue
                for i in 0..<count {
                    box(58+Float(i)*396/Float(count),152,396/Float(count)-3,3,i<=b.stage.rawValue ? tint:0x455156)
                }
            } else {box(58,152,396*sat(job.time/budget),3,tint)}
        } else if let ride=s.ride {
            liftCard(g,ride)
        } else if s.blackbird?.order != nil {
            blackbirdCard(g,ui)
        } else if let m=g.closest,m.type == .job,m.id != g.goal?.id,!s.driving,contracts.indices.contains(m.story) {
            panel(38,36,368,90,11,tar,0.90)
            box(39,50,5,62,mint)
            text("JOB  "+siteCode(m)+"    /    "+contracts[m.story].sender,60,52,11.5,mint,.black,.left,1,1,0,318)
            text(m.title,60,79,24,parchment,.black,.left,1,0,0.065,318)
        } else if g.routeEnabled,let goal=g.goal {
            let name=goal.title
            let desc=goal.type == .job || goal.type == .sprint ? "JOB  "+siteCode(goal):goal.type == .finish ? "NORTH COAST":"WAYPOINT"
            panel(38,36,368,90,11,tar,0.9)
            box(39,50,5,62,lemon)
            text(desc+"    /    "+metric(g.nav.distance).uppercased(),60,52,11.5,lemon,.black,.left,1,1.6)
            text(name,60,79,24,parchment,.black,.left,1,0,0.065,318)
        }
        let navigating=s.demo?.stage != .descent && g.routeEnabled && s.trial==nil && (s.driving || (s.cycling && g.deliveringFilm)) && g.nav.distance>22 && g.nav.next>2 && g.nav.next<240
        if navigating {
            let y:Float=s.job == nil ? 136:173
            panel(38,y,329,59,9,tar,0.88)
            let icon=V2(69,y+29)
            let a:Float=abs(g.nav.turn)<0.5 ? 0:g.nav.turn>0 ? 1:-1
            let off=V2(a*11,-6)
            line(icon+V2(0,15),icon+V2(0,-6),4,mint)
            line(icon+V2(0,-6),icon+off,4,mint)
            compass(icon+off,10,a*pi/2,mint)
            text(g.nav.tip,99,y+10,14.4,parchment,.bold)
            text(metric(g.nav.next)+"   /   "+g.nav.code,99,y+34,11.4,mint,.bold,.left,1,0.62)
        }
        if mounted && s.trial==nil {
            let lower:Float=s.job == nil ? 126:163
            seatCard(card,lower+(navigating ? 69:0))
        }
        if let tail=s.tow {towGauge(g,tail,ui)}
        panel(1308,35,254,48,8,tar,0.87)
        text(clockString(s.hours),1327,50,15,grayText,.mono)
        box(1407,47,1.3,24,grayText,0.62)
        text(money(s.cash),1543,49,18,mint,.black,.right)
        if s.law.level>0 {
            let police=s.law,col=police.seen ? coral:lemon
            panel(1235,94,327,98,10,tar,0.94)
            text(police.arrest>0.18 ? "BUSTING":police.seen ? "WANTED":"SEARCHING",1253,111,19,col,.black,.left,1,0.7,0,149)
            if let air=police.getaway?.kite {
                let hue=air.onBeam ? coral:skyBlue
                let hub=V2(1428,119)
                line(hub+V2(-12,-8),hub+V2(9,-8),2.2,hue)
                line(hub+V2(-1,-8),hub+V2(-1,0),2.4,hue)
                line(hub+V2(1,0),hub+V2(12,-4),2.7,hue)
                line(hub+V2(12,-6),hub+V2(12,-1),2,hue)
                box(hub.x-9,hub.y-3,12,6,hue,1,2)
                if air.intensity>0.08 {
                    tri(hub+V2(-8,4),hub+V2(-17,13),hub+V2(-6,13),hue,air.intensity)
                }
            }
            for i in 0..<3 {
                let x=1457+Float(i)*31
                box(x,109,20,21,i<police.level ? col:0x3f4d57,1,6)
                if i==2 && police.level==2,let pace=police.getaway?.pursuitPace,pace>0 {
                    let h=20*sat(pace/Getaway.paceWindow)
                    box(x,130-h,20,h,lemon,1,3)
                }
            }
            text(police.getaway?.hint ?? (police.seen ? "Break line of sight":"Stay out of view"),1254,145,14,parchment,.plain,.left,1,0,0,282)
            box(1254,173,286,5,0x405059)
            let fraction=police.arrest>0.05 ? police.arrest/3.9:police.cold/police.searchTime
            box(1254,173,286*sat(fraction),5,col)
        }
        if let i=g.approachingHerd,abs(s.speed)>2.97 {
            let delta=g.herds[i].origin-s.pos
            let mark=dot(delta,right(s.direction))<0 ? "LEFT":"RIGHT"
            let caution=g.herds[i].alarm>0
            let herdY:Float=s.law.level>0 ? 203:97
            panel(1250,herdY,312,70,9,tar,0.91)
            antlers(V2(1284,herdY+35),20,caution ? coral:lemon)
            text("RED DEER   /   "+mark+"   \(metric(length(delta)))",1316,herdY+13,13.6,caution ? coral:lemon,.black,.left,1,0.6)
            text(caution ? "Give the herd time to settle":"Stop for photos on foot",1316,herdY+39,14,parchment,.bold)
        }
        if s.cycling {
            let bike=s.plover
            panel(1290,730,272,133,10,tar,0.92)
            text("PLOVER    /    FREEHUB",1310,746,12,mint,.black,.left,1,1.25)
            text(String(s.mph),1310,770,39,parchment,.black,.left,1,0,0,62)
            text("MPH",1382,793,11.5,grayText,.black)
            text(String(format:"%.2f MI",bike.odometer*0.000621371),1541,787,15,parchment,.bold,.right,1,0,0,108)
            let label=ui.hint("SHIFT","RB")+"   Sprint"
            text(label,1310,828,13,parchment,.bold)
            line(V2(1427,836),V2(1540,836),6,0x415158)
            if bike.energy>0.01 {line(V2(1427,836),V2(1427+113*bike.energy,836),6,bike.energy<0.2 ? orange:mint)}
        } else if s.driving,view.seat != nil {
            if s.integrity<44 {
                panel(1363,820,199,43,7,tar,0.9)
                text("CONDITION   \(Int(s.integrity))%",1462,834,13,coral,.black,.center)
            }
        } else if s.driving {
            let p=V2(1443,765)
            let ratio=DrivingSeat.ratio(s)
            disc(p,103,tar,0.83,88)
            arc(p,101,5,0.83*pi,2.17*pi,0x4b5c62)
            arc(p,101,6,0.83*pi,(0.83+1.34*ratio)*pi,ratio>0.84 ? orange:mint)
            for j in 0...20 {
                let a=(0.83+1.34*Float(j)/20)*pi
                let d=V2(cos(a),sin(a))
                line(p+d*89,p+d*95,j%5==0 ? 2.9:1.2,j>17 ? coral:parchment,0.84)
            }
            let speed=String(format:"%03d",s.mph)
            text(speed,p.x-4,p.y-37,55,parchment,.black,.center,1,-2,0.12,151)
            text("MPH",p.x+2,p.y+29,12.5,grayText,.black,.center,1,2)
            let gear=DrivingSeat.gear(s)
            panel(p.x-17,p.y+54,34,29,5,mint)
            text(gear,p.x,p.y+60,15,tar,.black,.center)
            if s.integrity<44 {text("CONDITION   \(Int(s.integrity))%",p.x,637,13,coral,.black,.center)}
        } else {
            panel(1303,814,259,49,8,tar,0.8)
            let pace=s.job?.flowers==nil ? "Sprint":"Hurry"
            text(ui.hint("SHIFT","RB") + "   "+pace+"      "+ui.hint("M","↑")+"   Map",1432,830,13,parchment,.bold,.center)
        }
        var prompt="",keyName="E"
        if let (_,word)=g.wickChoice {prompt=word}
        else if let (button,word)=g.morningPrompt {(keyName,prompt)=(button,word)}
        else if let (button,word)=g.salePrompt {(keyName,prompt)=(button,word)}
        else if g.atLongStay {prompt=g.nextWatch==6 ? "Long Stay   /   Tea at sunrise   •   06:00":"Long Stay   /   Tea at six   •   18:00"}
        else if g.chipOrder {prompt=s.hotChips ? "Still hot   /   Sprint boost":"Cod Shop   /   Chips   £3   /   Sprint boost"}
        else if let shop=g.ragNearby {prompt="Back on the Rail    /    "+shop.town+"    ·    Try on"}
        else if let (key,title)=g.biscuitPrompt {prompt=title;keyName=key}
        else if let place=g.paperPlace {prompt="The Wrapper    /    "+place.edition.name+"    ·    Free"}
        else if let (key,label)=g.demoPrompt {(keyName,prompt)=(key,label)}
        else if let (key,label)=g.ticketPrompt {(keyName,prompt)=(key,label)}
        else if let (key,label)=g.pennyPrompt {(keyName,prompt)=(key,label)}
        else if let (key,label)=g.tailHint {(keyName,prompt)=(key,label)}
        else if let job=s.job,let trip=job.shift {(keyName,prompt)=dutyHint(g,job,trip)}
        else if let (button,label)=redwayPrompt(g) {keyName=button;prompt=label}
        else if g.deliveringFilm && !s.cycling {
            if s.job?.film?.open==true && s.job?.stage==0 {keyName="WASD";prompt="Walk to the open shutter"}
            else if let stand=s.plover.stand {keyName="WASD";prompt="Plover   /   "+metric(distance(stand,s.pos))}
        } else if s.cycling {
            if let m=g.closest {keyName="F";prompt="Step off  /  "+m.title}
            else if abs(s.speed)<0.88 {keyName="F";prompt="Park the Plover"}
        } else if let (button,label)=g.liftPrompt {
            keyName=button;prompt=label
        } else if let ride=s.ride {
            if ride.stopping || s.law.level>0 {prompt=""}
            else if g.closest?.type == .garage {prompt="Workshop"}
        } else if let (button,label)=g.blackbirdPrompt {
            keyName=button;prompt=label
        } else if let m=g.closest,m.callBox {
            if s.driving {keyName="F";prompt="Get out   /   Wick line"}
            else {prompt="Call Mags   /   Wick"}
        } else if let m=g.closest,Doocot.isLoft(m.id) {
            if s.driving {keyName="F";prompt="Step out at the loft"} else {prompt=g.loftPrompt(m)}
        } else if let m=g.closest,m.id==OldFerry.id {
            prompt=s.darts==nil ? "Play darts with Isla":"Resume 301 with Isla"
        } else if let m=g.closest,m.id==Pressing.flip {
            prompt=s.job==nil ? "Practise at the record deck":"Play the marked sleeve"
        } else if let m=g.closest,m.id==Sounding.back {
            prompt="Give Joss the log"
        } else if let pier=g.landing {
            keyName="F";prompt="Board pilot boat  /  "+pier.title
        } else if g.securingFlowers {
            prompt="Tighten a strap in the green band"
        } else if g.workstationInReach && s.job?.id==Sounding.job && s.job?.stage==1 {
            prompt="Tune the receiver"
        } else if let m=g.closest {
            if s.driving && m.type != .port && m.type != .garage && m.type != .record && m.type != .sprint && m.id != "buyer" {keyName="F";prompt="Get out  /  "+m.title}
            else {
                switch m.type {
                case .postcard:prompt="Collect  /  "+m.title
                case .job,.sprint:prompt="Take job  /  "+m.title
                case .finish:prompt="Sign the coast book"
                case .garage:
                    prompt=g.cairnRecallLane?.id == m.id ? "Recall Cairn Six":"Open workshop"
                case .studio:prompt=s.job?.id==10 && s.job?.bits==3 && m.id=="tideStudio" ? "Mix the station ident":"Record a mix  /  "+m.title
                case .vault:prompt=m.id=="yardKey" ? "Use the travelling crane":m.title
                case .sound:prompt="Set up the recorder  /  "+m.title
                case .port:prompt=w.crossing(m.id) == nil ? "Ferry closed":"Sail to "+m.title
                case .cache:keyName="F";prompt="Enter Kestrel"
                default:prompt=m.title
                }
            }
        } else if !s.driving,s.job==nil,OldFerry.inside(s.pos) {
            keyName="WASD";prompt="Step up to the brass line for darts"
        } else if !s.driving,s.job==nil,distance_squared(s.pos,OldFerry.door)<sq(3.7) {
            keyName="WASD";prompt="The Old Ferry  /  Come in for darts"
        } else if !s.driving,let room=g.catalog.studio(s.pos),room.inside(s.pos) {
            keyName="WASD";prompt="Walk behind the mixing desk"
        } else if !s.driving,let room=g.catalog.studio(s.pos),distance_squared(s.pos,room.outside)<sq(4),(s.job==nil || s.job?.goals.contains(room.id)==true) {
            keyName="WASD";prompt="Enter "+room.name+" to record your own radio track"
        } else if g.departureInView {
            prompt=s.flightTime<PostFlight.lift+13 ? "Watch your freight take off":"Watch the return flight"
        } else if let i=g.nearbyHerd,!s.driving || abs(s.speed)<3 {
            if s.driving {keyName="F";prompt="Get out  /  Wildlife photography"}
            else {prompt="Wildlife camera   /   "+SurveyLens.names[i]}
        } else if g.bikeInReach {
            keyName="F";prompt="Ride  /  Plover"
        } else if !s.driving,let i=g.nearbyCar {
            keyName="F";prompt=(s.job?.flowers==nil ? "Drive  /  ":"Load crate  /  ")+s.parked[i].model.name
        } else if g.showIntro>0 && !s.driving {
            keyName="WASD";prompt="Move to the tape case or a car"
        } else if g.showIntro>0 {keyName="WASD";prompt="Drive   •   Space to handbrake"}
        var alternative:String?
        if !s.motoring,s.penny==nil,s.sale==nil,s.boxOffice==nil,keyName=="E",s.shift==nil,s.tow?.step != .lower {
            if g.bikeInReach {alternative="Ride  /  Plover"}
            else if let i=g.nearbyCar,!g.deliveringFilm {alternative="Drive  /  "+s.parked[i].model.name}
        }
        let besideBook=g.atSmallLight
        if besideBook && s.driving && prompt.isEmpty {keyName="F";prompt="Get out  /  Dunnet Head"}
        if besideBook && prompt.isEmpty {keyName="B";prompt=g.coastPip>0 ? "One more pip":"Two pips for the keeper"}
        let horn=besideBook && keyName != "B"
        if horn {alternative=g.coastPip>0 ? "One more pip":"Two pips for the keeper"}
        if keyName=="GAS" {keyName=ui.hint("W","RT")}
        else if keyName=="WHEEL" {keyName=ui.hint("WASD","LEFT STICK")}
        else if ui.padActive {
            switch keyName {
            case "WASD":
                keyName=s.driving ? ui.padName("RT"):"LEFT STICK"
                if s.driving {prompt="Drive    •    "+ui.padName("X")+" to handbrake"}
            case "F":keyName=ui.padName("Y")
            case "B":keyName=ui.padName("LB")
            case "G":keyName="→"
            case "SPACE":keyName=ui.padName("X")
            default:keyName=ui.padName("A")
            }
        }
        if !prompt.isEmpty && s.tow?.step != .lower {
            func tipWidth(_ button:String,_ label:String)->Float {
                font.width(label,16,.bold)+max(30,font.width(button,13,.black)+16)+53
            }
            func tip(_ button:String,_ label:String,_ start:Float,_ tint:Int) {
                let gap=key(button,start+13,741,tint,30)
                text(label,start+gap+26,747,16,parchment,.bold)
            }
            let first=tipWidth(keyName,prompt)
            let enter=horn ? ui.hint("B","LB"):ui.hint("F","Y")
            let size=first+(alternative.map{tipWidth(enter,$0)} ?? 0)
            let left=800-size*0.5
            panel(left,729,size,54,9,tar,0.91)
            tip(keyName,prompt,left,lemon)
            if let other=alternative {
                box(left+first,742,1,28,0x628584)
                tip(enter,other,left+first,mint)
            }
        }
        if g.noticeClock>0 && !g.notice.isEmpty {
            let notice=ui.promptText(g.notice)
            let width=min(632,font.width(notice,15,.bold)+45)
            let x=max(800,550+0.5*width)
            panel(x-width*0.5,809,width,43,7,tar,0.93)
            text(notice,x,822,15,parchment,.bold,.center,1,0,0,width-26)
        }
    }
}

extension Canvas {
    func morningPanel(_ g:Game,_ ui:Panels,_ p:Morning,_ view:Viewpoint) {
        let t=p.f
        for at:Float in [0,1.60] where t>=at && t<at+0.48 {
            fade(0,0,1600,900,0xfffcdf,0.56*(1-ease(0,0.46,t-at)),0.21*(1-ease(0,0.42,t-at)))
        }
        guard ui.showHUD,!p.quiet else {return}
        if p.title && p.clock<8.36 {return}
        airCaption(g,ui,view)
        if p.title {
            let walk=ui.padActive ? "LEFT STICK":"W A S D"
            let go=ui.hint("F","Y")
            text(walk+"    GET OUT     /     "+go+"    SLIDE ACROSS",800,845,17,parchment,.black,.center,1,1.7)
        } else if p.handedOver {
            let prompt=g.morningPrompt
            if let entry=prompt ?? (g.nearbyCar != nil && p.f<25 ? ("F","Drive the Midge"):nil) {
                let key=ui.hint(entry.0,entry.0=="F" ? "Y":"A")
                let w=font.width(entry.1,17,.bold)+font.width(key,16,.black)+71
                panel(800-w/2,804,w,50,9,tar,0.94)
                text(key,820-w/2,819,16,lemon,.black)
                text(entry.1,800+w/2-19,819,17,parchment,.bold,.right)
            }
        }
    }
}
