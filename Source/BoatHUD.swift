import Foundation
import simd

extension Canvas {
    func chartDocks(_ g:Game,_ base:V2,_ scale:Float,_ map:(V2)->V2) {
        let s=g.state
        for pier in g.world.landings where distance_squared(pier.point,s.pos)<sq(122/scale+85) {
            let a=map(pier.point)
            line(a,map(pier.world(-pier.reach)),3.5,parchment)
            line(map(pier.world(0,-6.8)),map(pier.world(0,6.8)),4.36,mint)
            if distance_squared(a,base)>sq(19) {
                disc(a,8.7,tar)
                disc(a,6.9,mint)
                text("P",a.x,a.y-4.22,8.4,tar,.black,.center)
            }
        }
        if !s.aboard {return}
        for link in g.world.linkspans where abs(link.berth.x-s.pos.x)<372 && abs(link.berth.y-s.pos.y)<372 {
            for d in stride(from:Linkspan.toe,to:link.end,by:5) {
                line(map(link.center(d)),map(link.center(min(link.end,d+5))),max(3,scale*8.7),grayText)
            }
            line(map(link.berth+link.bow*14),map(link.berth-link.bow*17),max(5,scale*11.25),parchment)
        }
        for item in SeaMark.fixtures where abs(item.p.x-s.pos.x)<267 && abs(item.p.y-s.pos.y)<267 {
            let p=map(item.p)
            if distance_squared(p,base)<sq(110) {
                disc(p,item.kind == .light ? 5.04:3.04,tar)
                disc(p,item.kind == .light ? 3.81:2.31,item.kind == .coble ? grayText:item.colour==0x148968 ? mint:coral)
            }
        }
        for rock in SeaRock.all where abs(rock.centre.x-s.pos.x)<276 && abs(rock.centre.y-s.pos.y)<276 {
            let p=map(rock.centre)
            if distance_squared(p,base)>sq(120) {continue}
            let x=right(dir(rock.bearing))
            if rock.kind == .seaarch {
                for offset:Float in [-9.5,8.3] {disc(map(rock.centre+x*offset*rock.scale.x),max(2.1,5*scale),0x896e5b)}
            } else {disc(p,max(1.7,rock.span*scale*0.43),0x896e5b)}
        }
    }
    func boatHUD(_ g:Game,_ view:Viewpoint,_ ui:Panels) {
        let s=g.state,zone=SailingGround.zone(s.pos)
        let direction=Int((s.yaw*180/pi+360.5).truncatingRemainder(dividingBy:360))
        mini(g,view)
        panel(1308,35,254,48,8,tar,0.87)
        text(clockString(s.hours),1327,50,15,grayText,.mono)
        box(1407,47,1.3,24,grayText,0.62)
        text(money(s.cash),1542,46,22,mint,.black,.right)
        let ports=g.world.landings.filter{$0.inScilly==s.inSound}.sorted{
            distance_squared($0.point,s.pos)<distance_squared($1.point,s.pos)
        }
        if let r=s.sounds {soundHUD(g,view,ui,r)}
        else if let j=ports.first {
            panel(38,36,331,ports.count==1 ? 93:124,11,tar,0.91)
            box(39,50,5,61,lemon)
            text("PILOT BOAT     /     BERTHS",60,52,12,lemon,.black,.left,1,1.6)
            for (i,port) in ports.enumerated() {
                let delta=port.boat-s.pos
                let y=Float(i)*34+80
                let color=port.port==j.port ? mint:parchment
                text(port.title,60,y,19,color,.bold)
                text(metric(length(delta)),291,y+2,15,color,.mono,.right)
                compass(V2(331,y+11),10.2,angle(yawOf(delta)-s.yaw),color)
            }
        }
        if g.routeEnabled,let goal=g.goal,let end=g.nav.water.last,s.sounds==nil {
            let y:Float=ports.count>1 ? 173:143
            let selected=goal.id==Fairway.archID
            let dive=selected && distance_squared(goal.p,s.pos)<sq(83)
            let arrived=distance_squared(end,s.pos)<sq(14)
            let name=dive ? "Ease off  /  12 kt":arrived ? "On station":g.nav.tip
            panel(38,y,331,65,9,tar,0.90)
            if !arrived {compass(V2(66,y+32),14,g.nav.turn,lemon)}
            else {disc(V2(66,y+32),6.5,mint)}
            text(name,93,y+11,15,lemon,.black)
            text(metric(g.nav.distance),347,y+11,15,parchment,.mono,.right)
            let sub=goal.id==Fairway.archID ? "THE LIZARD ARCH":goal.title.uppercased()
            text(sub,93,y+37,11.5,mint,.black,.left,1,1.2,251)
        }
        for j in ports {
            let delta=j.boat-s.pos
            guard length(delta)<436 && length(delta)>11.4,
                  let q=view.project(j.at(0,0,3.72)),abs(q.x)<0.84 && q.y<0.72 && q.y > -0.55 else {continue}
            let a=V2(800+800*q.x,450-450*q.y)
            let label=j.title+"  /  "+metric(length(delta))
            let width=font.width(label,13,.bold)+33
            panel(a.x-width/2,a.y-18,width,32,6,tar,0.85)
            text(label,a.x,a.y-10,13,mint,.bold,.center)
            tri(a+V2(-7,14),a+V2(7,14),a+V2(0,22),mint)
        }
        text(zone,297,803,23,parchment,.black,.left,1,0,0.08)
        text(String(format:"HDG %03d°    /    %.2f NM",direction,s.seaMiles ?? 0),298,839,13,mint,.mono)
        let dial=V2(1443,763)
        disc(dial,106,tar,0.88,88)
        arc(dial,100,6,0.81*pi,2.19*pi,0x44565e)
        arc(dial,100,6,0.81*pi,(0.81+1.38*sat(s.knots/43))*pi,mint)
        for n in 0...22 {
            let a=(0.81+Float(n)*1.38/22)*pi,u=V2(cos(a),sin(a))
            line(dial+u*86,dial+u*94,n%5==0 ? 2.6:1.1,n>19 ? orange:parchment,0.79)
        }
        text(String(format:"%.1f",s.knots),1443,722,51,parchment,.black,.center,1,-2,0.07,166)
        text("KNOTS",1443,784,12,mint,.black,.center,1,2)
        text("HULL   \(Int(s.integrity))%",1443,816,12,s.integrity<40 ? coral:parchment,.mono,.center)
        if s.speed < -0.11 {text("ASTERN",1443,696,11,orange,.black,.center)}
        let steer=ui.padActive ? ui.padName("RT")+"  /  "+ui.padName("LT"):"W / S"
        var guide=steer+"   Throttle     "+ui.hint("SPACE","X")+"   Stop     "+ui.hint("C","↓")+"   View"
        if let r=s.sounds,r.reading {
            guide=ui.hint("E","A")+"   Take reading on the high note"
        } else if let r=s.sounds,!r.recovered && r.clear(s) {
            guide=ui.hint("E","A")+"   Listen to recorder"
        } else if let j=g.mooring {
            let turn=abs(dot(s.direction,j.axis))
            if s.knots>4.1 {guide="Slow to 4 knots to moor"}
            else if turn<0.79 {guide="Turn alongside the pontoon"}
            else {guide=ui.hint("F","Y")+"   Moor  /  "+j.title}
        }
        if s.sounds==nil && g.mooring==nil {guide+="     "+ui.hint("M","↑")+"   Pilot chart"}
        let width=font.width(guide,15,.bold)+46
        panel(800-width/2,811,width,44,8,tar,0.91)
        text(guide,800,825,15,parchment,.bold,.center)
        if g.noticeClock>0 && s.sounds?.reading != true {
            let width=min(639,font.width(g.notice,16,.bold)+50)
            panel(800-width/2,738,width,43,7,tar,0.88)
            text(g.notice,800,751,16,mint,.bold,.center,1,0,0,612)
        }
    }
}

extension Canvas {
    func chartLine(_ points:[V2],_ map:(V2)->V2,_ center:V2,_ scale:Float,atlas:Bool=false) {
        guard points.count>1 else {return}
        let width:Float=atlas ? 3.46:3.25
        for i in 1..<points.count {
            let a=map(points[i-1]),b=map(points[i])
            let delta=b-a
            let length=simd_length(delta)
            if length<0.5 {continue}
            let unit=delta/length
            let extent:Float=atlas ? 817:128
            let t=clamp(dot(center-a,unit),0,length)
            if distance_squared(center,a+unit*t)>sq(extent) {continue}
            let start=max(0,t-extent),end=min(t+extent,length)
            line(a+unit*start,a+unit*end,width+3,tar,0.62)
            var k=floor(start/14)*14
            while k<end {
                line(a+unit*k,a+unit*min(k+9.8,length),width,lemon,0.992)
                k+=14
            }
            if distance_squared(b,center)<sq(extent) {
                disc(b,width+2,tar);disc(b,width,lemon)
            }
        }
    }
    func pilotChart(_ g:Game,_ ui:Panels,_ items:[Site],_ origin:V2,_ scale:Float,_ map:(V2)->V2) {
        let s=g.state
        let row=clamp(ui.atlasRow,0,items.count-1)
        let target=items[row]
        var preview=NavPath()
        preview.sail(g.world,s,target)
        let points=preview.points
        func inFrame(_ a:V2)->Bool {a.x > -30 && a.x<1068 && a.y > -30 && a.y<865}
        chartLine(points,map,origin,scale,atlas:true)
        for j in g.world.landings where j.inScilly==s.inSound {
            let p=map(j.point)
            guard inFrame(p) else {continue}
            line(p,map(j.world(-j.reach)),3.9,parchment)
            line(map(j.world(0,-6)),map(j.world(0,6)),6.4,parchment)
            disc(p,11.6,tar);disc(p,8.4,mint)
            text("P",p.x,p.y-5.4,11,tar,.black,.center)
            text(j.title.uppercased(),p.x,p.y+18,12,parchment,.black,.center,1,1)
        }
        for hazard in SeaRock.all {
            let p=map(hazard.centre)
            if inFrame(p) {disc(p,max(2.8,hazard.span*scale*0.3),0xbca57c)}
        }
        for m in SeaMark.fixtures {
            let p=map(m.p)
            if inFrame(p) {disc(p,3.25,m.kind == .coble ? grayText:m.colour==0x148968 ? mint:coral)}
        }
        if s.inSound {
            for (point,name) in [(SoundWatch.east,"INNER"),(SoundWatch.west,"WESTERN")] {
                let p=map(point)
                guard inFrame(p) else {continue}
                disc(p,9,tar);disc(p,6,lemon);disc(p,2,tar)
                text(name,p.x,p.y-31,12,lemon,.black,.center,1,1)
            }
        }
    }
}
