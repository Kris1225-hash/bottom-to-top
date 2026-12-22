import Foundation
import simd

extension TileBuilder {
    func miltonStreetScenery() {
        if let part=atlas.miltonBoulevards.tiles[tile] {miltonScenery(part,lamps:!separatesMiltonPoles)}
    }

    func mooringGardenScenery() {
        guard let part=atlas.mooringGardens.tiles[tile] else {return}
        miltonScenery(part)
        for prop in part.mooring {mesh.mooringGardenProp(prop,lod)}
    }

    private func miltonScenery(_ part:MiltonPlotTile,lamps:Bool=true) {
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        let art=MiltonStreetArt(mesh:mesh,atlas:atlas,lod:lod,pitch:pitch)
        for patch in part.patches {art.paving(patch)}
        for plant in part.plants {art.plant(plant)}
        if lamps {mesh.boulevardPoles(part.lamps,atlas:atlas,tile:tile,lod:lod)}
    }
    /// The same physical top used by the road contact query. Ordinary
    /// footway stays in TileBuilder when this road has no authored drop.
    func miltonKerbWalk(_ road:Road,_ a:RoadSample,_ b:RoadSample,_ side:Float,
                        _ roadLift:Float,_ foot:V3,_ curb:V3)->Bool {
        guard let profile=MiltonKerbs.profile(road,a,b) else {return false}
        let edge=road.style.width*0.5*side
        let r0=right(a.f),r1=right(b.f)
        for (s,t) in zip(profile,profile.dropFirst()) {
            let x=lerp(a.p,b.p,s),y=lerp(a.p,b.p,t)
            let f=lerp(r0,r1,s),g=lerp(r0,r1,t)
            let k0=MiltonKerbs.scale(road,x),k1=MiltonKerbs.scale(road,y)
            func walkStrip(_ end:Float,_ rise:Float,_ tint:V3,_ mat:Paint) {
                mesh.quad(w.asphalt(x+f*edge,roadLift+rise*k0),w.asphalt(y+g*edge,roadLift+rise*k1),
                          w.asphalt(y+g*end,roadLift+rise*k1),w.asphalt(x+f*end,roadLift+rise*k0),
                          tint,mat,normal:up)
            }
            walkStrip(edge+side*2.62,0.072,foot,.paving)
            walkStrip(edge+side*0.21,0.102,curb,.stone)
            let p=w.asphalt(x+f*edge,roadLift-0.076),q=w.asphalt(y+g*edge,roadLift-0.076)
            mesh.quad(p,q,q+up*(0.076+0.102*k1),p+up*(0.076+0.102*k0),curb,.stone)
        }
        return true
    }

}

private struct MiltonStreetArt {
    let mesh:Mesh
    let atlas:Catalog
    let lod:Int
    let pitch:Float

    func level(_ p:V2,_ style:MiltonSurface)->Float {
        let ground=max(atlas.groundMesh(p,pitch),atlas.contactBeforeMilton(p))
        return ground+style.raised
    }

    func paving(_ part:MiltonPatch) {
        let style=part.surface
        if lod>=2 && style == .tactile {return}
        let paint:Paint
        switch style {
        case .lawn:paint = .field
        case .beds:paint = .gravel
        default:paint = .paving
        }
        let ideal:Float=lod==0 ? 4:lod==1 ? 8:16
        let cell=min(ideal,pitch)
        let faces=part.triangles(step:cell,sample:{level($0,style)})
        let grain:Float=style == .brick ? 0.021:0.016
        let bass=rgb(part.tint)
        func tint(_ p:V3)->V3 {
            let speck=sin(dot(xz(p),V2(0.78,0.51))+Float(part.seed&15))*grain
            return bass*(0.997+speck)
        }
        for f in faces {mesh.facet(f.a,f.b,f.c,tint(f.a),tint(f.b),tint(f.c),paint)}
        if part.surface == .tactile && lod==0 {tactile(part)}
        if part.detail==2 && lod<2 {
            if style.walks {framing(part)} else {bedEdge(part)}
        }
    }

    private func line(_ a:V2,_ b:V2,_ offset:Float,_ width:Float,_ style:MiltonSurface,_ tint:V3,
                      _ material:Paint) {
        let across=right(unit(b-a))*(width*0.5)
        let x=v3(a-across,level(a-across,style)+offset),y=v3(b-across,level(b-across,style)+offset)
        let z=v3(b+across,level(b+across,style)+offset),w=v3(a+across,level(a+across,style)+offset)
        mesh.quad(x,y,z,w,tint,material,normal:up)
    }

    private func framing(_ p:MiltonPatch) {
        guard lod==0 else {return}
        for i in p.rim.indices {
            let a=p.rim[i],b=p.rim[(i+1)%p.rim.count]
            if distance(a,b)<1.2 {continue}
            let inside=(p.low+p.high)*0.5
            let tip=unit(inside-(a+b)*0.5)
            let aa=a+tip*0.255,bb=b+tip*0.255
            let f=unit(bb-aa)
            let count=max(1,Int(ceil(distance(aa,bb)/4.31)))
            for j in 0..<count {
                let x=lerp(aa,bb,Float(j)/Float(count))+f*0.057
                let y=lerp(aa,bb,Float(j+1)/Float(count))-f*0.057
                if distance(x,y)<0.28 {continue}
                line(x,y,0.011,0.112,p.surface,rgb(0x777a74),.stone)
            }
        }
    }

    private func bedEdge(_ p:MiltonPatch) {
        guard p.surface == .beds else {return}
        let grout=rgb(0x8f8679)
        for i in p.rim.indices {
            let a=p.rim[i],b=p.rim[(i+1)%p.rim.count]
            let count=max(1,Int(ceil(distance(a,b)/3.1)))
            let centre=(p.low+p.high)*0.5
            let inner=unit(centre-(a+b)*0.5)*0.102
            for j in 0..<count {
                let x=lerp(a,b,Float(j)/Float(count))+inner
                let y=lerp(a,b,Float(j+1)/Float(count))+inner
                if distance(x,y)<0.12 {continue}
                line(x,y,0.006,0.146,p.surface,grout,.stone)
            }
        }
    }

    private func tactile(_ p:MiltonPatch) {
        let v=p.rim
        guard v.count==4 else {return}
        let colour=rgb(0xd6b888)
        for i in 0..<3 {for j in 0..<7 {
            let a=lerp(v[0],v[1],(Float(i)+0.5)/3)
            let b=lerp(v[3],v[2],(Float(i)+0.5)/3)
            let q=lerp(a,b,(Float(j)+0.5)/7),y=level(q,.tactile)+0.009
            let a0=V3(q.x-0.026,y-0.004,q.y-0.026),b0=V3(q.x+0.026,y-0.004,q.y-0.026)
            let c0=V3(q.x+0.026,y-0.004,q.y+0.026),d0=V3(q.x-0.026,y-0.004,q.y+0.026)
            let point=v3(q,y+0.009)
            mesh.tri(a0,point,b0,colour,.stone);mesh.tri(b0,point,c0,colour,.stone)
            mesh.tri(c0,point,d0,colour,.stone);mesh.tri(d0,point,a0,colour,.stone)
        }}
    }

    func plant(_ plant:MiltonPlant) {
        let saved=mesh.t
        defer {mesh.t=saved}
        let y=max(atlas.groundMesh(plant.p,pitch),atlas.contactY(plant.p))
        mesh.t=Basis(v3(plant.p,y),plant.yaw)
        var dice=RNG(plant.seed)
        if plant.tree {tree(plant,&dice);return}
        if lod>=2 {return}
        if plant.kind == .hedge {hedge(plant,&dice);return}
        grass(plant,&dice)
    }

    private func grass(_ plant:MiltonPlant,_ dice:inout RNG) {
        let olive=rgb(0x777e4b),yellow=rgb(0xa39e59)
        let n=lod==0 ? 16:8,breadth=plant.breadth
        for i in 0..<n {
            let turn=dice.range(0,tau),f=dir(turn),x=right(f)
            let p=f*dice.range(0.07,breadth*0.57)
            let h=plant.height*dice.range(0.42,1.08)
            let lean=f*h*dice.range(0.38,0.86),w=dice.range(0.016,0.038)
            let a=mesh.t.at(v3(p+x*w,0.004)),b=mesh.t.at(v3(p-x*w,0.005))
            let c=mesh.t.at(v3(p+lean,h)),d=mesh.t.at(v3(p+lean*0.39,h*0.66))
            let tone=lerp(olive,yellow,dice.f())
            mesh.tri(a,b,d,tone*0.82,.leaf)
            mesh.tri(a,d,c,tone,.leaf)
            if lod==0 && i%7==0 {
                let u=mesh.t.at(v3(p+lean*0.88,h*1.08))
                let v=mesh.t.at(v3(p+lean*0.92+x*0.023,h*0.97))
                mesh.tri(c,u,v,rgb(0xaaa36c),.leaf)
            }
        }
    }

    private func hedge(_ plant:MiltonPlant,_ dice:inout RNG) {
        let h=plant.height,w=plant.breadth
        let stem=rgb(0x385740),leaf=rgb(0x59704a)
        let lobes=lod==0 ? 7:4
        for i in 0..<lobes {
            let u=Float(i)/Float(lobes-1)
            let x=(u-0.5)*w*0.89
            let p=V3(x,h*dice.range(0.44,0.58),dice.range(-0.071,0.071))
            let spread=w*dice.range(0.165,0.208)
            let colour=lerp(stem,leaf,dice.range(0.3,0.98))
            mesh.crown(p,V3(spread,h*dice.range(0.406,0.51),h*dice.range(0.63,0.91)),
                       colour,lod==0 ? 7:5,.leaf)
        }
    }

    private func tree(_ plant:MiltonPlant,_ dice:inout RNG) {
        let h=plant.height,w=plant.breadth
        let lime=plant.kind == .lime || plant.kind == .copperBeech
        let birch=plant.kind == .birch || plant.kind == .goldBirch
        let bark=rgb(birch ? 0xc7bba5:lime ? 0x615441:0x685141)
        let leaf:(Int,Int)
        switch plant.kind {
        case .goldBirch:leaf=(0x746348,0xc4a45e)
        case .copperBeech:leaf=(0x774937,0xc3874d)
        case .redRowan:leaf=(0x743f36,0xc68550)
        default:leaf=(lime ? 0x3f623e:birch ? 0x567149:0x3f624d,
                      lime ? 0x8a9856:birch ? 0xa0ad6a:0x768b55)
        }
        let deep=rgb(leaf.0),sun=rgb(leaf.1)
        let stemTop=h*(birch ? 0.77:0.66)
        let trunk=plant.trunk
        let sections=lod==0 ? 7:lod==1 ? 6:4
        mesh.cylinder(V3(0,stemTop*0.50-0.018,0),trunk,stemTop+0.036,bark,sections,.bark,top:trunk*0.32,cap:lod<2)
        // Lime has a broader crown. The silver birches have finer,
        // offset forks with actual light bark showing below the leaves.
        let spread:Float=birch ? 0.40:lime ? 0.49:0.46
        let isAutumn=plant.kind == .goldBirch || plant.kind == .copperBeech || plant.kind == .redRowan
        let n=isAutumn ? (birch ? 8:7):(birch ? 9:8)
        let stride=lod==0 ? 1:lod==1 ? 3:5
        for i in 0..<n {
            let u=Float(i)/Float(n)
            let a=u*tau*1.73+dice.range(-0.15,0.15),shaft=dir(a)
            let p=shaft*w*spread*dice.range(0.49,0.97)
            let y=mix(birch ? 0.61:0.57,0.92,u)*h+dice.range(-0.083,0.083)*h
            let radius=w*dice.range(0.23,0.37)
            let colour=lerp(deep,sun,ease(0.2,1.14,u+dice.f()*0.26))
            let depth=dice.range(0.71,1.12),yRadius=h*dice.range(0.117,0.185)
            guard i%stride==0 else {continue}
            if lod<2 && i%3==0 {
                let branch=mesh.t.at(v3(p*0.74,y-0.19))
                let origin=mesh.t.at(V3(0,max(h*0.37,y*0.82-0.78),0))
                mesh.segment(origin,branch,(birch ? 0.072:0.107)*(1-u*0.28),bark,.bark)
            }
            mesh.crown(v3(p,y),V3(radius,yRadius,radius*depth),
                       colour,lod<2 ? 6:5,.leaf)
        }
        let top=v3(V2(0.15,-0.18),h*0.92)
        mesh.crown(top,V3(w*(lod<2 ? 0.296:0.391),h*(lod<2 ? 0.113:0.20),w*(lod<2 ? 0.272:0.377)),
                   lerp(deep,sun,0.68),6,.leaf)
        if lod==0 {
            if birch {
                for k in 0..<5 {
                    let y=h*(0.123+Float(k)*0.083),a=dice.range(-pi,pi)
                    let local=mesh.t.moved(V3(0,y,0),a)
                    let radius=mix(trunk,trunk*0.32,y/stemTop)
                    let d:Float=0.056
                    mesh.quad(local.at(V3(-d,-0.026,radius*0.983)),local.at(V3(-d,0.043,radius*0.982)),
                              local.at(V3(d,0.011,radius*0.989)),local.at(V3(d,-0.058,radius*0.99)),
                              rgb(0x5a524b),.bark)
                }
            }
            if !birch && !lime {
                for i in 0..<5 {
                    let p=dir(Float(i)*1.57)*w*dice.range(0.24,0.53)
                    mesh.crown(v3(p,h*dice.range(0.55,0.69)),V3(0.092,0.135,0.091),
                               rgb(0x95724e),5,.leaf)
                }
            }
        }
    }

}

extension Mesh {
    func boulevardPoles(_ poles:[MiltonLamp],atlas:Catalog,tile:Tile,lod:Int,run:Run?=nil) {
        let pitch=Float(4 << atlas.terrainLOD(tile,lod))
        for lamp in poles {
            let groundPitch:Float=run?.roadLampFalls?[lamp.poleID] != nil ? 4:pitch
            let base=max(atlas.groundMesh(lamp.p,groundPitch),atlas.contactY(lamp.p))
            boulevardPole(lamp,base,lod,run)
        }
    }

    func boulevardPole(_ lamp:MiltonLamp,_ base:Float,_ lod:Int,_ run:Run?=nil) {
        let saved=t
        defer {t=saved}
        let upright=Basis(v3(lamp.p,base),lamp.yaw)
        t=upright
        let fall=run?.roadLampFalls?[lamp.poleID]
        let dark=fall != nil
        if let fall,let run {
            let hinge=fall.pose(lamp,base,run.clock)
            t=Basis(p:hinge.at(.zero),x:hinge.turn.act(upright.x),
                    y:hinge.turn.act(upright.y),z:hinge.turn.act(upright.z))
        }
        let h=lamp.height
        let sodium=lamp.kind == .sodium
        let frame=rgb(sodium ? 0x576259:0x3b4e51)
        let shaft:Float=sodium ? 0.088:0.071
        cylinder(V3(0,h*0.5,0),shaft,h,frame,lod==0 ? 8:6,.metal,top:shaft*0.54,cap:false)
        if lod==0 {
            cylinder(V3(0,0.259,0),shaft*1.47,0.485,frame,8,.metal,top:shaft*1.15,cap:true)
            box(V3(0,0.48,shaft+0.009),V3(0.086,0.19,0.022),rgb(0x545f57),.metal)
        }
        if sodium {
            beam(V3(0,h-0.31,0),V3(0,h+0.024,0.57),0.082,frame,.metal,0.066)
            box(V3(0,h+0.015,0.60),V3(0.271,0.177,0.554),frame,.metal)
            box(V3(0,h-0.071,0.617),V3(0.198,0.065,0.442),rgb(dark ? 0x716044:0xffbd65),dark ? .metal:.lamp)
            if lod<2 && !dark {lamps.append(t.at(V3(0,h-0.163,0.622)))}
        } else {
            beam(V3(0,h-0.04,0),V3(0,h+0.012,0.63),0.062,frame,.metal,0.068)
            box(V3(0,h+0.015,0.63),V3(0.374,0.121,0.693),frame,.metal)
            box(V3(0,h-0.054,0.66),V3(0.306,0.024,0.571),rgb(dark ? 0x5d6868:0xd5e9eb),dark ? .metal:.lamp)
            if lod<2 && !dark {lamps.append(t.at(V3(0,h-0.154,0.659)))}
        }
    }
}
