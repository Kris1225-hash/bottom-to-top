import Foundation
import simd

enum FittingRack {
    static let x:Float=921,w:Float=618,y:Float=201,h:Float=38
    static func row(_ p:V2)->Int? {
        guard p.x>=x+18 && p.x<=x+w-18 && p.y>=y && p.y<y+10*h else {return nil}
        return Int((p.y-y)/h)
    }
    static func button(_ p:V2)->String? {
        if p.x>=x+18 && p.x<x+w-18 && p.y>723 && p.y<787 {return "return"}
        if p.x>x && p.x<x+w && p.y>=793 && p.y<=853 {
            if p.x<x+149 {return "f"}
            return p.x<x+406 ? "t":"escape"
        }
        return nil
    }
}

extension Canvas {
    func clothesShop(_ g:Game,_ ui:Panels,_ fit:Fitting) {
        let ink=0x19292e,linen=0xfaf2df,thread=0xffb856,dye=0x22423b
        let shop=fit.stall,x=FittingRack.x,w=FittingRack.w
        let l=x+37,r=x+w-37,m=x+w*0.5
        let book=g.state.clothes,cost=fit.fare(g.state)
        let price=cost<=0 ? "Wear":"Buy for £"+String(cost)
        let shy=cost>g.state.cash
        let ask=shy ? "£\(cost-g.state.cash) short":fit.confirmed ? "Confirm    £\(cost)  •  Wear now":price
        fade(0,0,1600,900,0x061517,0,0.15)
        panel(x+7,51,w,806,9,0x051319,0.39)
        panel(x,43,w,806,8,linen)
        panel(x,43,w,135,8,ink)
        box(x,121,w,63,ink)
        // Chain stitch, twin brass eyelets and the stockroom invoice.
        for j in 0...48 {
            let a=x+19+Float(j)*12
            box(a,58,7,1,0x73918c);box(a,168,7,1,0x73918c)
        }
        text("BACK ON THE RAIL",l,78,36,linen,.headline)
        text("£\(g.state.cash)",r,84,25,thread,.mono,.right)
        text(shop.town.uppercased()+"    /    "+shop.work.uppercased(),l,133,15,thread,.bold,.left,1,1.74)
        text("IN STOCK  10",r,134,13,linen,.mono,.right)
        for (i,item) in shop.order.enumerated() {
            let y=FittingRack.y+Float(i)*FittingRack.h,selected=i==fit.index
            let numbers=item.dyes
            let color=selected ? linen:ink
            if selected {panel(l-17,y-2,w-40,38,4,dye)}
            if !selected && i>0 && i-1 != fit.index {box(l,y-2,r-l,1,0xb9b598,0.5)}
            box(l,y+7,22,20,numbers.0)
            box(l+22,y+7,7,20,numbers.1)
            text(item.name,l+44,y+8,17,color,selected ? .black:.bold)
            text(item.cutName,l+232,y+10,14,color,.plain,.left,0.90)
            let owned=book.owns(item)
            let local=i<3
            if local && !owned {text("LOCAL",r-100,y+11,11,selected ? thread:0x983620,.black,.right)}
            let value=item.price-(local ? 25:0)-(g.state.done.isEmpty ? 0:15)
            let label=owned ? item==book.wearing.coat ? "ON":"OWNED":"£\(value)"
            text(label,r,y+10,15,color,.mono,.right)
        }
        box(l,593,w-74,2,ink)
        let tag=fit.messageFor>0 ? fit.feedback:fit.jacket.tag
        let lines=typeset(tag,w-74,16.6,.news)
        for (i,line) in lines.enumerated() {
            text(line,l,609+Float(i)*25,16.6,fit.messageFor>0 ? 0x974420:ink,.news)
        }
        let legs=fit.sample.legs
        box(l,680,20,17,legs.dyes.2)
        text("TROUSERS   /   "+legs.name.uppercased(),l+31,681,13,ink,.bold)
        text(g.state.done.isEmpty ? "£25 OFF LOCAL STOCK":"£15 COURIER RATE APPLIED",r,681,12,dye,.bold,.right)
        let button=shy ? 0x98513a:fit.confirmed ? 0xa73c25:dye
        panel(l-10,722,w-54,61,5,button)
        text((ui.padActive ? ui.padName("A"):"E")+"     "+ask,m,741,21,linen,.black,.center)
        text((ui.padActive ? ui.padName("Y"):"F")+"  Turn",l,804,14,ink,.bold,.left,1,0,0,154)
        text((ui.padActive ? ui.padName("X"):"T")+"  Trousers",m+2,804,14,ink,.bold,.center,1,0,0,181)
        text((ui.padActive ? ui.padName("B"):"ESC")+"  "+(fit.confirmed ? "Cancel":"Leave"),r,804,14,ink,.bold,.right,1,0,0,153)
        // Sewn label at the foot of the try-on. Wet or dark streets keep a
        // contrasting block behind the name and the three fabric colours.
        panel(63,772,361,81,4,ink,0.96)
        let palette=fit.sample.coat.dyes
        box(79,788,42,49,palette.0)
        box(121,788,11,49,palette.1)
        box(132,788,12,49,legs.dyes.2)
        text(fit.jacket.name,162,787,22,linen,.black)
        text(fit.jacket.cutName.uppercased(),162,821,11,thread,.mono,.left,1,1.63)
    }
}
