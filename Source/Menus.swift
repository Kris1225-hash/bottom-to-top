import Foundation
import simd

extension Canvas {
    // Hand-lettered radio dial. The taller centre marks form a pair
    // of broken lane lines, with the needle at Tide's frequency.
    func brand(_ x:Float,_ y:Float,_ scale:Float=1,_ t:Float=0) {
        let a=scale
        for (i,c) in [Int(0x07141f),0xe75c32,0xfff1d1].enumerated() {
            let d=Float(2-i)*4*a
            text("HARD",x+19*a+d,y+d,101*a,c,.black,.left,1,-3*a,0.145,407*a)
            text("SHOULDER",x+d,y+118*a+d,82*a,c,.black,.left,1,-2.7*a,0.145,603*a)
        }
        for i in 0...35 {
            let u=Float(i)
            let power=sin((u+1.6)*0.43+t*1.85)+0.58*cos(u*1.77+t*3.4)
            let h=(7+abs(power)*32*(0.15+0.85*sin(pi*u/35)))*a
            let px=x+(461+8.5*u)*a
            let col=i<13 ? mint:i<25 ? lemon:orange
            box(px,y+57*a-h*0.5,5.3*a,h,col,1,1.9*a)
        }
        box(x+629*a,y+119*a,146*a,88*a,tar,1,14*a)
        box(x+625*a,y+113*a,146*a,88*a,lemon,1,14*a)
        text("FM",x+699*a,y+132*a,49*a,tar,.black,.center,1,-0.9*a,0.14,116*a)
        for i in 0...75 {
            let w:Float=i%5==0 ? 2.5:1.2
            let h:Float=i%5==0 ? 13:6
            box(x+(4+Float(i)*10.03)*a,y+234*a,w*a,h*a,parchment,i%5==0 ? 0.86:0.56)
        }
        box(x+356*a,y+224*a,6*a,30*a,orange,1)
    }
    func title(_ g:Game,_ ui:Panels) {
        fade(0,0,1200,900,0x06131f,0.91,0,false)
        fade(0,665,1600,235,0x06131f,0,0.82)
        let bob=2.4*sin(ui.seconds*1.18)
        disc(V2(92,75),6,orange,0.83+0.17*sin(ui.seconds*2))
        text("ON AIR     /     TIDE  97.4",113,68,14,mint,.black,.left,1,1.8)
        brand(89,111+bob,0.93,ui.seconds)
        text("THE LIZARD     ↑     DUNNET HEAD",89,377,15,parchment,.black,.left,1,2.15)
        let choices=ui.titleItems
        for (i,item) in choices.enumerated() {
            let y=DayTicketBook.titleY+Float(i)*DayTicketBook.titleStep
            let active=ui.cursor==i
            if active {
                box(82,y,344,50,lemon,1,9)
                box(429,y,7,50,lemon,1,9)
                compass(V2(402,y+25),8.2,pi/2,tar)
            }
            let tint=active ? tar:parchment
            text(item.uppercased(),106,y+15,19,tint,.black,.left,1,0.35,0.076)
            if item=="Quality" {
                text(ui.preset.name.uppercased(),377,y+18,12,active ? tar:mint,.black,.right,1,0.6)
            }
        }
        if let a=ui.latest,ui.hasSave {
            let whereAt=g.world.area(a.run.pos)
            text("LAST STOP    /    "+whereAt.uppercased()+"    /    "+money(a.run.cash),89,781,13,mint,.bold,.left,1,1.2)
        }
        box(83,818,1436,1.4,parchment,0.47)
        text("↑ ↓   Select      "+ui.hint("RETURN","A")+"   Choose      ← →   Quality",86,846,14,parchment,.bold,.left,1,0.4)
        text("44.5 KM   /   MAINLAND",1517,845,14,parchment,.black,.right,1,1.6)
    }
    func pause(_ g:Game,_ ui:Panels) {
        let choices=ui.pauseItems(g)
        box(0,0,1600,900,0x06131f,0.51)
        panel(66,54,585,792,16,tar,0.967)
        text("ON HOLD",110,102,50,parchment,.black,.left,1,-1.5,0.14)
        if let id=ui.day.playing {
            text("DAY TICKET  /  "+String(format:"%02d",id+1),603,122,14,lemon,.black,.right,1,1.13)
        }
        text(g.world.area(g.state.pos).uppercased()+"    /    "+clockString(g.state.hours),113,179,14,mint,.black,.left,1,1.66)
        for (i,item) in choices.enumerated() {
            let y=233+Float(i)*ui.rowHeight(g)
            let on=ui.cursor==i
            if on {box(108,y,482,ui.rowHeight(g)-2,lemon,1,6)}
            let tow=item=="Return to road" && (g.needsTow || g.state.sounds != nil)
            text(tow ? "Coastguard tow":item,126,y+13,18,on ? tar:parchment,.bold)
            let value:String
            switch item {
            case "Quality":value=ui.preset.name
            case "Audio":value=ui.audio ? "On":"Off"
            case "Show HUD":value=ui.showHUD ? "On":"Off"
            case "Frame timings":value=ui.timing ? "On":"Off"
            case "Return to road" where g.state.trial != nil:value="Ends lap"
            case "Return to road" where g.state.job != nil:value="−8 sec"
            default:
                let keys=["Road atlas":"M","Postcards":"O","Tape box":"N","Save journey":"K","Load manual save":"L","Return to road":"R"]
                value=ui.padActive ? "":keys[item,default:""]
            }
            let rescue=g.state.job != nil ? "Ends job":"£"+String(min(45,g.state.cash))
            text(tow ? rescue:value,565,y+15,14,on ? tar:mint,.bold,.right)
        }
        text(ui.hint("ESC","B")+"  Back      ↑ ↓  Select      "+ui.hint("RETURN","A")+"  Choose",110,796,13,grayText,.bold)
        let right:Float=1485
        text("COAST LOG",right,131,15,mint,.black,.right,1,2.5)
        text(String(format:"%.1f MI",g.state.miles),right,163,45,parchment,.black,.right,1,-1.7,0.12)
        let items=[("JOBS",g.state.done.count,contracts.count),("POSTCARDS",g.state.collected.count,g.catalog.markers.filter{$0.type == .postcard}.count),("ESCAPES",g.state.escapes,-1)]
        for (i,row) in items.enumerated() {
            let y=248+Float(i)*46
            text(row.0,1233,y,14,parchment,.bold)
            text(String(row.1)+(row.2>0 ? " / "+String(row.2):""),right,y,15,mint,.mono,.right)
        }
        if ui.page == .confirm {
            box(0,0,1600,900,tar,0.73)
            panel(475,298,650,290,19,0x142839)
            text("New journey?",800,348,34,parchment,.black,.center)
            text("The next autosave replaces your last stop.",800,421,17,grayText,.plain,.center)
            text(ui.hint("RETURN","A")+"   Start over          "+ui.hint("ESC","B")+"   Keep driving",800,513,16,lemon,.black,.center)
        }
    }
    func help(_ ui:Panels) {
        box(0,0,1600,900,tar,0.95)
        text("DRIVER’S HANDBOOK",80,71,51,parchment,.black,.left,1,-1.7,0.12)
        let switchTo=ui.padGuide ? "KEYBOARD":"CONTROLLER"
        text(ui.hint("F8","Y")+"   TEST PAD       "+ui.hint("TAB","X")+"   "+switchTo+"       "+ui.hint("ESC","B")+"   BACK",1518,83,16,mint,.black,.right,1,1.3)
        let rows=ui.padGuide ? [
            [("LEFT STICK","Walk or steer"),("RT / LT","Accelerate and brake or reverse"),("RB / RT","Sprint on foot"),("X","Jump or handbrake"),("Y","Enter or exit below 7 mph"),("A","Interact, accept or retry"),("LB / L3","Sound the horn"),("B","Look behind or go back")],
            [("RIGHT STICK","Look around"),(ui.sony ? "TOUCHPAD / ↑":"↑","Road atlas and jobs"),("↓","Change camera"),("←","Change radio station"),("→","Cycle job routes"),("D-PAD / L","Lists and relay tiles"),("MENU","Pause, save or load"),("VIEW / R3","Photo mode")],
            [("LB / RB","Rotate a relay tile"),("A","Test the relay or repair"),("X / Y","Tune or repaint in workshop"),("L / R STICK","Pan or zoom on atlas"),("X / Y","Pin or centre on atlas"),("L / R STICK","Lens and zoom or orbit photo"),("↑ / ↓","Change sun or rain in photo"),("A / X / Y","Shoot, hide guide or reset")]
        ] : [
            [("W A S D","Walk or drive"),("SHIFT","Sprint on foot"),("SPACE","Jump or handbrake"),("F","Enter or exit below 7 mph"),("E","Interact, accept or retry"),("R","Return to the road"),("B","Sound the horn"),("X","Look behind")],
            [("DRAG","Look around"),("←  →","Rotate camera while walking"),("C","Change camera"),("M / TAB","Road atlas and jobs"),("G","Cycle job routes"),("T","Change radio station"),("K / L","Manual save / load"),("ESC","Pause or cancel")],
            [("1 – 4","Change quality"),("P","Photo mode"),("H","Hide HUD or photo guide"),("I","Performance overlay"),("V","Toggle sound"),("U","Upgrade in workshop"),("Y","Repaint in workshop"),("⌘ F","Toggle full screen")]
        ]
        for (j,section) in rows.enumerated() {
            let x:Float=80+Float(j)*493
            text(["THE ROAD","LOOK & LISTEN","THE GARAGE"][j],x,185,15,mint,.black,.left,1,1.4)
            box(x,219,448,2,0x40535e)
            for (i,row) in section.enumerated() {
                let y=257+Float(i)*51
                let gap:Float=ui.padGuide ? (ui.sony ? 172:139):118
                let keys=ui.padGuide ? ui.legend(row.0):row.0
                text(keys,x,y,14,lemon,.black,.left,1,0,0,gap-14)
                text(row.1,x+gap,y,15.5,parchment,.plain,.left,1,0,0,448-gap)
            }
        }
        panel(78,705,1441,119,10,0x18303a)
        text("KEEP LEFT",109,729,16,lemon,.black,.left,1,0.7)
        paragraph("The yellow line follows your chosen job. Enter roundabouts clockwise and give way to the right. To shake a patrol, break sight behind buildings or pull away until the search bar fills. Hold still near the police and they can arrest you.",109,766,15.2,1370,parchment)
    }
    func dialog(_ g:Game,_ ui:Panels){
        if g.mode == .shop {workOrder(g,ui);return}
        if g.mode == .arrived {airCoast(g,ui);return}
        box(0,0,1600,900,0x06121d,0.44)
        if case .brief(let id)=g.mode {
            if g.routeSheet && g.sceneRoute != nil {
                if id==BusShift.job {dutyBook(g,ui)}
                else if id==Pressing.contract {marketChoice(g,ui)}
                else {gridBook(g,ui)}
                panel(638,811,324,47,6,tar,0.96)
                text(ui.hint("TAB","Y")+"    Back to the call",800,826,15.7,lemon,.bold,.center)
            } else {airBrief(g,ui,contracts[id])}
            return
        }
        if case .call=g.mode {airBrief(g,ui,nil);return}
        if case .summary(GridCourse.job,let pay)=g.mode,let result=g.gridResult {gridBook(g,ui,result,pay);return}
        var title="",kicker="",detail="",footer="",color=mint
        let height:Float=329
        switch g.mode {
        case .failed(let why):
            kicker="JOB FAILED";title=g.state.job?.contract.name ?? "Try again"
            detail=why;footer="E   Retry from checkpoint          ESC   Abandon";color=coral
        case .busted:
            kicker="BUSTED";title="Long arm of the law";detail="A £180 fine and a very stern talking-to."
            footer="E   Return to the road";color=coral
        case .wrecked:
            kicker="CAR WRECKED";title="That’ll buff out"
            detail="Roadside recovery costs £100. Find a workshop for a full repair."
            footer="E   Call recovery";color=coral
        case .summary(let id,let pay):airReceipt(g,ui,id,pay);return
        default:return
        }
        if ui.padActive {
            if footer.hasPrefix("E   ") {footer=ui.padName("A")+footer.dropFirst()}
            footer=footer.replacingOccurrences(of:"ESC   ",with:ui.padName("B")+"   ")
        }
        let y=(900-height)/2
        panel(382,y,836,height,18,tar,0.975)
        box(416,y+34,6,26,color,1,4)
        text(kicker,442,y+42,13,color,.black,.left,1,1.47)
        text(title.uppercased(),419,y+88,46,parchment,.black,.left,1,-0.97,0.1,735)
        paragraph(detail,423,y+174,18,736,parchment)
        if (g.mode == .busted || g.mode == .failed("Caught by the patrol")) && g.listeningIn && !g.band.arrest.isEmpty {
            let lines=g.band.arrest
            let top=y+height+16,high=24+Float(lines.count)*44
            panel(382,top,836,high,14,tar,0.97)
            for (i,line) in lines.enumerated() {
                let at=top+13+Float(i)*44
                airPortrait(line.voice,404,at,38)
                text(line.name,458,at+12,12.5,skyBlue,.black,.left,1,1.25,0,134)
                text(line.words,598,at+10,16.5,parchment,.bold,.left,1,0,0,590)
            }
        }
        box(422,y+height-87,751,1.3,0x435155)
        text(footer,423,y+height-54,17,lemon,.bold,.left,1,0,0,748)
    }
}

extension Canvas {
    func atlas(_ g:Game,_ ui:Panels) {
        let w=g.world,s=g.state
        let items=ui.atlasItems(g)
        let row=clamp(ui.atlasRow,0,items.count-1),selected=items[row]
        let origin=V2(519,455)
        let center=selected.p+ui.pan
        let scale=ui.zoom*0.54
        func screen(_ p:V2)->V2 {origin+(p-center)*V2(scale,-scale)}
        box(0,0,1600,900,0x162831)
        for j in 0..<23 {for i in 0..<27 {
            let p=V2(Float(i*40),Float(j*40))
            let c=center+(p-origin+20)*V2(1/scale,-1/scale)
            let n=noise(c*0.00133)
            box(p.x,p.y,40.1,40.1,n>0.53 ? 0x233f3e:0x27433e,0.92)
        }}
        shoreline(origin,center,V2(1,0),V2(0,1),scale,V2(545,462),17,false)
        for i in 0..<13 {box(Float(i*84),0,1,900,0xf5f2df,0.055);box(0,Float(i*84),1060,1,0xf5f2df,0.055)}
        let rad=770/scale
        func visible(_ p:V2)->Bool {abs(p.x-center.x)<rad && abs(p.y-center.y)<rad}
        if scale>0.19 {
            let at=Tile(center),n=Int(ceil(rad/128))
            for i in -n...n {for j in -n...n {
                if let lots=g.catalog.tiles[at.offset(i,j)] {
                    for l in lots where l.size.x>5.5 && ![Feature.tree,.oak,.pine,.rock].contains(l.kind) {
                        let p=screen(l.p),f=dir(l.yaw)
                        let x=right(f)*V2(scale,-scale)*(l.size.x/2)
                        let z=f*V2(scale,-scale)*(l.size.z/2)
                        quad(p-x-z,p+x-z,p+x+z,p-x+z,0x547067,0.79)
                    }
                }
            }}
        }
        for road in w.roads {
            if !w.sameLand(road.points[0].p,s.pos) {continue}
            if distance(road.points[0].p,center)>rad*1.45+road.meters {continue}
            let pitch=scale<0.09 ? 15:scale<0.29 ? 4:2
            let a=road.style
            let color=road.trunk ? 0xb7c8bf:a == .motorway ? 0x849eaf:a == .trail ? 0x73857d:0x80968e
            var last=road.points[0].p
            for i in 1..<road.points.count where i%pitch==0 || i==road.points.count-1 {
                let current=road.points[i].p
                if visible(last) || visible(current) {
                    let p=screen(last),q=screen(current),f=unit(q-p)
                    line(p-f,q+f,max(road.trunk ? 2:1,a.width*scale),color)
                }
                last=current
            }
        }
        redwayLines(screen,scale,center,rad)
        if visible(FirthBank.centre) || visible(FirthBank.mouth) {ferryLine(screen,scale)}
        if g.routeEnabled && !g.nav.points.isEmpty && s.sounds==nil && !g.needsTow {
            var old=screen(s.pos)
            for loc in g.nav.points {
                let p=screen(loc)
                if visible(loc) {line(old,p,4.54,lemon);disc(p,2.27,lemon,1,7)}
                old=p
            }
        }
        var used=[V2]()
        for place in w.towns where visible(place.p) && w.sameLand(place.p,s.pos) {
            let p=screen(place.p)
            if s.aboard && w.landings.contains(where:{distance_squared($0.point,place.p)*scale*scale<sq(107)}) {continue}
            if scale<0.09 && place.radius<222 {continue}
            if distance(p,origin)<58 || used.contains(where:{abs($0.y-p.y)<26 && abs($0.x-p.x)<150}) {continue}
            used.append(p)
            let word=place.name.uppercased()
            text(word,p.x+1,p.y+2,12.7,tar,.black,.center,0.91,1.5)
            text(word,p.x,p.y,12.7,parchment,.black,.center,0.93,1.5)
        }
        for m in g.catalog.markers where !s.aboard && visible(m.p) && w.sameLand(m.p,s.pos) && g.streetSite(m) {
            let p=screen(m.p),current=m.id==selected.id
            disc(p,current ? 17:11,tar)
            disc(p,current ? 14:9,siteColor(m))
            text(siteCode(m),p.x,p.y-4.6,9.2,tar,.black,.center)
        }
        if !s.aboard && s.ride==nil && s.job==nil {
            for lift in g.liftSites where visible(lift.p) && w.sameLand(lift.p,s.pos) {pipMark(screen(lift.p))}
        }
        if let target=g.blackbirdGoal(),visible(target.p) {blackbirdPin(screen(target.p))}
        if let block=s.law.getaway?.roadblock,visible(block) {
            let b=screen(block)
            line(b-V2(12,4),b+V2(12,4),10,tar);line(b-V2(12,4),b+V2(12,4),6,coral)
        }
        if s.aboard {pilotChart(g,ui,items,origin,scale,screen)}
        else if ui.atlasGroup==1 {
            for m in g.berthSites where visible(m.p) {
                let a=screen(m.p)
                disc(a,11.3,tar);disc(a,8.9,mint)
                text("P",a.x,a.y-4.75,10,tar,.black,.center)
            }
        }
        if !s.aboard && (ui.atlasGroup==4 || scale>0.37) {
            for (i,h) in g.herds.enumerated() where visible(h.origin) && w.sameLand(h.origin,s.pos) {
                let need=SurveyLens.unrecorded(i,s.sightings ?? 0)
                let p=screen(h.origin)
                antlers(p,ui.atlasGroup==4 ? 17:12,need.stag || need.hind ? lemon:mint)
            }
        }
        if s.goal=="@pin",let at=s.pin,visible(at) {
            let p=screen(at)
            pin(p,orange,13);text("YOUR PIN",p.x,p.y-33,12,parchment,.black,.center)
        }
        if !s.aboard && s.job==nil && (ui.atlasGroup != 4 || length(ui.pan)*scale>23) {
            let q=origin
            for d:Float in [-1,1] {
                line(q+V2(9*d,0),q+V2(18*d,0),2,parchment)
                line(q+V2(0,9*d),q+V2(0,18*d),2,parchment)
            }
        }
        let chosen=screen(selected.p)
        ring(chosen,24+sin(ui.seconds*3)*3,2.5,lemon)
        let player=screen(s.pos)
        compass(player,16,s.yaw,tar);compass(player,11,s.yaw,mint)
        panel(34,34,306,80,11,tar,0.94)
        text(s.aboard ? "PILOT CHART":"ROAD ATLAS",56,51,24,parchment,.black,.left,1,-0.6,0.08)
        text((w.district(s.pos)?.name.uppercased() ?? "MAINLAND")+"    /    "+String(format:"%d M",Int(100/scale)),56,88,10.5,mint,.black,.left,1,1.6)
        compass(V2(970,76),18,0,parchment)
        text("N",970,103,12,parchment,.black,.center)
        box(0,820,1055,80,tar,0.93)
        if s.aboard {
            let pan=ui.padActive ? "LEFT STICK   Pan     RIGHT STICK   Zoom":"WASD   Pan      + −   Zoom"
            text(pan+"      "+ui.hint("SPACE","Y")+"   Centre      "+ui.hint("M","B")+"   Back",38,850,14,parchment,.bold)
        } else if ui.padActive {
            text("LEFT STICK   Pan     RIGHT STICK   Zoom     "+ui.padName("Y")+"   Centre     "+ui.padName("X")+"   Pin     "+ui.padName("B")+"   Back",38,850,14,parchment,.bold)
        } else {
            text("WASD   Pan     + −   Zoom     SPACE   Centre     J / RIGHT CLICK   Pin     M   Back",38,850,14,parchment,.bold)
        }
        box(1040,0,560,900,tar)
        box(1040,0,4,900,lemon)
        text("DESTINATIONS",1084,53,31,parchment,.black,.left,1,-0.65,0.09)
        let groups=ui.atlasGroups(g),width=ui.tabWidth(g)
        for j in groups.indices {
            let x=1086+Float(j)*width,sel=ui.atlasGroup==j
            panel(x,117,width-10,38,5,sel ? mint:0x21323e)
            text(groups[j].uppercased(),x+width*0.5-5,130,12,sel ? tar:parchment,.black,.center,1,0.64,0,width-22)
        }
        let minRow=max(0,min(row-3,items.count-9)),limit=min(items.count,minRow+9)
        for j in minRow..<limit {
            let y=185+Float(j-minRow)*59.5,m=items[j],chosen=j==row
            let done=g.state.done.contains(m.story) || g.state.collected.contains(m.id)
            if chosen {panel(1075,y-6,488,55,7,0x25434b)}
            if ui.atlasGroup==4 {
                let need=SurveyLens.unrecorded(j,s.sightings ?? 0)
                antlers(V2(1105,y+21),15,need.hind || need.stag ? lemon:mint)
            } else {text(siteCode(m),1091,y+12,15,siteColor(m),.mono)}
            text(m.title,1135,y+2,16,chosen ? lemon:parchment,.bold,.left,1,0,0,280)
            var hint=m.type == .studio ? "ON FOOT   /   RECORD A MIX":m.type == .port ? (w.crossing(m.id) == nil ? "SERVICE CLOSED":"CAR + FOOT   /   "+w.area(m.p).uppercased()):done ? "COMPLETE":w.area(m.p).uppercased()
            if m.liftStop {hint="TWO PIPS   /   HORN TWICE IN A CAR"}
            if m.callBox {hint="ON FOOT   /   CALL MAGS"}
            if Blackbird.depots.contains(m.id) {hint="GARAGE   /   MEET BEV ON FOOT"}
            if m.id==Blackbird.pickup || m.id==Blackbird.handover {hint="BLACKBIRD SALVAGE"}
            if m.id==Doocot.south {hint="GLASGOW   /   SOUTH LOFT   /   ON FOOT"}
            if m.id==Doocot.north {hint=s.loftBook?.errand == .fetch ? "FETCH RUSTY":"BRING THE BRASS RING   /   £45"}
            if m.id==OldFerry.id {hint=s.darts==nil ? "NORTH KESSOCK   /   301 DOUBLE OUT":"NORTH KESSOCK   /   RESUME 301"}
            if m.id.hasPrefix("jetty/") {hint=s.aboard ? "BERTH    /    ALONGSIDE UNDER 4 KT":"ON FOOT    /    USE SIDE PONTOON"}
            else if s.aboard {hint=m.id==Fairway.archID ? "TIGHT PASSAGE    /    SLOW TO 12 KT":"STOP    /    LISTEN BELOW 2.6 KT"}
            if ui.atlasGroup==4 {
                let need=SurveyLens.unrecorded(j,s.sightings ?? 0)
                let wanted=[need.hind ? "HIND   £110":nil,need.stag ? "STAG   £175":nil].compactMap{$0}
                hint=wanted.isEmpty ? "SURVEY COMPLETE":wanted.joined(separator:"     /     ")
            }
            text(hint,1135,y+28,10,grayText,.bold,.left,1,1.1)
            text(metric(distance(m.p,s.pos)),1545,y+13,12,grayText,.mono,.right)
        }
        if s.aboard {
            text("BROKEN LINE    /    CHANNEL",1084,732,13,lemon,.black,.left,1,1.2)
            text("Keep clear of rocks, floats and moored boats.",1084,761,14,grayText,.bold)
        } else if ui.atlasGroup==4 {
            text("FORESTRY SURVEY     \((s.sightings ?? 0).nonzeroBitCount) / \(SurveyLens.opportunities)",1084,738,13,mint,.black,.left,1,1.1)
            text("On the verge, press "+ui.hint("E","A")+" to frame a calm deer.",1084,763,14,parchment,.bold,.left,1,0,0,466)
        } else if selected.type == .postcard {
            panel(1084,729,471,52,7,0x25434b)
            text(ui.hint("O","L3")+"    OPEN POSTCARD ALBUM",1319,747,14,mint,.black,.center,1,0.71)
        } else {text("← →  Group       ↑ ↓  Destination",1084,756,14,grayText,.bold)}
        let active=g.state.job != nil
        let closed=selected.type == .port && w.crossing(selected.id) == nil
        let accept=ui.hint("RETURN","A")
        let collected=selected.type == .postcard && s.collected.contains(selected.id)
        var prompt=s.blackbird?.order != nil && selected.id != g.blackbirdGoal()?.id && !collected ? "ON ORDER   /   CANCEL IN PAUSE":s.aboard ? accept+"    FOLLOW CHANNEL":collected ? accept+"    VIEW POSTCARD":closed ? "FERRY ROUTE CLOSED":(s.job?.goals.contains(selected.id) ?? false) ? accept+"    FOLLOW OBJECTIVE":active ? ui.hint("G","R3")+"   CYCLE JOB ROUTES":accept+(ui.atlasGroup==4 ? "    PIN NEAREST ROAD":"    SET WAYPOINT")
        if s.ride != nil && selected.id != g.liftGoal?.id && !collected {prompt="PASSENGER   /   END LIFT IN PAUSE"}
        panel(1084,803,471,54,7,closed ? grayText:lemon)
        text(prompt,1319,821,16,tar,.black,.center,1,0.45)
    }
}
