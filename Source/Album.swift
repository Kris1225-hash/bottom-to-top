import Foundation
import simd

extension Canvas {
    // A paper chart fills each empty space. Local survey lines come from
    // the same roads and crossings the player can actually reach.
    func cardMap(_ g:Game,_ site:Site,_ found:Bool=false) {
        let center=V2(570,426),scale:Float=0.998
        let edge=V2(480,270)
        let low=center-edge,high=center+edge
        func point(_ p:V2)->V2 {center+(p-site.p)*V2(scale,-scale)}
        box(low.x,low.y,960,540,0x316261)
        shoreline(center,site.p,V2(1,0),V2(0,1),scale,edge,20,false)
        let w=g.world,at=Tile(site.p)
        for i in -4...4 {
            for j in -3...3 {
                guard let lots=g.catalog.tiles[at.offset(i,j)] else {continue}
                for l in lots where l.size.x>5.5 && ![Feature.tree,.oak,.pine,.rock].contains(l.kind) {
                    let p=point(l.p),f=dir(l.yaw)
                    if (edge-abs(p-center)).min()>length(l.size)*0.5 {
                        let x=right(f)*V2(scale,-scale)*(l.size.x/2)
                        let z=f*V2(scale,-scale)*(l.size.z/2)
                        quad(p-x-z,p+x-z,p+x+z,p-x+z,0x98ceac,0.39)
                    }
                }
            }
        }
        // Clip each road segment before applying the paper border.
        func printRoad(_ a:V2,_ b:V2,_ width:Float,_ tint:Int){
            var lo:Float=0,hi:Float=1
            let d=b-a
            for k in 0..<2 {
                if abs(d[k])<0.0001 {
                    if a[k]<low[k] || a[k]>high[k] {return}
                } else {
                    let u=(low[k]-a[k])/d[k],v=(high[k]-a[k])/d[k]
                    lo=max(lo,min(u,v));hi=min(hi,max(u,v))
                }
            }
            if hi>lo {line(a+d*lo,a+d*hi,width,tint,0.91)}
        }
        for road in w.roads where distance(road.points[0].p,site.p)<566+road.meters {
            var previous=point(road.points[0].p)
            let tint=road.trunk ? 0xf5d282:road.style == .motorway ? 0x83def0:0xa7c8af
            for i in 1..<road.points.count where i%2==0 || i==road.points.count-1 {
                let p=point(road.points[i].p)
                printRoad(previous,p,max(2,road.style.width*0.59),tint)
                previous=p
            }
        }
        for i in 1...15 {box(90+Float(i)*60,156,1,540,0xfcedce,0.12)}
        for j in 1...8 {box(90,156+Float(j)*60,960,1,0xfcedce,0.12)}
        fade(90,156,960,106,tar,0.58,0)
        fade(90,556,960,140,tar,0,0.6)
        box(118,186,184,42,tar,0.93,5)
        text(found ? "LOCATION":"MISSING PRINT",212,199,13,lemon,.black,.center,1,1.2)
        let n=V2(989,233)
        text("N",n.x,n.y-44,14,parchment,.mono,.center)
        tri(n-V2(0,20),n+V2(0,10),n+V2(-12,18),parchment)
        tri(n-V2(0,20),n+V2(0,10),n+V2(12,18),mint)
        ring(center,59,1.25,parchment,0.76)
        ring(center,37,3.6,tar,0.76)
        ring(center,35,2.1,parchment)
        disc(center,24,coral)
        text(found ? "✓":"?",center.x,414,23,tar,.black,.center)
        text(found ? "PRINT UNAVAILABLE     /     PLATE COLLECTED":"FIND THE ENAMEL PLATE ON FOOT",570,630,18,parchment,.black,.center,1,1.25)
        box(942,651,80,3,parchment)
        box(942,645,3,9,parchment);box(1019,645,3,9,parchment)
        text("80 M",982,620,12,parchment,.mono,.center)
    }

    func letter(_ card:CoastCard,_ number:Int) {
        let ink=0x21384b,blue=0x245c66,red=0xd24e36
        for i in 0..<37 {
            box(90+Float(i)*26,155,14,8,i%2==0 ? red:blue,0.87,6)
            box(90+Float(i)*26,749,14,8,i%2==0 ? red:blue,0.87,6)
        }
        text("POST CARD",570,203,26,ink,.black,.center,1,4.14)
        box(619,266,1.3,426,ink,0.39)
        text("Dear Nel,",130,287,24,blue,.bold,.left,1,0,0.16)
        _=paragraph(card.note,130,356,20,444,ink,.plain)
        text("Your courier",130,646,21,blue,.bold,.left,1,0,0.15)
        // A perforated two-colour lighthouse stamp and the local cancellation.
        let edge:Float=910
        let tone=card.part==0 ? red:card.part==1 ? blue:0x82475e
        box(edge,206,108,131,tone)
        for i in 0...9 {for y:Float in [206,337] {disc(V2(edge+Float(i)*12,y),3,parchment,1,10)}}
        for j in 0...11 {for x in [edge,edge+108] {disc(V2(x,206+Float(j)*11.88),3,parchment,1,10)}}
        disc(V2(960,249),25,lemon)
        tri(V2(960,238),V2(1005,227),V2(1005,251),parchment,0.66)
        quad(V2(951,247),V2(966,247),V2(975,304),V2(943,304),parchment)
        box(945,246,27,4,ink);box(950,235,17,11,ink)
        tri(V2(944,235),V2(958,227),V2(972,235),ink);box(954,237,9,6,lemon)
        box(949,268,20,10,tone);box(935,301,47,4,ink)
        text("95.7",964,311,12,parchment,.black,.center,1,1.14)
        for i in 0...2 {
            for j in 0..<16 {
                let a=Float(j),y:Float=278+Float(i)*11
                line(V2(779+a*9,y+sin(a*0.68)*3),V2(788+a*9,y+sin((a+1)*0.68)*3),1.8,blue,0.64)
            }
        }
        ring(V2(774,287),59,2.3,blue,0.86);ring(V2(774,287),53,1,blue,0.84)
        disc(V2(774,287),49,parchment)
        text("B T T",774,254,12,blue,.black,.center)
        text(String(format:"Nº %02d",number),774,277,18,blue,.mono,.center)
        text("UK",774,307,11,blue,.black,.center,1,1.44)
        for (i,line) in ["Nel   /   Night desk","Tide FM","Kynance","Cornwall"].enumerated() {
            let y=422+Float(i)*61
            box(657,y+31,332,1,ink,0.35)
            text(line,668,y,19,ink,.bold,.left,1,0,0.12)
        }
    }
}

extension Canvas {
    func postcards(_ g:Game,_ ui:Panels) {
        let state=ui.album,card=state.card
        guard let siteIndex=g.catalog.lookup[card.id] else {return}
        let site=g.catalog.markers[siteIndex]
        let known=g.state.collected.contains(card.id)
        let count=CoastCard.book.count,n=state.index+1
        let have=CoastCard.book.filter{g.state.collected.contains($0.id)}.count
        let section=["MAINLAND","ANTRIM","ORKNEY"][card.part]
        let accent=[mint,lemon,0xf3a896][card.part]
        let ink=0x172f3d
        box(0,0,1600,900,0x0c1d27,0.969)
        fade(0,0,1600,900,0x305851,0.4,0,false)
        box(70,58,51,38,lemon)
        box(74,62,43,30,ink)
        tri(V2(74,92),V2(86,73),V2(104,92),lemon)
        tri(V2(93,92),V2(106,79),V2(117,92),lemon)
        disc(V2(105,71),4,lemon)
        text("POSTCARDS",146,53,42,parchment,.black,.left,1,-1.07,0.11)
        text(have==count ? "COMPLETE SET":"COLLECTED",1338,71,13,accent,.black,.right,1,2.1)
        text(String(format:"%02d / %02d",have,count),1525,58,30,parchment,.mono,.right)
        let flip=state.turning ? clamp(ui.modalTime/0.21,0,1):1
        let angle=flip*pi
        let back=known && ((flip>=0.5) == state.back)
        let start=v.count
        panel(73,148,1000,642,7,0x020e16,0.52)
        panel(70,136,1000,642,6,parchment)
        if back {letter(card,n)}
        else {
            if known && !unavailable.contains(card.photo) {photo(card.photo,90,156,960,540)}
            else {
                cardMap(g,site,known)
                box(70,145,20,562,parchment);box(1050,145,20,562,parchment)
                box(78,136,980,20,parchment);box(78,696,980,21,parchment)
            }
            text(card.place.uppercased(),104,722,24,ink,.black,.left,1,0.15,0.13,543)
            text(card.road,1034,727,14,0x3b5a61,.bold,.right,1,1.8,0,343)
        }
        if flip<1 {
            let scale=max(0.004,abs(cos(angle)))
            for i in start..<v.count {
                let dx=v[i].pos.x-570
                v[i].pos.x=570+dx*scale
                v[i].pos.y+=(v[i].pos.y-457)*sin(angle)*(0.05+dx*0.00006)
                v[i].color.x*=0.68+0.32*scale
                v[i].color.y*=0.68+0.32*scale
                v[i].color.z*=0.68+0.32*scale
            }
        }

        box(1139,140,5,18,accent)
        text(String(format:"%02d",n)+"   /   "+section,1160,141,14,accent,.black,.left,1,1.61)
        text(site.title,1137,191,36,parchment,.black,.left,1,-0.7,0.08,389)
        box(1139,260,385,1,grayText,0.46)
        if known {
            text(back ? "POSTMARKED":"IN YOUR ALBUM",1140,291,13,accent,.black,.left,1,1.41)
            let detail=back ? "To Nel at Tide FM, from the road.":"Flip the print to read the note on the back."
            _=paragraph(detail,1140,330,17,382,parchment,.plain)
        } else {
            _=paragraph(card.clue,1140,291,17,383,parchment,.plain)
        }
        text("YOUR COLLECTION",1140,408,13,grayText,.black,.left,1,1.34)
        for (i,c) in CoastCard.book.enumerated() {
            let found=g.state.collected.contains(c.id)
            let selected=state.index==i
            let paper=[mint,lemon,0xf3a896][c.part]
            let x:Float=1139+Float(i%7)*55,y:Float=444+Float(i/7)*54
            if selected {panel(x-3,y-3,52,49,6,parchment)}
            let dark=0x213641
            panel(x,y,46,43,4,found ? paper:dark)
            if !found {box(x+13,y+34,20,1,0x5f767d)}
            text(String(format:"%02d",i+1),x+23,y+14,14,found ? tar:parchment,.mono,.center)
        }
        let dest=card.destination(g),boat=dest?.type == .port
        let active=g.state.job != nil && !known
        let reason=known ? "Saved in your road book":active ? "Finish your current job first":boat ? "Via "+(dest?.title ?? "car ferry"):"On foot     /     £150"
        text(reason,1140,633,15,grayText,.bold,.left,1,0,0,383)
        let button=known ? (state.back ? "VIEW FRONT":"READ NOTE"):(boat ? "ROUTE TO FERRY":"SET WAYPOINT")
        panel(1139,680,380,69,8,active ? grayText:lemon)
        text(ui.hint("RETURN","A")+"    "+button,1329,705,16,tar,.black,.center,1,0.64,0,353)
        box(70,814,1455,1,0x5b757e,0.66)
        text(ui.hint("ESC","B")+"   Back",77,844,15,parchment,.bold)
        text(ui.padActive ? ui.legend("LB / RB")+"    Browse":"←  →    Browse",443,844,15,parchment,.bold,.center)
        if have<count {text(ui.hint("J","X")+"   Next missing",871,844,15,parchment,.bold,.center)}
        text(ui.hint("M",ui.sony ? "TOUCHPAD":"VIEW")+"   Show on atlas",1519,844,15,parchment,.bold,.right)
    }
}
