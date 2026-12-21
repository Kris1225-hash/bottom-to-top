import Foundation
import simd

extension TileBuilder {
    func berths() {
        guard !w.landings.isEmpty,let library=ArtLibrary.shared else {return}
        let ink=rgb(0x1d4051),edge=rgb(0xefaa34),light=rgb(0xe2dfcc)
        for j in w.landings where Tile(j.point)==tile {
            let paint=ArtPaint(paint:rgb(0x254453),trim:light,accent:edge)
            if let model=library["pontoon",min(lod,2)] {
                mesh.drawModel(model,Basis(j.at(0),j.yaw),paint)
            }
            mesh.t = .identity
            let n=Int(ceil((j.reach-1.68)/2.97))
            func x(_ i:Int)->Float {mix(-j.reach,-1.68,Float(i)/Float(n))}
            mesh.segment(j.at(-j.reach,0,-0.097),j.at(-1.68,0,-0.097),Jetty.half*2,ink,.metal,0.18)
            for i in 0..<n {
                let a=x(i),b=x(i+1),h=Jetty.half
                mesh.quad(j.at(a,-h),j.at(a,h),j.at(b,h),j.at(b,-h),rgb(i%2==0 ? 0x839290:0x889591),.gravel)
                if detail {
                    for k in 0..<7 {
                        let dx=mix(a,b,Float(k)/7)
                        mesh.segment(j.at(dx,-1.18,0.006),j.at(dx,1.18,0.006),0.052,ink,.rubber,0.012)
                    }
                }
                for s:Float in [-1,1] {
                    let z=h*s
                    if medium || i%2==0 {
                        mesh.segment(j.at(a,z,-0.19),j.at(a,z,1.08),0.104,ink,.metal)
                        mesh.segment(j.at(a,z,0.99),j.at(a,z,1.109),0.122,edge,.paint)
                    }
                    if i==n-1 {mesh.segment(j.at(b,z,-0.09),j.at(b,z,1.08),0.142,ink,.metal)}
                    if detail {mesh.segment(j.at(a,z,0.54),j.at(b,z,0.54),0.062,ink,.metal)}
                    mesh.segment(j.at(a,z,1.015),j.at(b,z,1.015),0.096,light,.paint)
                    mesh.segment(j.at(a,z,0.046),j.at(b,z,0.046),0.113,edge,.paint,0.113)
                    if j.port == .tresco && i%3==1 {
                        let p=j.at(a,z)
                        mesh.segment(v3(xz(p),-1.68),p,0.48,ink,.metal)
                        if medium {mesh.segment(p+up*0.15,p-up*0.24,0.531,edge,.paint)}
                        if i%6==1 {
                            mesh.segment(p,p+up*2.2,0.123,ink,.metal)
                            mesh.segment(p+up*2.2,p+up*2.51,0.225,light,.glow)
                            mesh.lamps.append(p+up*2.38)
                        }
                    }
                }
            }
            if !medium {continue}
            mesh.t=Basis(j.at(0),j.yaw)
            mesh.box(V3(1.59,0.045,0),V3(0.17,0.088,13.46),ink,.rubber)
            for step in -13...13 {
                let z=Float(step)*0.48
                mesh.box(V3(1.588,0.092,z),V3(0.161,0.008,0.28),edge,.paint)
            }
            mesh.t=Basis(j.at(-1.22,-5.69),j.yaw)
            mesh.box(V3(0,0.83,0),V3(0.138,1.66,0.138),ink,.paint)
            mesh.box(V3(0,2.06,0),V3(2.36,0.829,0.09),light,.paint)
            for sign:Float in [-1,1] {
                mesh.label("LAUNCH",V3(0,2.19,sign*0.052),V2(2.27,0.44),0xffdb79,0x184351,back:sign<0)
                mesh.label(j.title.uppercased(),V3(0,1.837,sign*0.052),V2(2.27,0.261),0x184351,0xf1e7cd,back:sign<0)
            }
            let entrance=j.at(-j.reach+0.74,1.45)
            mesh.t=Basis(entrance,j.yaw-pi/2)
            mesh.box(V3(0,1.11,0),V3(0.13,2.22,0.13),ink,.metal)
            mesh.box(V3(0,2.49,0),V3(1.97,0.54,0.143),edge,.paint)
            let title=j.port == .tresco ? "WATCH HOUSE":"PILOT BOAT"
            for s:Float in [-1,1] {mesh.label(title,V3(0,2.49,s*0.076),V2(1.86,0.414),0xffdd89,0x15384a,back:s<0)}
            if j.port == .hugh {
                mesh.t=Basis(j.at(-6,Jetty.half),j.yaw)
                mesh.box(V3(0,1.793,0),V3(0.104,1.54,0.087),ink,.metal)
                mesh.box(V3(0,2.523,0),V3(1.773,0.508,0.09),light,.paint)
                mesh.label("SOUND WATCH",V3(0,2.524,-0.053),V2(1.724,0.42),0x1f514f,0xffddb5,back:true)
                mesh.box(V3(0,2.86,0),V3(0.36,0.145,0.172),ink,.paint)
                mesh.box(V3(0,2.867,-0.02),V3(0.249,0.11,0.156),light,.glow)
                mesh.lamps.append(j.at(-6,1.3,2.86))
            }
            mesh.t = .identity
        }
        if Tile(SoundWatch.centre)==tile {watchHouse(library);garden(library)}
        for m in SeaMark.fixtures where m.kind == .light && Tile(m.p)==tile {
            guard let model=library["perch",min(lod,2)] else {continue}
            mesh.drawModel(model,Basis(v3(m.p),m.yaw),ArtPaint(paint:rgb(m.colour),stone:rgb(0x848373),trim:light,accent:edge))
        }
        mesh.t = .identity
    }
}

struct SeaPose {
    let root:Basis
    init(_ p:V2,_ yaw:Float,_ tick:Float,_ wet:Float,_ underway:Float=0,_ turn:Float=0,_ scale:Float=1) {
        let offset=dot(p,V2(0.23,0.14))
        let phase=tick*1.86+offset
        let heave=(0.038+wet*0.039)*scale
        let chop=sin(phase*1.573+0.43)
        let y=(sin(phase)+chop*0.37)*heave+underway*0.094
        let pitch=cos(phase)*heave*0.32+underway*(0.087+chop*0.012)
        let roll=sin(phase*0.713)*heave*0.56-turn*0.171
        root=Basis(v3(p,y),yaw,pitch,roll)
    }
}

// Split the Blender batches once per distance level. The pane moves with the
// console and uses the transparent pass, not the hull's shadow or mirror mesh.
private struct LaunchSection {
    let hull,screen:ArtPart
    init(_ part:ArtPart) {
        hull=ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.filter{$0.material != .window})
        screen=ArtPart(name:part.name,pivot:part.pivot,pieces:part.pieces.filter{$0.material == .window})
    }
    static let levels=(0...2).map { level in
        ArtLibrary.shared?["pilotrib",level]?.parts.map(LaunchSection.init) ?? []
    }
}

extension Mesh {
    func harbourLife(_ g:Game,_ eye:V2,_ panes:Mesh?) {
        guard !g.world.landings.isEmpty,let library=ArtLibrary.shared else {return}
        let s=g.visible,time=s.clock
        if Scilly.owns(eye) {
            listeningPost(s,eye)
            if let j=g.world.jetty(.hugh),distance_squared(j.point,eye)<sq(78) {
                let p=j.at(-6,0.954,0.008)
                let delta=s.pos-xz(p)
                let body=yawOf(-j.axis)
                let angleTo=angle(yawOf(delta)-body)
                let look=clamp(angleTo,-0.96,0.96)*(1-ease(3,9,length(delta)))
                human(p,body+look*0.31,0,0,10,1.022,detail:distance_squared(j.point,eye)<sq(28),
                      time:time,glance:look*0.59+0.088*sin(time*0.962))
            }
            for p in [SoundWatch.east,SoundWatch.west] {
                let d=distance_squared(p,eye)
                guard d<sq(280),let m=library["listener",d<sq(72) ? 0:1] else {continue}
                let pose=SeaPose(p,0.12*sin(time),time,s.wet,0,0,1.48)
                let lens=sin(time*6)>0.14 ? rgb(0x4bffb4):rgb(0x163835)
                drawModel(m,pose.root,ArtPaint(paint:rgb(0xf8b526),trim:rgb(0xf5edcf),accent:lens))
            }
        }
        for m in SeaMark.fixtures {
            let d=distance_squared(m.p,eye)
            if d>sq(345) {continue}
            let lit=m.bright(time)
            if m.kind == .light {
                if lit {
                    t=Basis(v3(m.p,6.25))
                    cylinder(.zero,0.243,0.42,m.flash,8,.glow)
                }
                continue
            }
            let buoy=m.kind == .can
            let level=d<sq(buoy ? 42:63) ? 0:1
            if let model=library[buoy ? "canbuoy":"coble",level] {
                let pose=SeaPose(m.p,m.yaw+0.09*sin(time*0.47+m.p.y),time,s.wet,0,0,buoy ? 1.94:1.09)
                let lens=buoy ? m.flash*(lit ? 1:0.107):rgb(0xf7ad36)
                drawModel(model,pose.root,ArtPaint(paint:rgb(m.colour),trim:rgb(0xf7ebd5),accent:lens))
                if d<sq(37) && !buoy {
                    let stake=v3(m.p+dir(m.yaw)*4)
                    segment(pose.root.at(V3(0,0.74,2.53)),stake,0.037,rgb(0x927652),.rubber)
                    t=Basis(stake);cylinder(.zero,0.15,0.297,rgb(0xeb6c2f),8,.paint,top:0.118)
                }
            }
        }
        for j in g.world.landings where s.vesselAt(j.port) && distance_squared(j.boat,eye)<sq(244) {
            let d=distance_squared(eye,j.boat)
            let pose=SeaPose(j.boat,yawOf(j.ahead),time,s.wet)
            launch(pose.root,0,j.port == .penryn ? 0xe55d29:0xdf5424,d<sq(57) ? 0:d<sq(139) ? 1:2,panes)
            if d<sq(58) {
                let f:Float=j.port == .penryn ? -1:1
                for side:Float in [-1,1] {
                    let end=pose.root.at(V3(-f*0.78,0.606,2.24*side))
                    let start=j.at(1.24,5.38*f*side,0.072)
                    let mid=(end+start)*0.5-up*0.28
                    segment(start,mid,0.034,rgb(0xc8af74),.matte)
                    segment(mid,end,0.034,rgb(0xc8af74),.matte)
                }
            }
        }
        t = .identity
    }
    func launch(_ frame:Basis,_ tiller:Float,_ colour:Int,_ level:Int,_ panes:Mesh?) {
        let paint=ArtPaint(paint:rgb(colour),door:rgb(0x1d2933),trim:rgb(0xefe8cd),accent:rgb(0xffc43c))
        for section in LaunchSection.levels[level] {
            let part=section.hull
            let pose=frame.moved(part.pivot,part.name=="outboard" ? -tiller*0.47:0)
            drawPart(part,pose,paint)
            if !section.screen.pieces.isEmpty {(panes ?? self).drawPart(section.screen,pose,paint)}
        }
    }
}

extension TileBuilder {
    func watchHouse(_ library:ArtLibrary) {
        let origin=Basis(v3(SoundWatch.centre,SoundWatch.level),pi)
        let navy=rgb(0x23455b),cream=rgb(0xe5ddbf),teal=rgb(0x175561),safety=rgb(0xe86336)
        let tint=ArtPaint(wall:rgb(0xd7d5bc),stone:rgb(0x9d9788),door:teal,slate:rgb(0x424d58),trim:cream,accent:safety)
        guard let shell=library["watchhouse",min(lod,2)] else {return}
        mesh.drawModel(shell,origin,tint)
        mesh.t=origin
        mesh.box(V3(0,5.015,6.142),V3(4.06,0.75,0.26),navy,.paint)
        if medium {mesh.label("SOUND  WATCH",V3(0,5.015,6.28),V2(3.94,0.64),0xffe89f,0x173b53)}
        mesh.box(V3(0,-0.157,7.19),V3(12.42,0.286,2.51),rgb(0x92958a),.paving)
        if !medium {mesh.t = .identity;return}
        if let desk=library["listening_post",min(1,lod)] {
            mesh.drawModel(desk,Basis(v3(SoundWatch.cabinet,SoundWatch.level),pi),ArtPaint())
        }
        // Hand-laid slipway and old launch tracks, following the rising
        // ground all the way from the last iron rail to the boathouse.
        var prev:[V3]?
        for n in 0...20 {
            let z:Float=8.393+Float(n)*2
            let row:[V3]=[Float(-2.55),-0.83,0.83,2.55].map{x in
                let p=xz(origin.at(V3(x,0,z)))
                return v3(p,atlas.groundMesh(p,4)+0.044)
            }
            if let before=prev {
                for i in 0..<3 {
                    let gravel=rgb(i==1 ? 0x8a9085:n%2==0 ? 0xaaa79c:0xb8b4a4)
                    mesh.quad(before[i],row[i],row[i+1],before[i+1],gravel,.gravel)
                }
                for i in [1,2] {mesh.segment(before[i],row[i],0.098,navy,.metal,0.048)}
            }
            prev=row
        }
        // A keeper's stores, away from the entrance and desk.
        for s:Float in [-1,1] {
            let x=3.795*s
            for i in 0...3 {
                let z=Float(i)*2-4
                mesh.box(V3(x,1.13,z),V3(0.654,2.26,0.092),navy,.metal)
            }
            for n in 0...3 {
                let y=0.21+Float(n)*0.682
                mesh.box(V3(x,y,-1),V3(0.67,0.092,6.16),rgb(0xb88b5b),.matte)
                for i in 0...6 where (i+n)%5 != 0 && detail {
                    let z=Float(i)*0.8-3.53
                    if (n+i+Int(s))%4==0 {
                        mesh.cylinder(V3(x,y+0.293,z),0.178,0.484,safety,8,.paint)
                        mesh.cylinder(V3(x,y+0.523,z),0.158,0.058,navy,8,.metal)
                    } else {
                        let label=V3(x-s*0.281,y+0.304,z)
                        mesh.box(V3(x,y+0.263,z),V3(0.54,0.428,0.66),i%2==0 ? teal:rgb(0x8a7754),.paint)
                        mesh.box(label,V3(0.044,0.14,0.276),cream,.paint)
                        mesh.box(V3(x,y+0.46,z),V3(0.581,0.062,0.694),navy,.paint)
                    }
                }
            }
            // Keep the ramp clear and illuminate both sides of the doorway.
            let light=origin.at(V3(2.72*s,3.78,6.19))
            mesh.lamps.append(light)
            mesh.box(V3(2.72*s,3.79,6.21),V3(0.327,0.169,0.094),rgb(0xffcd78),.glow)
            mesh.box(V3(s*2.59,0.012,2.85),V3(0.082,0.018,5.86),rgb(0xd2b247),.mark)
        }
        mesh.lamps.append(origin.at(V3(0,3.38,-1.24)))
        mesh.t = .identity
    }
}

extension Run {
    var vesselPose:Basis {
        let planing=ease(1,12,abs(speed))
        let turn=(helm?.turn ?? 0)*planing
        return SeaPose(pos,yaw,clock,wet,speed>0 ? planing:0,turn).root
    }
}
extension Mesh {
    func pilotLaunch(_ s:Run,_ panes:Mesh?) {
        let craft=s.vesselPose
        launch(craft,s.steer,s.launchTint,0,panes)
        let deck=craft.moved(V3(0,0.338,-0.53))
        human(deck.p,s.yaw,0,0,0,1,hero:true,time:s.clock,deck:deck,glance:s.steer*0.21,helm:s.steer)
        t = .identity
    }
}
extension Camera {
    func launchView(_ g:Game,_ s:Run)->Viewpoint {
        let root=s.vesselPose
        if cam==2 && !back {
            let eye=root.at(V3(0,1.956,-0.275))
            let ahead=dir(s.yaw+clamp(orbit,-1.25,1.25))
            let vector=v3(ahead,clamp(lift,-0.4,0.5)-0.128+root.z.y*0.52)
            return Viewpoint(eye:eye,target:eye+vector*8,fov:1.17,bank:root.x.y*0.63)
        }
        let f=dir(yaw+orbit+(back ? pi:0))
        let extra=clamp(lift,-0.25,0.89)
        let speed=ease(2,21,abs(s.speed))
        let range:Float=(cam==1 ? 14.91:9.75)+speed*1.31
        let high:Float=cam==1 ? 7.85:3.87
        let origin=v3(s.pos,1.93)
        var eye=v3(s.pos-f*(range*cos(extra)),max(1.11,high+sin(extra)*range-speed*0.36))
        for i in 1...17 {
            let k=Float(i)/17,point=lerp(origin,eye,k)
            let p=xz(point)
            if g.world.terrain(p)>point.y-0.48 || g.world.linkspans.contains(where:{link in
                let q=link.coordinates(p)
                return abs(q.y)<18.8 && abs(q.x)<5.97 && point.y<11.7
            }) {
                eye=lerp(origin,eye,max(0.24,k-0.08));break
            }
        }
        let target=v3(s.pos+f*(cam==1 ? 5.8:4.95),1.28)
        let bank=root.x.y*0.24
        return Viewpoint(eye:eye,target:target,fov:0.96+speed*0.09,bank:bank)
    }
}

extension TileBuilder {
    func garden(_ library:ArtLibrary) {
        let bank=rgb(0x9f9989),pale=rgb(0xbbb39f),ink=rgb(0x263e45)
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        let yard=SoundWatch.centre
        var rng=RNG(42008)
        func plant(_ id:String,_ p:V2,_ scale:Float,_ turn:Float,_ lift:Float=0) {
            let far=id=="cordyline" ? 2:1
            if let m=library[id,min(lod,far)] {
                let root=Basis(v3(p,atlas.groundMesh(p,pitch)+lift),turn)
                mesh.drawModel(m,root.scaled(V3(repeating:scale)),ArtPaint())
            }
        }
        for p in SoundWatch.grove {plant("cordyline",p,rng.range(0.74,1.33),rng.range(-0.83,0.52))}
        guard medium else {return}
        mesh.t = .identity
        func point(_ p:V2,_ h:Float)->V3 {v3(p,atlas.groundMesh(p,pitch)+h)}
        for s:Float in [-1,1] {
            for k in 0...15 {
                let start=yard+V2(3.52*s,-9.26-Float(k)*2.26)
                let end=start-V2(0,2.26)
                if k==5 || k==12 {continue}
                mesh.segment(point(start,0.047),point(end,0.047),0.411,bank,.stone,0.56)
                mesh.segment(point(start,0.322),point(end,0.322),0.451,pale,.stone,0.076)
                if k%5==0 {
                    let a=point(start,0.38)
                    mesh.segment(a,a+up*0.296,0.195,ink,.paint)
                    mesh.segment(a+up*0.22,a+up*0.265,0.22,rgb(0xffd182),.glow)
                }
                for j in 0..<3 {
                    let p=lerp(start,end,Float(j)/3)+V2(rng.range(0.59,1.16)*s,0)
                    plant(j==2 && k%2==0 ? "harakeke":"agapanthus",p,rng.range(0.74,1.32),rng.range(-0.83,0.64))
                }
                for _ in 0..<2 {
                    let p=start+V2(rng.range(1.7,5.8)*s,-rng.range(0.1,2.21))
                    plant("harakeke",p,rng.range(0.86,1.64),rng.range(-0.81,0.71))
                }
            }
            for _ in 0..<10 {
                let p=yard+V2(rng.range(5.4,8.71)*s,rng.range(-8,6))
                plant(rng.chance(0.43) ? "harakeke":"agapanthus",p,rng.range(0.67,1.24),rng.range(-1,0.52))
            }
        }
    }
}
extension Mesh {
    func listeningPost(_ s:Run,_ eye:V2) {
        guard distance_squared(eye,SoundWatch.cabinet)<sq(24) && !s.atScope else {return}
        // The idle display glows through the front gates from the ramp.
        t=Basis(v3(SoundWatch.cabinet,SoundWatch.level),pi)
        let live=s.sounds != nil
        func signal(_ i:Int)->V3 {
            let u=Float(i)/52
            let phase=u*3.1+0.39*s.clock
            let envelope=live ? Float(0.137):0.028
            let v=sin(phase*tau)*envelope+0.011*sin(phase*tau*2.7)
            return V3((u-0.5)*0.889,1.407+v,0.287)
        }
        for i in 0..<52 {beam(signal(i),signal(i+1),0.009,rgb(live ? 0x6ee2a1:0x478368),.glow)}
        t = .identity
    }
}
