import Foundation
import simd

extension Workshop {
    // Collapse the actual L0 surface into a set of small conservative boxes.
    // This preserves roof and bumper shapes without scanning every triangle
    // while the user spins the camera. The boxes are in car space, at rest.
    private static let outline:[[V3]]=Vehicle.allCases.map { model in
        guard let asset=ArtLibrary.shared?[model.asset,0] else {return []}
        var low=[V3](repeating:V3(repeating:Float.infinity),count:60)
        var high=[V3](repeating:V3(repeating:-Float.infinity),count:60)
        for part in asset.parts {
            for batch in part.pieces {
                for face in batch.faces {
                    for p in [face.a,face.b,face.c] {
                        let v=p+part.pivot
                        let i=clamp(Int((v.z/model.length+0.5)*12),0,11)
                        let j=clamp(Int(v.y/model.height*5),0,4)
                        let index=i+j*12
                        low[index]=simd_min(low[index],v)
                        high[index]=simd_max(high[index],v)
                    }
                }
            }
        }
        var hull=[V3]()
        for k in low.indices where low[k].x.isFinite {
            let a=low[k],b=high[k]
            for x in [a.x-0.014,b.x+0.014] {
                for y in [a.y,b.y] {
                    hull.append(V3(x,y,a.z));hull.append(V3(x,y,b.z))
                }
            }
        }
        return hull
    }
    // Shift the image plane instead of skewing the perspective to clear
    // the invoice. Fit the car to the left 67.5% even during a full orbit.
    func viewpoint(_ model:Vehicle)->Viewpoint {
        let close=camera==1
        let bearing:Float=[0.995,1.274,2.342,-1.57][camera]+(close ? clamp(orbit,-0.85,1.09):orbit)
        var centre=V3(0,max(0.69,model.height*0.456),0)
        var radius=min(7.8,model.length*1.45)
        var height=clamp(model.height*0.76+0.34+pitch,0.49,4.83)
        if close {
            let pivot=ArtLibrary.shared?[model.asset,0]?.parts.first{$0.name=="frontR"}?.pivot
            centre=pivot ?? V3(model.width*0.435,0.325,model.length*0.31)
            centre.x=abs(centre.x)
            radius=max(1.09,centre.y*4.4)
            height=clamp(centre.y+0.26+pitch*0.44,0.16,1.68)
        }
        let eye=V3(centre.x+sin(bearing)*radius,height,centre.z+cos(bearing)*radius)
        var view=Viewpoint(eye:eye,target:centre,fov:0.837*zoom)
        view.filmShift=V2(-0.35,0)
        let bounds=Self.outline[model.rawValue]
        if close || bounds.isEmpty {return view}
        let ahead=view.forward,right=view.horizontal,top=view.vertical
        var lo=V2(repeating:Float.infinity),hi = -lo
        for p in bounds {
            let q=p-eye
            let screen=V2(dot(q,right)*(9/16),dot(q,top))/max(0.15,dot(q,ahead))
            lo=simd_min(lo,screen);hi=simd_max(hi,screen)
        }
        let span=hi-lo
        let lens=max(0.295,span.x/1.132,span.y/1.14)*zoom
        view.fov=2*atan(lens)
        view.filmShift=V2(-0.355,-0.043)-(hi+lo)*(0.5/lens)
        return view
    }
    var viewName:String {["FRONT","WHEEL","REAR","PROFILE"][camera]}
}
extension Canvas {
    func workOrder(_ g:Game,_ ui:Panels) {
        guard let car=g.state.car else {return}
        let w=g.workshop,s=g.state
        let black=0x081819,paper=0xffefce,grey=0xb4c9bd,orange=0xffb340,teal=0x87dcd1
        let q=w.price(w.row,s)
        let installed=(w.row == .paint && car.color==w.paint) || (w.row == .wheels && car.rimID==w.wheel) ||
            (w.row == .tune && s.tuning>0)
        let unavailable=installed || s.cash<q
        // The vehicle and the actual bay stay in the open part of the frame.
        fade(0,0,1600,173,black,0.62,0)
        fade(0,665,1600,235,black,0,0.91)
        fade(885,0,201,900,black,0,0.89,false)
        box(1086,0,514,900,black,0.96)
        box(1080,0,6,900,0x4e7571,0.6)
        let plate=car.model.plate(car.id)
        box(52,48,165,38,0xffce4c,1,5)
        text(plate,134,57,18,0x172027,.black,.center,1,0.62,0,148)
        text(car.model.detail,240,60,14,paper,.black,.left,1,1.7,0,654)
        text(car.model.name.uppercased(),49,754,55,paper,.black,.left,1,-1.58,0.112,880)
        let look=ui.padActive ? ui.legend("LB / RB")+"  View       RIGHT STICK  Orbit":"C  View       Q / R  or  DRAG  Orbit       SCROLL  Zoom"
        text(look,53,844,14,grey,.bold)
        text(w.viewName+"   /   0"+String(w.camera+1),978,843,15,paper,.mono,.right)
        let left:Float=1124,right:Float=1557
        text("WORKSHOP   /   "+w.title.uppercased(),left,51,14,orange,.black,.left,1,1.27,0,429)
        text("Parts & labour",left-1,94,35,paper,.black,.left,1,-0.9,0.07,316)
        text(money(s.cash),right,106,23,teal,.mono,.right,1,0,0,122)
        box(left,158,433,2,0x38504d)
        for row in Workshop.Row.allCases {
            let active=row==w.row,colour=active ? black:paper
            let top=183+Float(row.rawValue)*66
            if active {
                box(left-8,top,446,56,orange,1,6)
                for i in 0..<3 {box(left-7+Float(i)*7,top,4,56,black,0.15,6)}
            }
            text(row.heading,left+23,top+17,20,colour,active ? .black:.bold)
            let amount:String
            switch row {
            case .service:amount=s.integrity>=99.99 ? "SOUND":s.repairTag
            case .tune:amount=s.tuning>0 ? "FITTED":money(Workshop.tunePrice)
            case .paint:amount=money(Workshop.paintPrice)
            case .wheels:amount=(active && w.wheel==0 && car.rimID>0) ? "FREE":money(Workshop.wheelPrice)
            }
            text(amount,right-15,top+19,16,active ? black:grey,.mono,.right)
        }
        box(left,465,433,1,0x38504d)
        let title:String,explain:String
        switch w.row {
        case .service:
            title="Condition  "+String(Int(s.integrity.rounded()))+"%"
            explain=s.freeService ? "A clean lift earned this repair. We’ll take a voucher.":
                s.integrity>=99.99 ? "All in one piece. Try a different colour or take it back out.":
                (car.wear.map{$0.note+" took the worst of it. Includes panel work and paint."} ?? "Straighten the panels, fix the engine and head back out.")
        case .paint:
            title=w.chipName
            explain="The green line marks the colour you own."
        case .wheels:
            title=w.wheelName
            explain=w.wheel==0 ? "Original set. Refitting it is free.":"Four wheels, fitted and balanced. The tyres keep their grip."
        case .tune:
            title=s.tuning>0 ? "Sport intake fitted":"Sport intake"
            explain="Gain 14% more power and top speed. Same brakes. Plan accordingly."
        }
        let browse=w.row == .paint || w.row == .wheels
        text(title,left,499,26,paper,.black,.left,1,-0.4,0.02,browse ? 325:427)
        if browse {text("←   →",right,499,23,teal,.bold,.right)}
        if w.row == .paint {
            let chips=w.chips
            let stride:Float=430/Float(chips.count)
            for (i,c) in chips.enumerated() {
                let x=left+Float(i)*stride
                let selected=i==w.colour
                if selected {box(x-2,551,stride,42,paper)}
                box(x+1,554,stride-6,36,c)
                if c==car.color {box(x+5,600,stride-14,3,teal)}
            }
        } else if w.row == .service {
            box(left,558,430,10,0x35524e)
            box(left,558,430*sat(s.integrity/100),10,s.integrity<30 ? coral:teal)
        } else if w.row == .wheels {
            for i in 0..<Workshop.rims.count {
                let x=left+Float(i)*109
                box(x,554,100,24,[0x768a91,0xf1e1b9,0xaf794a,0x536372][i])
                if w.wheel==i {box(x,584,100,4,paper)}
            }
        }
        let y:Float=w.row == .paint ? 622:w.row == .wheels ? 610:w.row == .service ? 594:555
        paragraph(explain,left,y,16,429,grey)
        let action:String
        if installed {action="Already fitted"}
        else if s.cash<q {action="Short by "+money(q-s.cash)}
        else if w.row == .service {action=s.integrity>=99.99 ? "Back to the road":s.freeService ? "Use voucher & leave":"Repair & leave   /   "+money(q)}
        else if q==0 {action="Fit factory wheels"}
        else {action=(w.row == .paint ? "Respray":"Fit now")+"   /   "+money(q)}
        box(left,702,433,56,unavailable ? 0x304643:teal,1,4)
        text(unavailable ? action:ui.hint("E","A")+"     "+action,1340,721,18,unavailable ? grey:black,.black,.center,1,0,0.018,415)
        if w.stamp>0 {box(left,759,433*sat(w.stamp/0.46),3,paper)}
        if g.noticeClock>0 {
            box(53,688,475,42,black,0.92,5)
            text(g.notice,70,701,16,teal,.bold,.left,1,0,0,448)
        }
        text("↑ ↓  Select       ← →  Preview       "+ui.hint("ESC","B")+"  Leave",left,799,15,paper,.bold,.left,1,0,0,434)
        text(ui.hint("Y","Y")+"  Quick paint £40       "+ui.hint("U","X")+"  Intake £350",left,842,14,grey,.bold,.left,1,0,0,428)
    }
}
