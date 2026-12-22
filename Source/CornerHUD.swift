import simd

extension Canvas {
    func cornerCaption(_ g:Game,_ view:Viewpoint) {
        guard let line=g.corners.speech,g.cornerContext,let speaker=g.cornerPose(line.speaker) else {return}
        let opacity=line.fade(g.state.clock)
        guard opacity>0.01 else {return}
        let head=v3(speaker.p,g.catalog.contactY(speaker.p)+speaker.height*1.72)
        guard let projected=view.project(head),abs(projected.x)<0.99,projected.z<24,
              g.catalog.clearSight(xz(view.eye),speaker.p,view.eye.y,head.y) else {return}
        let anchor=V2(800+projected.x*800,450-projected.y*450)
        guard anchor.y>=154,anchor.y<=676 else {return}
        let size:Float=17
        let padding:Float=13
        let maxText:Float=418
        var lines=[String]()
        var words=""
        for word in line.text.split(separator:" ") {
            let candidate=words.isEmpty ? String(word):words+" "+word
            if font.width(candidate,size,.bold)>maxText && !words.isEmpty {
                lines.append(words);words=String(word)
            } else {words=candidate}
        }
        if !words.isEmpty {lines.append(words)}
        let width=min(maxText,lines.map{font.width($0,size,.bold)}.max() ?? 0)+padding*2
        let height=Float(lines.count)*24+13
        let x=clamp(anchor.x-width*0.5,24,1576-width)
        let above=anchor.y-height-15>=168
        let y=above ? anchor.y-height-15:anchor.y+15
        guard y>=160,y+height<=680 else {return}
        let edge=above ? y+height:y
        let tail=clamp(anchor.x,x+9,x+width-9)
        let pointerX=clamp(anchor.x,24,1576)
        let pointerY=edge+(above ? 8:-8)
        tri(V2(tail-4,edge),V2(tail+4,edge),V2(pointerX,pointerY),tar,0.92*opacity)
        panel(x,y,width,height,5,tar,0.92*opacity)
        for (i,textLine) in lines.enumerated() {
            text(textLine,x+padding,y+7+Float(i)*24,size,parchment,.bold,.left,opacity,0,0,maxText)
        }
    }
}
