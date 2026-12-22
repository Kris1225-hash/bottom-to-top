import Foundation
import Metal
import simd

/// A fresh pair can be made from the two small pose records, even if a
/// player has gone north in a different vehicle, changed clothes, slept,
/// or moved their save. The travel album doesn't read the screen or disk.
final class FebruaryLab {
    static let name="wick-in-february"
    static let width=1024,height=768
    private let queue=DispatchQueue(label:"fm.hardshoulder.pictures",qos:.userInitiated)
    private let lettering=[UploadRing(),UploadRing()]
    private var request:Request?
    private(set) var image:MTLTexture?
    var active:Bool {request != nil}

    private struct Plate {
        var frame:FrameUniforms
        let cam:Viewpoint
        let body:Batch
        let glass:Batch?
    }

    /// Each request owns its result. A second new game cannot receive the
    /// old game's exposure, even when the two tasks finish out of order.
    private final class Request {
        let record:[February.Exposure]
        let done=DispatchGroup()
        var result:Result<([Batch],[Plate]),Error>?
        init(_ shots:[February.Exposure]) {record=shots}

        func prepare(_ c:Catalog,_ saves:SaveBank,_ d:MTLDevice) {
            result=Result {
                // Four terrain cells frame the end of the peninsula. Build
                // them independently of the player's streaming radius.
                let cells=[Tile(-1,0),Tile(0,0),Tile(-1,-1),Tile(0,-1)]
                let street=try cells.map { tile -> Batch in
                    try require(Batch(d,TileBuilder(c,tile,0).build()),"February headland")
                }
                let g=Game(c,saves)
                let water=PipWater()
                g.automatic=false
                g.beginMorning()
                let ready=g.state
                let start=try require(ready.morning,"No parked Midge on the headland")
                let plates=try record.enumerated().map { index,e -> Plate in
                    var m=start,r=ready
                    m.clock=e.seconds;m.blink=record[0].seconds;m.firstFlash=true
                    m.slid=e.slide ?? false;m.woke=e.woke
                    m.left=e.left;m.doorClosed=e.closed
                    m.handedOver = !e.asleep && m.elapsed >= (m.slid ? PipCar.slideHandoff:PipCar.joHandoff)
                    m.holding=e.holding;m.support=e.holding ? 1:0
                    if !e.car {
                        r.parked.removeAll{$0.id==m.midge}
                        m.taken = !m.slid
                    } else if e.seated,let i=r.parked.firstIndex(where:{$0.id==m.midge}) {
                        r.car=r.parked.remove(at:i)
                    }
                    r.morning=m;r.hours=e.lightHour ?? 5.9;r.clock=e.time ?? e.seconds
                    r.lift=e.distanceUp ?? 0;r.pos=e.pos;r.yaw=e.yaw;r.velocity=dir(e.yaw)*e.speed
                    r.stepPhase=e.step
                    if let clothes=e.wear {r.wardrobe=Wardrobe(wearing:clothes)}
                    g.state=r
                    let camera=PipStage.exposure(c,second:index>0 || !e.car)
                    let body=Mesh(65000),glass=Mesh(7000)
                    var frame=FrameUniforms(g,camera,Quality.all[1],4.0/3.0)
                    body.animated(g,camera,&frame,glass,nil,water)
                    return Plate(frame:frame,cam:camera,body:try require(Batch(d,body),"No scene in February"),glass:Batch(d,glass))
                }
                return (street,plates)
            }
        }
    }

    func expose(_ game:Game,_ composer:Composer,_ cb:MTLCommandBuffer,_ slot:Int,_ sync:Bool)throws {
        guard let roll=game.state.february,let second=roll.second else {
            image=nil;request=nil;return
        }
        let d=composer.d
        if request?.record[0] != roll.first || request?.record[1] != second {
            let next=Request([roll.first,second]),c=game.catalog,saves=game.saves
            image=nil;request=next
            queue.async(group:next.done) {autoreleasepool {next.prepare(c,saves,d)}}
        }
        guard image==nil,let task=request else {return}
        // Tests which jump straight to an insert need its plate on that
        // frame. Ordinary driving never blocks on this background work.
        if sync {task.done.wait()}
        else if task.done.wait(timeout:.now()) != .success {return}
        guard let result=task.result else {return}
        let (street,shots)=try result.get()
        let w=Self.width,h=Self.height
        let sheet=try bgraTexture(d,w*2,h)
        sheet.label="Two exposures • Wick"
        let surface=try bgraTexture(d,w,h)
        let depth=try depthTexture(d,w,h)
        for (i,plate) in shots.enumerated() {
            var frame=plate.frame
            let geometry=street+[plate.body]
            try composer.renderer.mirrorPass(surface,depth,&frame,geometry,plate.glass?.buffer,cb,
                                              exposureGlass:plate.glass?.count ?? 0)
            try composer.lettering(geometry.flatMap{$0.labels},plate.cam,lettering[i],slot,cb,
                                   "Lettering in the instant print",into:surface,against:depth)
            let transfer=try require(cb.makeBlitCommandEncoder(),"No photo transfer")
            transfer.copy(from:surface,sourceSlice:0,sourceLevel:0,sourceOrigin:MTLOrigin(),
                          sourceSize:MTLSize(width:w,height:h,depth:1),to:sheet,destinationSlice:0,
                          destinationLevel:0,destinationOrigin:MTLOrigin(x:i*w,y:0,z:0))
            transfer.endEncoding()
        }
        image=sheet
        task.result=nil
    }
}

extension PipStage {
    /// The slipped head admits more sky on the second print. Keep the join to the paper
    /// margins outside the field of the lens. No HUD or spectator camera.
    static func exposure(_ c:Catalog,second:Bool)->Viewpoint {
        let rig=camera(c)
        let origin=rig.at(V3(0,1.10,0.144))
        let aim=rig.rotate(V3(-0.038,second ? 0.018:-0.143,1))
        return Viewpoint(eye:origin,target:origin+aim,fov:second ? 0.603:0.570)
    }
}

extension Canvas {
    /// In the hand the wide negative has a square crop. In the postcard
    /// album the full width can be seen. In either case it's the same roll.
    func negative(_ face:Basis,_ index:Int,_ amount:Float,_ cam:Viewpoint) {
        let delta=cam.eye-face.p
        guard dot(delta,face.z)>0.006,length_squared(delta)<sq(13) else {return}
        let u=Float(index)*0.5
        func corner(_ x:Float,_ y:Float)->Ink {
            let p=(V2(x,y)-0.5)*V2(0.079,-0.079)
            var ink=Ink(face.at(V3(p.x,p.y,0)),V4(amount,1,1,1),V2(u+0.4375-x*0.375,y))
            ink.st.w=4
            return ink
        }
        let a=corner(0,0),b=corner(1,0),c=corner(1,1),d=corner(0,1)
        v.append(contentsOf:[a,b,c,a,c,d])
    }
}
