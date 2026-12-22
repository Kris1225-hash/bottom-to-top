import Foundation
import simd

extension DoorShape {
    var hip:V3 {
        // Seat the pelvis with the crown clear of the roof. The low
        // Vesper and Kestrel have a more reclined driving position.
        let above:Float=vehicle == .cairn ? 0.678:vehicle == .coupe ? 0.631:vehicle == .classic ? 0.662:0.694
        return V3(vehicle.eye.x,vehicle.eye.y-above,vehicle.eye.z+0.032)
    }
    var trim:String {vehicle == .wren ? "work":String(vehicle.cabin.dropFirst(6))}
    var deck:Float {min(sill+0.024,hip.y-0.194)}
    var kneeRoom:Float {hinge+0.022}
    func pivot(_ side:Float)->V3 {V3((x-0.049)*side,belt,hinge)}
    func leaf(_ root:Basis,_ side:Float,_ open:Float)->Basis {
        let h=pivot(side)
        return root.moved(h,-side*open).moved(-h)
    }
}

// Cut the original artist triangles once at startup. Faces that cross
// a seam are clipped, retaining their flat normal and original palette.
// No whole triangles are assigned by midpoint. A closed door must put
// every edge back on precisely the same body-space boundary.
struct BodySkin {
    let body,glass:ArtPart
    let left,right:ArtPart
    let upperL,upperR:ArtPart
    let shape:DoorShape
    let originalArea,area,cutArea:Float
    let boxRear:BoxSeat.Skin?
    static let fleet:[BodySkin?]=Vehicle.allCases.map {vehicle in
        guard let car=ArtLibrary.shared?[vehicle.asset,0] else {return nil}
        return BodySkin(vehicle,car[joint:"body"])
    }
    static let pennyVan:BodySkin? = ArtLibrary.shared?[Vehicle.van.asset,0].map {
        BodySkin(.van,$0[joint:"body"],pennyLoad:true)
    }
    static func area(_ face:ArtFace)->Float {length(cross(face.b-face.a,face.c-face.a))*0.5}
    // The positive half-space of each plane belongs to the clipped part.
    private static func split(_ points:[V3],_ plane:V4)->([V3],[V3]) {
        var a=[V3](),b=[V3]()
        guard var prev=points.last else {return (a,b)}
        var x=dot(plane,V4(prev,1))
        for p in points {
            let y=dot(plane,V4(p,1))
            if (x<0 && y>0) || (x>0 && y<0) {
                let hit=lerp(prev,p,x/(x-y))
                a.append(hit);b.append(hit)
            }
            if y>=0 {a.append(p)}
            if y<=0 {b.append(p)}
            x=y;prev=p
        }
        if b.count==points.count && points.allSatisfy({dot(plane,V4($0,1))==0}) {b.removeAll()}
        return (a,b)
    }
    static func trim(_ face:ArtFace,_ planes:[V4],_ inside:inout [ArtFace],_ outside:inout [ArtFace]) {
        func fan(_ pts:[V3],_ list:inout [ArtFace]) {
            if pts.count<3 {return}
            for i in 2..<pts.count {
                let added=ArtFace(a:pts[0],b:pts[i-1],c:pts[i],n:face.n)
                if Self.area(added)>0.000000009 {list.append(added)}
            }
        }
        // Fast path for tyres, badges, lamps and other distant surfaces.
        if planes.contains(where:{p in max(dot(p,V4(face.a,1)),dot(p,V4(face.b,1)),dot(p,V4(face.c,1)))<0}) {
            outside.append(face)
            return
        }
        var pts=[face.a,face.b,face.c]
        for plane in planes {
            let (remaining,reject)=split(pts,plane)
            fan(reject,&outside)
            if remaining.count<3 {return}
            pts=remaining
        }
        fan(pts,&inside)
    }
    static func bonnet(_ source:ArtPart,start:Float,height:ClosedRange<Float>)->ArtPart {
        let planes=[V4(0,0,1,-start),V4(0,1,0,-height.lowerBound),V4(0,-1,0,height.upperBound)]
        let panels=source.pieces.compactMap { batch -> ArtBatch? in
            guard batch.material != .window else {return nil}
            var hood=[ArtFace](),discard=[ArtFace]()
            for face in batch.faces {trim(face,planes,&hood,&discard)}
            guard !hood.isEmpty else {return nil}
            return ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:hood)
        }
        return ArtPart(name:"bonnet",pivot:source.pivot,pieces:panels)
    }

    // This second, mission-only partition is cached alongside the ordinary
    // front leaves. BodyRepair constructs the same partition after a dent.
    private static func rearTaxi(_ body:ArtPart,_ glass:ArtPart)->BoxSeat.Skin {
        func cut(_ source:ArtPart,deck:Bool)->(ArtPart,ArtPart) {
            var fixed=[ArtBatch](),moving=[ArtBatch]()
            for batch in source.pieces {
                var panel=[ArtFace](),rest=[ArtFace](),waste=[ArtFace]()
                for face in batch.faces {
                    if deck && abs(face.n.y)>0.76 {
                        var clean=[ArtFace]()
                        trim(face,BoxSeat.falseDeck,&waste,&clean)
                        for clipped in clean {trim(clipped,BoxSeat.aperture,&panel,&rest)}
                    } else {
                        trim(face,BoxSeat.aperture,&panel,&rest)
                    }
                }
                if !rest.isEmpty {
                    fixed.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:rest))
                }
                if !panel.isEmpty {
                    moving.append(ArtBatch(channel:batch.channel,material:batch.material,color:batch.color,faces:panel))
                }
            }
            return (ArtPart(name:source.name,pivot:source.pivot,pieces:fixed),
                    ArtPart(name:deck ? "cabRearL":"cabRearGlassL",pivot:source.pivot,pieces:moving))
        }
        let (shell,door)=cut(body,deck:true)
        let (windows,pane)=cut(glass,deck:false)
        return BoxSeat.Skin(body:shell,glass:windows,door:door,pane:pane)
    }
    init(_ vehicle:Vehicle,_ source:ArtPart,pennyLoad:Bool=false,parcelCab:Bool=false) {
        let d=DoorShape(vehicle)
        shape=d
        var hull=[ArtBatch](),windows=[ArtBatch](),l=[ArtBatch](),r=[ArtBatch](),gl=[ArtBatch](),gr=[ArtBatch]()
        let rake=(d.hinge-d.top)/(d.roof-d.belt)
        func door(_ side:Float)->[V4] {
            [V4(side,0,0,-(d.x-0.372)),V4(0,1,0,-d.sill),V4(0,-1,0,d.roof),
             V4(0,0,1,-d.back),V4(0,0,-1,d.hinge),V4(0,-rake,-1,d.hinge+rake*d.belt)]
        }
        let clipLeft=door(-1),clipRight=door(1)
        let wall=d.x-0.112
        let rearCut=parcelCab ? Skipper.Cab.port.z:d.hip.z-0.355
        let cushion=[V4(1,0,0,wall),V4(-1,0,0,wall),V4(0,1,0,-d.belt+0.014),
                     V4(0,-1,0,d.belt+0.223),V4(0,0,1,-rearCut),V4(0,0,-1,d.kneeRoom)]
        // Parcel 83's rear panes were drawn on top of solid rear doors.
        // Cut just underneath each pane, keeping its black rim and glazing.
        let rearCuts:[[V4]] = pennyLoad && vehicle == .van ? [-1,1].map { s in
            [V4(Float(s),0,0,-0.169),V4(-Float(s),0,0,0.711),
             V4(0,1,0,-1.669),V4(0,-1,0,2.051),V4(0,0,-1,-2.565)]
        } : []
        var original:Float=0,retained:Float=0,removed:Float=0
        for group in source.pieces {
            let clear=group.material == .window
            var a=[ArtFace](),b=[ArtFace](),c=[ArtFace](),waste=[ArtFace]()
            for face in group.faces {
                original+=Self.area(face)
                var intact=[ArtFace](),rightSide=[ArtFace]()
                if vehicle != .truck && vehicle != .wren && !clear && abs(face.n.y)>0.80 {
                    Self.trim(face,cushion,&waste,&intact)
                } else {intact.append(face)}
                if !clear && !rearCuts.isEmpty {
                    for opening in rearCuts {
                        var outside=[ArtFace]()
                        for piece in intact {Self.trim(piece,opening,&waste,&outside)}
                        intact=outside
                    }
                }
                if vehicle == .wren {rightSide=intact} // the saloon has separate leaves
                else {for p in intact {Self.trim(p,clipLeft,&a,&rightSide)}}
                for p in rightSide {Self.trim(p,clipRight,&b,&c)}
            }
            for f in waste {removed+=Self.area(f)}
            func put(_ triangles:[ArtFace],_ to:inout [ArtBatch]){
                if triangles.isEmpty {return}
                for f in triangles {retained+=Self.area(f)}
                to.append(ArtBatch(channel:group.channel,material:group.material,color:group.color,faces:triangles))
            }
            if clear {put(a,&gl);put(b,&gr);put(c,&windows)}
            else {put(a,&l);put(b,&r);put(c,&hull)}
        }
        func piece(_ n:String,_ g:[ArtBatch])->ArtPart {ArtPart(name:n,pivot:.zero,pieces:g)}
        body=piece("body",hull);glass=piece("glass",windows)
        left=piece("left",l);right=piece("right",r)
        upperL=piece("windowL",gl);upperR=piece("windowR",gr)
        boxRear=vehicle == .taxi ? Self.rearTaxi(body,glass):nil
        originalArea=original;area=retained;cutArea=removed
    }
}

// Plug doors move outside the skin before the two leaves slide apart.
// The opening stays put in sprung-body space as the bus settles on its tyres.
enum WrenDoor {
    static let entrance=WrenCab.threshold
    static let stroke:Float=0.485
    static func offset(_ fore:Bool,_ t:Float)->V3 {
        V3(-0.076*ease(0,0.27,t),0,(fore ? stroke:-stroke)*ease(0.206,1,t))
    }
    static func draw(_ part:ArtPart,_ body:Basis,_ phase:Float,_ paint:ArtPaint,_ solid:Mesh,_ glass:Mesh?) {
        let frame=body.moved(part.pivot+offset(part.name=="entryFore",phase))
        guard let glass else {solid.drawPart(part,frame,paint);return}
        func group(_ clear:Bool)->ArtPart {
            ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.filter{($0.material == .window)==clear})
        }
        solid.drawPart(group(false),frame,paint)
        glass.drawPart(group(true),frame,paint)
    }
}

struct CarTrim {
    var skin:BodySkin
    var skipperCab:Skipper.Cab?
    var skipperDriver=false
    var driverShell:ArtPart?
    let glass:Mesh
    var exam:Float=0
    let change:VehicleTransfer?
    let serviceRun:BusShift?
    let owner,running:Bool
    let formerDriver:Int?
    let pillion:Pillion?
    let win:Pillion?
    let pennyLoad:Bool
    let boxSeat:BoxSeat.Pose?
    let detail:Int
    let id:Int
    let person:V2
    let heading,time,steer:Float
    init(_ skin:BodySkin,_ panes:Mesh,_ state:Run,_ transfer:VehicleTransfer?,_ owner:Bool,_ active:Bool,_ number:Int,_ formerDriver:Int?=nil,
         win:Pillion?=nil,pennyLoad:Bool=false,detail:Int=0) {
        self.formerDriver=formerDriver
        self.win=win;self.pennyLoad=pennyLoad;self.detail=detail
        pillion=owner && state.ride?.carID==number ? state.pillion:state.buyer(number)
        self.skin=skin;glass=panes;change=transfer;self.owner=owner;running=active;id=number
        person=state.pos;heading=state.yaw;time=state.clock;steer=state.steer
        serviceRun=state.job?.carID==number ? state.shift:nil
        boxSeat=number==Platers.cabID && skin.shape.vehicle == .taxi ? BoxSeat.pose(state.boxOffice):nil
    }
    var shape:DoorShape {skin.shape}
    var service:String {serviceRun?.label ?? "24  STEEL END"}
    var entry:Float {
        if let run=serviceRun,run.locked {return run.opening}
        guard let change,change.sliding else {return 0}
        return sat(change.angle/1.128)
    }
    func door(_ root:Basis,_ side:Float)->Basis {
        if side>0 && exam>0 {return shape.leaf(root,side,exam)}
        if side<0,let seat=win ?? pillion,seat.angle>0 {return shape.leaf(root,side,seat.angle)}
        guard let c=change,!c.sliding,c.side==side,c.angle>0 else {return root}
        return shape.leaf(root,side,c.angle)
    }
    func assemble(_ mesh:Mesh,_ rig:Chassis,_ tint:ArtPaint) {
        let d=shape,root=rig.shell
        let back=boxSeat==nil ? nil:skin.boxRear
        mesh.drawPart(driverShell ?? back?.body ?? skin.body,root,tint)
        let glazing=back?.glass ?? skin.glass
        glass.drawPart(skipperCab == nil ? glazing:Skipper.Cab.clear(glazing),root,tint)
        if skipperCab != nil && detail>0 {
            for side:Float in [-1,1] {
                let vane=side<0 ? skin.upperL:skin.upperR
                let sheet=side<0 ? Skipper.Cab.rollPane(vane,skipperCab?.opening ?? 0):vane
                mesh.drawPart(side<0 ? skin.left:skin.right,root,tint)
                glass.drawPart(Skipper.Cab.clear(sheet),root,tint)
            }
            if let skipperCab {mesh.skipperRider(skipperCab,root,time,1)}
            return
        }
        if let back,let boxSeat {
            let leaf=BoxSeat.doorFrame(root,boxSeat.door)
            mesh.drawPart(back.door,leaf,tint)
            glass.drawPart(back.pane,leaf,tint)
            rearTaxiSaloon(mesh,root,leaf,boxSeat,tint)
        }
        let ink=rgb(0x121c27),rubber=rgb(0x101618),trim=rgb(0x2d3941)
        let h=d.hip
        let m=ArtLibrary.shared
        let chair=m?["seat_"+d.trim,0],panel=m?["panel_"+d.trim,0]
        let rear=skipperCab == nil ? h.z-0.332:Skipper.Cab.port.z
        let centre=(d.back+d.hinge)*0.5
        let padY=d.belt-0.016
        let padH=padY-d.sill
        // Fill the volume left after removing the concealed solid deck.
        mesh.t=root
        let span=d.kneeRoom-rear
        if d.vehicle == .wren {
            // Raised driver's plinth and modesty panel. The left half
            // stays at saloon level all the way up to the entrance.
            saloon(mesh,root,tint)
            let width:Float=1.008
            mesh.box(V3(h.x,0.428,centre),V3(width,0.210,1.194),ink,.rubber)
            mesh.box(V3(h.x,0.714,h.z),V3(0.357,0.365,0.406),trim)
            mesh.box(V3(h.x,0.965,1.912),V3(width,0.873,0.054),rgb(0x134851))
            mesh.box(V3(h.x,1.42,1.912),V3(width,0.044,0.06),rgb(0xf9ae33))
            mesh.box(V3(h.x,0.831,3.206),V3(width,0.642,0.339),ink)
            mesh.box(V3(h.x,1.151,3.191),V3(width,0.18,0.54),trim)
            mesh.box(V3(h.x,1.297,3.073),V3(0.472,0.135,0.316),ink)
        } else {
            mesh.box(V3(0,d.deck-0.042,(rear+d.kneeRoom)*0.5),V3(2*d.x-0.19,0.083,span),ink,.rubber)
            if back==nil && skipperCab==nil {
                mesh.box(V3(0,(d.deck+d.belt)*0.5,rear),V3(2*d.x-0.178,d.belt-d.deck,0.055),ink)
            }
            mesh.box(V3(0,(d.deck+padY)*0.5,d.kneeRoom),V3(2*d.x-0.17,padY-d.deck,0.055),ink)
            if skipperCab==nil {mesh.box(V3(0,padY-0.083,d.kneeRoom-0.12),V3(2*d.x-0.22,0.177,0.32),trim)}
            mesh.box(V3(0,h.y-0.071,h.z+0.211),V3(0.184,0.26,0.55),ink)
        }
        if !d.tall && back==nil {
            // Dark parcel shelf stops sunlight from turning the back of
            // the cabin into an extension of the bonnet.
            let depth:Float=d.vehicle == .coupe ? 0.512:0.695
            let p=V3(0,d.belt+0.103,rear-depth*0.5)
            mesh.box(p,V3(2*d.x-0.41,0.064,depth),ink)
            mesh.box(p+V3(0,0.069,-0.122),V3(2*d.x-0.569,0.166,0.177),trim)
            for s:Float in [-1,1] {
                mesh.box(p+V3(0.361*s,0.199,-0.116),V3(0.239,0.162,0.156),ink)
            }
        } else if d.vehicle == .van && skipperCab==nil {
            mesh.box(V3(0,1.478,rear-0.055),V3(1.725,1.47,0.053),trim)
        }
        let mirror=V3(0,d.roof-0.084,d.top+0.022)
        if !skipperDriver {
            mesh.box(mirror,V3(0.22,0.071,0.034),ink)
            mesh.box(mirror+V3(0,0,-0.018),V3(0.202,0.059,0.006),rgb(0x63758c),.metal)
            mesh.beam(mirror,mirror+V3(0,0.124,-0.06),0.019,ink)
        }
        let native=d.vehicle == .cairn || skipperCab != nil
        let steering=native ? d.vehicle.eye+DrivingSeat.wheel:h+V3(0,0.389,0.384)
        if skipperCab==nil {mesh.beam(steering,steering+V3(0,-0.046,0.286),0.071,ink)}
        if skipperDriver {
            // The moving wheel and Jo's hands render in the driver's seat pass.
        } else if native,let cabin=m?[d.vehicle.cabin,0] {
            if skipperCab != nil {mesh.drawPart(cabin[joint:"body"],root.moved(d.vehicle.eye),tint)}
            let wheel=root.moved(d.vehicle.eye).applied(to:DrivingSeat.wheelBasis(owner ? steer:0))
            mesh.drawPart(cabin[joint:"wheel"],wheel,tint)
        } else {
            for i in 0..<12 {
                func rim(_ j:Int)->V3 {
                    let a=dir(tau*Float(j)/12)
                    return steering+V3(a.x*0.154,a.y*0.145,a.y*0.04)
                }
                mesh.beam(rim(i),rim(i+1),0.028,rubber,.rubber)
                if i%4==2 {mesh.beam(rim(i),steering,0.036,trim)}
            }
        }
        for side:Float in [-1,1] {
            if d.vehicle == .wren && side<0 {continue}
            let frame=door(root,side)
            mesh.drawPart(side<0 ? skin.left:skin.right,frame,tint)
            let vane=side<0 ? skin.upperL:skin.upperR
            if let skipperCab {
                let sheet=side<0 ? Skipper.Cab.rollPane(vane,skipperCab.opening):vane
                glass.drawPart(Skipper.Cab.clear(sheet),frame,tint)
                if side<0 {Skipper.Cab.windowSeal(mesh,frame)}
            } else {glass.drawPart(vane,frame,tint)}
            let pos=side<0 && skipperCab != nil ? Skipper.Cab.passenger:V3(h.x*side,h.y,h.z)
            let scaleY=min(1,(d.roof-h.y+0.007)/0.764)
            if let chair {
                let seat=root.moved(pos).scaled(V3(side,scaleY,1))
                mesh.drawPart(chair[joint:"body"],seat,tint)
            }
            // A darker lip at the opening keeps the footwell and the
            // bottom of the sill joined even when viewed from the ground.
            mesh.t=root
            // The Six's shoulder turns inward 46 mm below the glass.
            // Recess its opening trim and cap below the shoulder so the
            // black jamb cannot show through the enamel from outside.
            let inset:Float=d.vehicle == .cairn ? 0.038:0
            let lip=(d.x-0.109-inset)*side
            let base=V3(lip,d.sill-0.018,centre)
            mesh.box(base,V3(0.135,0.05,d.swing+0.035),rubber,.rubber)
            mesh.box(base+up*0.024,V3(0.094,0.013,d.swing*0.786),rgb(0x808b8d),.metal)
            for z:Float in [d.back-0.022,d.hinge+0.022] {
                mesh.box(V3(lip,d.sill+padH*0.5,z),V3(0.132,padH+0.014,0.056),ink,.rubber)
            }
            if let panel {
                let pos=V3(side*(d.x-0.074-inset),d.sill+0.007,centre)
                let leaf=frame.moved(pos).scaled(V3(side,(padH-0.013)/0.536,(d.swing-0.015)/0.9))
                mesh.drawPart(panel[joint:"body"],leaf,tint)
            }
            if let pose=change,pose.side==side,!pose.walking {
                if d.tall {
                    let ladder=pose.angle/1.128
                    for point in d.steps(side) {
                        let p=point-V3((1-ladder)*side*0.312,0,0)
                        mesh.box(p-up*0.026,V3(0.236,0.052,0.29),ink,.rubber)
                        mesh.box(p-V3(-side*0.113,0.021,0),V3(0.02,0.032,0.27),rgb(0xb7c3c5),.metal)
                        for z:Float in [-0.087,-0.029,0.029,0.087] {
                            mesh.box(p+V3(0,0.004,z),V3(0.21,0.009,0.011),rgb(0x718087),.trim)
                        }
                        mesh.beam(p-up*0.042,V3(0.943*side,d.sill+0.02,point.z),0.042,trim)
                    }
                }
                mesh.t=frame
                // Expose the painted end, latch recess, weather strip
                // and window channel as the slab peels away from the sill.
                let z=d.back+0.009
                let a=V3(side*(d.x-0.044),d.sill+padH*0.5,z)
                mesh.box(a,V3(0.068,padH,0.02),tint.paint,.auto)
                mesh.box(a+V3(0,0.096,-0.011),V3(0.044,0.078,0.008),ink)
                mesh.box(a+V3(0,0.117,-0.015),V3(0.018,0.011,0.008),rgb(0xaab6b7),.metal)
                mesh.box(V3(side*(d.x-0.067),padY+0.003,centre),V3(0.077,0.032,d.swing),rubber,.rubber)
                let post=V3(side*(d.x-0.086),d.belt,z)
                let topX:Float=d.vehicle == .wren ? 1.081:d.vehicle == .truck ? 1.074:d.vehicle == .van ? 0.847:d.x-0.252
                let corner=V3(side*topX,d.roof,z)
                mesh.beam(post,corner,0.035,rubber,.rubber)
                let front=V3(corner.x,d.roof,d.top)
                mesh.beam(corner,front,0.031,rubber,.rubber)
                mesh.beam(front,V3(post.x,d.belt,d.hinge),0.027,rubber,.rubber)
            }
        }
        mesh.t = .identity
        if !skipperDriver && (running || change != nil) {occupant(mesh,root,steering)}
        if let skipperCab {mesh.skipperRider(skipperCab,root,time,detail)}
        else if let win {win.draw(mesh,root,d.vehicle,time,detail:detail)}
        else {pillion?.draw(mesh,root,d.vehicle,time)}
        if pennyLoad {mesh.pennyLining(root,detail);mesh.pennyCargo(root,detail)}
    }
}

// Reuse the artist's full walking skeleton. The knee and elbow point
// toward separate poles, so turns and tall footboards remain articulated.
struct Reach {
    let upper,lower:Basis
    let end:V3
    init(_ start:V3,_ target:V3,_ pole:V3,_ u:Float,_ l:Float,_ forward:V3) {
        let q=target-start
        let f=length_squared(q)<0.00001 ? -up:unit(q)
        let span=clamp(length(q),abs(u-l)+0.004,u+l-0.001)
        let proj=(u*u+span*span-l*l)/(2*span)
        let radius=sqrt(max(0,u*u-proj*proj))
        var axis=unit(pole-f*dot(f,pole))
        if length_squared(axis)<0.5 {axis=unit(cross(f,abs(f.y)<0.8 ? up:V3(1,0,0)))}
        let joint=start+f*proj+axis*radius
        end=start+f*span
        func bone(_ start:V3,_ finish:V3)->Basis {
            let y=unit(start-finish)
            let basis=abs(dot(y,forward))<0.987 ? forward:(y.z<0 ? up:-up)
            let x=unit(cross(y,basis))
            return Basis(p:start,x:x,y:y,z:cross(x,y))
        }
        upper=bone(start,joint);lower=bone(joint,end)
    }
}
extension Basis {
    func applied(to child:Basis)->Basis {
        Basis(p:at(child.p),x:rotate(child.x),y:rotate(child.y),z:rotate(child.z))
    }
    func localPoint(_ q:V3)->V3 {
        let d=q-p
        return V3(dot(d,x),dot(d,y),dot(d,z))
    }
}

extension CarTrim {
    static func wardrobe(_ identity:Int,_ model:Vehicle)->ArtPaint {
        let i=abs(identity)%4
        let coat=model == .patrol ? 0x182740:[0x2e6773,0x436033,0x96512b,0x4f384d][i]
        return ArtPaint(skin:rgb([0xd79570,0x75371f,0xe3b794,0x915639][i]),hair:rgb(0x332521),
                        coat:rgb(coat),trousers:rgb(0x203146),accent:rgb(0x288c85))
    }

    func recoveryDriver(_ mesh:Mesh,_ cab:Basis) {
        // Share the seated IK and hands with the freight driver. The Vane
        // deck is lower, and its cab begins further ahead of the rear axle.
        let inside=cab.moved(V3(0.55,1.48,2.27)-shape.hip)
        occupant(mesh,inside,shape.hip+V3(0,0.389,0.384))
    }
    private func occupant(_ mesh:Mesh,_ root:Basis,_ wheel:V3) {
        let d=shape
        let actorID=formerDriver ?? id
        let hero=formerDriver==nil && (owner || change != nil)
        let kind=abs(actorID)%4
        guard let model=ArtLibrary.shared?[hero ? mesh.joRig.coat.asset:"walker"+String(kind),hero ? 0:1] else {return}
        let palette=hero ? mesh.joRig.fabric:Self.wardrobe(actorID,d.vehicle)
        let heroScale:Float=hero ? 1.02:1
        let a=change?.seated ?? 1,side=change?.side ?? 1
        if let move=change,move.walking {
            let m=move.metres,w=move.walk
            let across=w.point(m+0.232)-w.point(m-0.232)
            let aim=yawOf(move.entering ? across:-across)
            let atDoor = -side*0.595
            let facing=angle((move.entering || formerDriver != nil ? move.yaw:heading)-move.car.yaw)
            let look=facing+angle(aim-facing)*ease(0,0.329,m)
            let gaze=look+angle(atDoor-look)*ease(w.total-0.392,w.total,m)
            var pos=w.point(m)
            if !move.entering && formerDriver==nil {
                let delta=person-move.person
                let f=dir(move.car.yaw)
                pos+=V2(dot(delta,right(f)),dot(delta,f))*(1-ease(0,w.total,m))
            }
            let speed=w.total/w.seconds
            let rate=speed*ease(0,0.239,min(m,w.total-m))
            let basis=root.moved(v3(pos),gaze).scaled(V3(repeating:heroScale))
            let phase=Gait(speed).advance(move.entering ? m:w.total-m,heroScale)
            mesh.pose(model,basis,phase,rate,0,palette,time)
            return
        }
        let boarding=change?.sliding ?? false
        let crouch=boarding ? 0:ease(0.206,0.51,a)-ease(0.624,0.883,a)
        let inSeat=boarding ? ease(0.637,0.894,a):ease(0.37,0.704,a)
        let fit=min(1,(d.roof+0.019-d.hip.y)/0.928)
        let scale=heroScale*mix(1,fit,ease(0.292,0.564,a))
        let contact=change.map{$0.entering || formerDriver != nil ? $0.person:person} ?? person
        let stop=change.flatMap{$0.walk.seconds>0 ? $0.walk.end:nil}
        let from=stop ?? V2(dot(contact-xz(root.p),unit(xz(root.x))),dot(contact-xz(root.p),unit(xz(root.z))))
        let head=change.map{$0.entering || formerDriver != nil ? $0.yaw:heading} ?? heading
        let localHeading=stop != nil ? -side*0.595:angle(head-yawOf(xz(root.z)))
        let open=door(.identity,side)
        let seat=d.hip
        let step=d.tall ? d.deck*0.47:0
        let rise=step*(ease(0.17,0.46,a)-ease(0.5,0.711,a))
        let upright=v3(from,0.91*heroScale)
        // Stand behind the swinging slab and pivot backwards onto the
        // cushion. Move across the passenger seat on a left-side entry.
        let waiting=V3(side*(d.x+0.456),0.91+rise,d.back-0.283)
        let reach=lerp(upright,waiting,ease(0,0.291,a))
        let atSill=V3(side*(d.x+0.166),max(0.703+rise,seat.y+0.08),d.back+0.116)
        let byDoor=lerp(reach,atSill,ease(0.286,0.455,a))
        let first=V3(seat.x*side,seat.y,seat.z)
        let seated=boarding ? seat:lerp(first,seat,ease(0.626,0.918,a))
        var hip=lerp(byDoor,seated,ease(0.431,0.678,a))
        let inspect=localHeading+angle(-side*0.595-localHeading)*ease(0,0.247,a)
        let spin=angle(inspect)+angle(side*0.81-inspect)*ease(0.23,0.52,a)
        var yaw=angle(spin)*(1-ease(0.512,0.802,a))
        if boarding {
            // Step through the nearside entrance, cross the platform
            // and turn forwards onto the driver's raised seat.
            let threshold=V3(-1.702,upright.y,2.597)
            let wait=lerp(upright,threshold,ease(0,0.198,a))
            let platform=V3(-0.348,upright.y+0.329,2.597)
            let cross=lerp(wait,platform,ease(0.227,0.585,a))
            let rise=V3(0.141,0.078,-0.038)*sin(pi*inSeat)
            hip=lerp(cross,seat,inSeat)+rise
            yaw=(localHeading+angle(pi*0.5-localHeading)*ease(0,0.221,a))*(1-ease(0.535,0.747,a))
        }
        let feet=Basis(hip,yaw)
        let back=(d.vehicle == .classic || d.vehicle == .coupe) ? Float(0.157):0.081
        let tuck:Float=d.tall ? 0.525:0.878
        let chest=feet.moved(.zero,0,back*inSeat-0.041-crouch*tuck,crouch*side*0.324)
        let stretched=V3(repeating:scale)
        func draw(_ name:String,_ pose:Basis) {
            mesh.drawPart(model[joint:name],root.applied(to:pose.scaled(stretched)),palette)
        }
        draw("body",feet.moved(V3(0,-0.91*scale,0)))
        draw("torso",chest)
        let neck=(model[joint:"head"].pivot-up*0.91)*scale
        let watching=hero ? -steer*0.19*inSeat:0.022*sin(time*1.7+Float(kind))
        let glance=chest.moved(neck,watching-side*0.47*crouch,0.21*crouch-inSeat*back)
        mesh.drawHead(model[joint:"head"],root.applied(to:glance.scaled(stretched)),palette,
                      hero ? .courier:Portrait.local(kind),hero ? 0:abs(actorID),time)
        for sign:Float in [-1,1] {
            let k=sign<0 ? "L":"R"
            let femur=model[joint:"thigh"+k],shin=model[joint:"shin"+k],shoe=model[joint:"shoe"+k]
            let upper=length(femur.pivot-shin.pivot)*scale
            let lower=length(shin.pivot-shoe.pivot)*scale
            let joint=feet.at((femur.pivot-up*0.91)*scale)
            let leading=sign != side
            let swing=boarding ? ease(leading ? 0.562:0.66,leading ? 0.804:0.937,a)
                :leading ? ease(0.258,0.545,a):ease(0.486,0.762,a)
            let lift=sin(pi*swing)
            let goal=V3(seated.x+sign*0.123,d.deck+0.13*scale,min(d.hinge-0.086,seated.z+0.513))
            let stride=sign<0 ? ease(0.031,0.206,a):ease(0.122,0.293,a)
            let footBase=lerp(upright,waiting,stride)
            let level=V3(footBase.x,0.131*scale+sin(pi*stride)*0.083,footBase.z)+feet.x*sign*0.108
            var planted=level
            if boarding {
                let step=leading ? ease(0.217,0.46,a):ease(0.351,0.612,a)
                let enter=V3(-1.71,0.131*scale,2.597-sign*0.103)
                let stance=V3(leading ? -0.374:-0.694,0.329+0.131*scale,enter.z)
                let offset=lerp(level,enter,ease(0,0.205,a))
                planted=lerp(offset,stance,step)+up*(sin(pi*step)*0.227)
            } else if d.tall,let board=leading ? d.steps(side).first:d.steps(side).last {
                let climbing=leading ? ease(0.062,0.249,a):ease(0.226,0.422,a)
                let ankle=board+V3(0,0.131*scale,-0.025)
                planted=lerp(level,ankle,climbing)+up*(sin(pi*climbing)*0.11)
            }
            let foot=lerp(planted,goal,swing)+up*lift*(0.269+d.deck*0.35)
            let pole=feet.z+feet.x*(sign*0.09)
            let leg=Reach(joint,foot,pole,upper,lower,feet.z)
            draw("thigh"+k,leg.upper);draw("shin"+k,leg.lower)
            draw("shoe"+k,Basis(leg.end,yaw+sign*0.081,-lift*0.3))
            let arm=model[joint:"arm"+k]
            let shoulder=chest.at((arm.pivot-up*0.91)*scale)
            let hanging=shoulder+feet.x*(sign*0.068)-up*(0.567*scale)+feet.z*0.037
            let turning=hero ? -steer*0.95:0
            let palm=d.vehicle == .cairn ? d.vehicle.eye+DrivingArm(sign,owner ? steer:0).wrist:
                wheel+V3(sign*0.15*cos(turning),0.03+sign*0.15*sin(turning),-0.04)
            let pull=V3(side*(d.x-0.135),d.belt-0.13,d.back+d.swing*0.69)
            let outside=V3(side*(d.x+0.022),d.belt-0.112,d.back+0.173)
            let handle=open.at(lerp(outside,pull,ease(0.216,0.5,a)))
            var hand=lerp(hanging,palm,boarding ? ease(0.659,0.894,a):ease(0.36,0.74,a))
            if boarding {
                let lift=ease(0.17,0.34,a)-ease(0.54,0.72,a)
                hand+=feet.z*0.213*lift+up*0.115*lift
            } else if sign==side {
                let grasp=ease(0,0.127,a)*(1-ease(0.86,0.992,a))
                hand=lerp(hand,handle,grasp)
            } else {
                hand+=up*0.163*crouch
            }
            let wrist=Reach(shoulder,hand,-up+feet.x*sign*0.52-feet.z*0.55,0.291*scale,0.357*scale,feet.z)
            draw("arm"+k,wrist.upper);draw("forearm"+k,wrist.lower)
        }
    }
}

extension DoorShape {
    // The upper step sits behind the steer axle. Both boards retract
    // inside the sill as the opened door returns to its shut line.
    func steps(_ side:Float)->[V3] {
        switch vehicle {
        case .truck:return [V3(1.405*side,0.424,1.654),V3(1.309*side,1.047,1.834)]
        case .van:return [V3(1.075*side,0.248,0.474)]
        case .wren:return [V3(1.251*side,0.248,1.885)]
        default:return []
        }
    }
}
