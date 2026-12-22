import Foundation
import simd

enum TinMenu {
    static let x:Float=932,width:Float=601
    static let first:Float=427,step:Float=60
    static func hit(_ p:V2,_ page:BiscuitDisplay)->Int? {
        guard p.x>x+16,p.x<x+width-16,p.y>=first,p.y<first+Float(page.options.count)*step else {return nil}
        return Int((p.y-first)/step)
    }
}

extension Canvas {
    /// A paper label in a scalloped tin, ruled in the local biscuit colours.
    func tinMenu(_ game:Game,_ ui:Panels,_ page:BiscuitDisplay,_ visit:BiscuitVisit) {
        let inland=visit.location == .plain
        let ink=inland ? 0x7d271e:0x1d4057,cream=0xf6e9c8,paint=0x292827,gold=0xdfb364
        let x=TinMenu.x,w=TinMenu.width,l=x+36,r=x+w-36,m=x+w*0.5
        let n=page.options.count,foot=TinMenu.first+Float(n)*TinMenu.step+13
        let y:Float=70,h=foot-y+89
        panel(x+8,y+10,w,h,21,0x080e14,0.38)
        panel(x-2,y-2,w+4,h+4,24,0x382b20)
        panel(x,y,w,h,22,gold)
        panel(x+3,y+3,w-6,h-6,20,ink)
        panel(x+13,y+13,w-26,h-26,14,gold)
        panel(x+15,y+15,w-30,h-30,12,ink)
        // Rosette, a little embossed wheat crown and a straight gilt rule.
        line(V2(l,124),V2(m-51,124),2,gold)
        line(V2(m+51,124),V2(r,124),2,gold)
        for i in 0..<18 {
            let a=Float(i)*tau/18
            disc(V2(m,124)+V2(cos(a),sin(a))*28,5.9,gold,1,12)
        }
        disc(V2(m,124),29,gold)
        disc(V2(m,124),27,ink)
        for k:Float in [-1,0,1] {
            let base=V2(m+5*k,140),stem=V2(10*k,-27+abs(k)*4)
            line(base,base+stem,1.55,gold)
            for i:Float in [0.27,0.54,0.81] {
                for side:Float in [-1,1] {
                    let b=base+i*stem
                    line(b,b+V2(4*side+1.8*k,-5),2.7,cream)
                }
            }
        }
        text(inland ? "THE PLAIN    •    BETWEEN THE STONES":"CARRICKFERGUS    •    WEST WALL",
             m,175,15,cream,.bold,.center,1,1.9)
        let stock=0xf6eacb
        panel(x+21,214,w-42,foot-214,6,stock)
        box(x+25,218,w-50,1,0xaf9676)
        text(page.head,l+10,241,32,ink,.headline,.left,1,0,0,w-92)
        let caption=typeset(page.note,w-92,20,.news)
        let smaller=caption.count>3
        let rows=smaller ? typeset(page.note,w-92,17.7,.news):caption
        for (i,row) in rows.enumerated() {
            text(row,l+10,293+Float(i)*(smaller ? 26:32.5),smaller ? 17.7:20,paint,.news)
        }
        line(V2(l+9,401),V2(r-9,401),1,ink,0.38)
        for (i,row) in page.options.enumerated() {
            let here=visit.cursor==i,y=TinMenu.first+Float(i)*TinMenu.step
            let c=here ? cream:ink
            if here {panel(l-2,y,w-68,52,4,ink)}
            disc(V2(l+20,y+26),7,c)
            disc(V2(l+20,y+26),5,here ? ink:cream)
            if here {disc(V2(l+20,y+26),3,c)}
            text(row.title,l+41,y+16,19,c,.bold,.left,row.enabled ? 1:0.62,0,0,w-139)
            if !row.enabled {text("SHORT",r-10,y+20,11,c,.black,.right)}
        }
        let confirm=ui.padActive ? ui.padName("A"):"E"
        let close=ui.padActive ? ui.padName("B"):"ESC"
        text(confirm+"   Choose       "+close+"   Shut",l,foot+31,15,cream,.bold)
        text("£"+String(game.state.cash),r,foot+29,18,gold,.mono,.right)
        if !page.gifts.isEmpty || page.sterling>0 {
            let what=page.sterling>0 ? "£"+String(page.sterling):page.gifts[0].title
            let width=font.width(what,18,.bold)+72
            panel(69,801,width,50,6,0x10191f,0.85)
            disc(V2(95,826),6,gold)
            text(what,116,817,18,cream,.bold)
        }
    }
}
