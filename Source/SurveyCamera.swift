import Foundation
import Metal
import simd

// Count only surviving primary fragments on an explicit shutter press.
// The four IDs per subject prevent a head in one corner and somebody
// else's torso in the other from being scored as a complete sighting.
struct FieldExposure {
    struct Subject {
        var low=SIMD2<Int>(repeating:.max),high=SIMD2<Int>(repeating:0)
        var head=0,body=0,legs=0,hooves=0
        var count:Int {head+body+legs+hooves}
        mutating func record(_ x:Int,_ y:Int,_ part:Int) {
            low.x=min(low.x,x);low.y=min(low.y,y)
            high.x=max(high.x,x);high.y=max(high.y,y)
            if part==0 {body+=1} else if part==1 {head+=1} else if part==2 {legs+=1} else {hooves+=1}
        }
        func evaluate(_ w:Int,_ h:Int)->(score:Float,tip:String) {
            if count==0 {return (-8,"Aim at a deer")}
            let left=Float(low.x)/Float(w),top=Float(low.y)/Float(h)
            let right=Float(high.x)/Float(w),bottom=Float(high.y)/Float(h)
            let dx=abs((left+right)*0.5-0.5),dy=abs((top+bottom)*0.5-0.5)
            if min(left,top,1-right,1-bottom)<0.023 {return (-5,"Leave space around the whole animal")}
            if bottom-top<0.238 {return (-3,"Zoom in a little")}
            if dx>0.275 || dy>0.247 {return (-2,"Keep the deer near the centre")}
            let area=Float(w*h)
            if Float(hooves)<area*0.000042 || Float(body)<area*0.0024 || Float(legs)<area*0.00049 || Float(head)<area*0.00025 ||
                Float(count)<area*0.0054 {
                return (-1,"Find a clear view of head, body and feet")
            }
            return (1-abs(bottom-top-0.555)-dx-dy,"")
        }
    }
    let subjects:[Subject]
    let selected:Int?
    let why:String
    init(_ bytes:Data,_ width:Int,_ height:Int,_ count:Int) {
        var list=[Subject](repeating:Subject(),count:count)
        bytes.withUnsafeBytes { raw in
            let a=raw.bindMemory(to:UInt8.self)
            guard a.count==width*height*4 else {return}
            for y in 0..<height {
                let row=y*width*4
                for x in 0..<width {
                    let tag=Int(a[row+x*4+3])
                    if tag==255 || tag<8 || tag>count*32 || tag&7 != 0 {continue}
                    let id=(tag>>3)-1
                    list[id/4].record(x,y,id%4)
                }
            }
        }
        subjects=list
        var best:Float = -100,slot:Int?
        var reason="No animal in view"
        for i in list.indices {
            let reading=list[i].evaluate(width,height)
            if reading.score>best {best=reading.score;slot=i;reason=reading.tip}
        }
        selected=best>0 ? slot:nil
        why=reason
    }
}
extension Session {
    var takingSurvey:Bool {game.lens?.shutter==true && ui.page == .play && !padPanel.visible}
    var exposing:Bool {photoRequested || takingSurvey}
    func closeLens() {
        game.lens=nil;time=0;lastPose=nil;held.removeAll();jump=false;pad=PadInput()
        camera.recenter(game);view=camera.update(game,1/60)
    }
    func photographer(_ key:String) {
        guard var lens=game.lens else {return}
        switch key {
        case "escape","f":closeLens();return
        case "0":lens=SurveyLens(game,lens.ground)
        case "e","p","space","return":
            if lens.cooldown<=0 {lens.shutter=true}
        default:break
        }
        game.lens=lens
    }
    func liveLens(_ dt:Float,_ pan:V2,_ zoom:Float) {
        guard var lens=game.lens else {return}
        lens.tick(dt)
        if !lens.shutter {
            lens.aim(pan*dt*1.78)
            lens.zoom(zoom*dt*1.57)
        }
        game.lens=lens
        time+=Double(dt)
        while time>=1.0/60 {
            game.step(1/60,Control())
            time-=1.0/60
        }
        if game.mode != .street || game.state.law.level>0 || game.nearbyHerd != lens.ground {
            closeLens()
            return
        }
        let eye=SurveyLens.eye(game)
        let ray=v3(dir(lens.yaw)*cos(lens.pitch),sin(lens.pitch))
        view=Viewpoint(eye:eye,target:eye+ray*42,fov:lens.fov)
        lastPose=nil
    }
    // Called with a completed frame, so the crop and the saved print are
    // from the same instant. A failed write must not award any payment.
    @discardableResult func developSurvey()->FieldExposure? {
        guard takingSurvey,var lens=game.lens else {return nil}
        let group=game.herds[lens.ground]
        let plate=composer.color
        let shot=FieldExposure(pixels(plate),plate.width,plate.height,group.animals.count)
        if group.alarm>0 || group.animals.contains(where:{$0.speed>0.15}) {
            lens.result("Herd moving   /   Step back and give them space")
        } else if let index=shot.selected {
            let stag=group.animals[index].track.stag
            let directory=game.saves.dir.appendingPathComponent("Photos",isDirectory:true)
            let stamp=Int(Date().timeIntervalSince1970*1000)
            let file=directory.appendingPathComponent("Highlands-\(lens.ground+1)-\(stag ? "stag":"hind")-\(stamp).png")
            do {
                try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
                let out=composer.frame
                try writePNG(pixels(out),out.width,out.height,file)
                screenshotSave=file
                lens.result(game.fileRecord(lens.ground,stag),true)
            } catch {
                lens.result("Couldn’t save to the road book")
                game.emit("Wildlife PNG • "+error.localizedDescription)
            }
        } else {lens.result(shot.why)}
        if !lens.success {game.sound?(.wrong)}
        game.lens=lens
        return shot
    }
}
