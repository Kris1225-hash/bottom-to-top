import Foundation
import simd

extension Canvas {
    // Read the same oscillating cleat and lateral load the freight model
    // uses. The cue changes shape as well as colour on the target.
    func flowerGauge(_ g:Game,_ ui:Panels,_ crate:FlowerBox,_ health:Float) {
        let wait=g.securingFlowers
        let strained=crate.stress>0.71
        let ink=0x102831
        let strong=health<35 ? coral:health<67 ? lemon:mint
        let x:Float=1204,y:Float=g.state.law.level>0 ? 195:102
        panel(x,y,358,wait ? 130:96,11,tar,0.92)
        let p=V2(x+32,y+26)
        for i in 0..<6 {
            disc(p+dir(Float(i)*pi/3)*8.25,5.34,parchment,1,8)
        }
        disc(p,6.1,0xd89536,1,9);disc(p-V2(1.2,1.3),3.8,lemon,1,8)
        text(crate.east ? "PELISTRY":"TELEGRAPH",x+57,y+18,14.5,parchment,.black,.left,1,0.92,0,140)
        text("\(Int(health.rounded()))% FRESH",x+339,y+18,14,strong,.mono,.right)
        let left=x+19,right=x+339
        box(left,y+49,320,4,0x445962)
        box(left,y+49,320*sat(health/100),4,strong)
        if wait {
            let inside=crate.green
            let success=inside ? mint:lemon
            let warning=crate.jam>0.12
            let tint=warning ? coral:success
            let keyName=ui.hint("E","A")
            let w=key(keyName,left,y+61,tint,23)
            let instruction=warning ? "Slipped • let it reset":inside ? "Pull the strap now":"Catch the green band"
            text(instruction,left+w+12,y+67,14.1,parchment,.bold,.left,1,0,0,193)
            text("\(crate.straps)/2",right,y+67,14,tint,.mono,.right)
            let band=left+320*crate.line,half=320*crate.width
            let hair=left+320*crate.cursor
            panel(left,y+99,320,10,5,0x39525b)
            panel(band-half,y+96,2*half,16,4,mint,inside ? 1:0.67)
            line(V2(band-half,y+92),V2(band-half,y+115),2,mint)
            line(V2(band+half,y+92),V2(band+half,y+115),2,mint)
            panel(hair-5,y+92,10,24,3,ink)
            panel(hair-2,y+94,4,20,2,parchment)
        } else {
            let status = !crate.travelling ? "Carry level  /  keep both hands free" :
                !crate.secure ? "Stop to tie down the crate" :
                strained ? "Ease off  /  crushing flowers":"Both straps secure"
            let tint = !crate.travelling ? parchment:!crate.secure || strained ? coral:mint
            text(status,left,y+66,14.4,tint,.bold,.left,1,0,0,244)
            if crate.travelling {
                let center=V2(right-40,y+73)
                line(center-V2(38,0),center+V2(38,0),5,0x456068)
                line(center-V2(16,0),center+V2(16,0),6,0x419480)
                let d=simd_clamp(crate.lean,V2(repeating:-1.55),V2(repeating:1.55))
                disc(center+d*V2(24,7),4.8,tint)
            }
        }
    }
}

extension Mesh {
    func flowerCrate(_ root:Basis,_ box:FlowerBox,_ far:Bool=false) {
        guard let tray=ArtLibrary.shared?["paperwhites",far ? 1:0] else {return}
        let palette=ArtPaint(paint:rgb(box.east ? 0x327475:0x445d88),door:rgb(0x407056),trim:rgb(0xffedce),accent:rgb(box.east ? 0xe57f34:0xffbb29))
        drawModel(tray,root,palette)
        if !far {
            t=root
            for back in [true,false] {
                label(box.east ? "PEL  /  ISC":"TEL  /  ISC",V3(0,0.11,back ? -0.219:0.219),V2(0.277,0.062),0x253438,0xebe5ce,back:back)
            }
        }
    }
    func flowerRack(_ base:Basis,_ vehicle:Vehicle,_ box:FlowerBox,_ input:V2){
        let high:[Float]=[1.523,1.243,2.418,1.467,1.55,1.396,1.438,3.20,3.078,1.419]
        let rear:[Float]=[-0.41,-0.449,-1.05,-0.313,-0.72,-0.682,-0.52,-1.59,-0.06,-0.827]
        let rig=Chassis(base,input,0,0).shell
        let rail=rig.moved(V3(0,high[vehicle.rawValue],rear[vehicle.rawValue]))
        let rubber=rgb(0x16232a),steel=rgb(0x8c9b98)
        t=rail
        for sign:Float in [-1,1] {
            let p=V3(0,0.069,sign*0.175)
            self.box(p,V3(1.08,0.048,0.049),steel,.metal)
            for side:Float in [-1,1] {
                self.box(p+V3(side*0.484,-0.093,0),V3(0.095,0.213,0.081),rubber,.rubber)
            }
        }
        self.box(V3(0,0.098,0),V3(0.84,0.034,0.537),rubber,.rubber)
        let sway=simd_clamp(box.lean,V2(repeating:-1.42),V2(repeating:1.42))
        let crate=rail.moved(V3(-sway.x*0.041,0.124,-sway.y*0.022),0,sway.y*0.09,sway.x*0.118)
        flowerCrate(crate,box)
        t = .identity
        for k in 0..<2 {
            let x:Float=k==0 ? -0.252:0.252
            let tied=box.straps>k
            let c=tied ? rgb(0xe9762d):rubber
            for z:Float in [-1,1] {
                let bottom=rail.at(V3(x,0.091,z*0.271))
                let top=crate.at(V3(x,0.226,z*0.216))
                if tied {
                    segment(bottom,top,0.029,c,.rubber)
                } else {
                    segment(bottom,rail.at(V3(x,0.072,z*0.339)),0.037,c,.rubber)
                }
                self.box(bottom,V3(0.067,0.072,0.036),steel,.metal)
            }
            if tied {segment(crate.at(V3(x,0.226,-0.216)),crate.at(V3(x,0.226,0.216)),0.032,c,.rubber)}
        }
    }
}

extension Lot {
    var nursery:Bool {sign=="HALANGY FLOWERS" || sign=="PELISTRY NURSERY"}
}
extension Mesh {
    @discardableResult func flowerFarm(_ lot:Lot,_ base:Basis)->Bool {
        guard lot.nursery,let model=ArtLibrary.shared?["glasshouse",lod] else {return false}
        let east=lot.sign=="PELISTRY NURSERY"
        let paint=ArtPaint(paint:rgb(0x275b59),stone:rgb(0x998779),door:rgb(east ? 0x398575:0x225969),
                           trim:rgb(0xe1e4d6),accent:rgb(0xfeba34))
        let at=base.moved(up*0.064)
        drawModel(model,at,paint)
        if lod==0 {
            t=at
            // Mount the enamel sign on the outer edge of the hood.
            box(V3(-5.85,1.979,4.91),V3(2.67,0.392,0.102),rgb(0x244f4a),.paint)
            label(east ? "PELISTRY":"HALANGY",V3(-5.85,1.979,4.985),V2(1.91,0.268),0xf5f3d6,0)
        }
        return true
    }

    func islandMarket(_ g:Game,_ eye:V2) {
        guard Scilly.owns(eye) else {return}
        let colour=rgb(0x1e4647)
        for site in g.catalog.growers where distance_squared(eye,site.p)<sq(97) {
            let pos=site.till
            let root=Basis(v3(pos,g.catalog.contactY(pos)),site.yaw)
            let dist=distance(eye,pos)
            let east=site.id=="scilly/B"
            let air=site.id=="scilly/end"
            let floor=rgb(0x966f4e)
            t=root
            for i:Float in [-1,1] {
                for j:Float in [-1,1] {
                    box(V3(i*0.882,0.383,j*0.282),V3(0.084,1.014,0.084),colour)
                }
            }
            box(V3(0,0.88,0),V3(2.08,0.089,0.76),floor)
            box(V3(0,0.59,0.309),V3(1.764,0.467,0.072),colour)
            let title=air ? "AIR  FREIGHT":site.type == .job ? "MAZ  /  ORDERS":east ? "PELISTRY":"TELEGRAPH"
            label(title,V3(0,0.597,0.36),V2(1.609,0.181),0xffefc2,0)
            let paper=rgb(0xede3c4)
            box(V3(0.592,0.986,-0.02),V3(0.306,0.128,0.327),colour)
            box(V3(0.592,1.148,-0.088),V3(0.208,0.224,0.19),rgb(0x253233))
            box(V3(0.592,1.17,0.011),V3(0.15,0.079,0.021),rgb(0x99f7a0),.screen)
            for i in 0...4 {
                box(V3(0.346,0.95,0.12-Float(i)*0.049),V3(0.06,0.04,0.021),paper)
            }
            if !air && (site.type == .job || g.visible.job?.flowers==nil || g.visible.job?.flowers?.east != east) {
                flowerCrate(root.moved(V3(-0.36,0.925,0),0.095),FlowerBox(east:east),dist>12)
            } else {
                t=root
                box(V3(-0.364,0.94,0),V3(0.798,0.03,0.493),rgb(0x4b554b))
                box(V3(-0.364,0.959,0),V3(0.742,0.011,0.437),rgb(0xb3bab4),.metal)
            }
            let p=xz(root.at(V3(0.475,0,-0.728)))
            human(v3(p,g.catalog.contactY(p)),site.yaw+0.143,0,0,air ? 3:east ? 2:site.type == .job ? 1:4,
                  1,detail:dist<18,time:g.state.clock,glance:0.13*sin(2.2*g.state.clock))
        }
        t = .identity
    }
}

extension TileBuilder {
    func islandSales() {
        let m=mesh
        for order in atlas.growers where order.cargoOffice && Tile(order.till)==tile {
            guard let model=ArtLibrary.shared?["cargo_hatch",lod] else {continue}
            let at=Basis(v3(order.till,atlas.contactY(order.till)),order.yaw)
            let airport=order.id=="scilly/end"
            let palette=ArtPaint(paint:rgb(airport ? 0xe6ddc5:0x6c9d88),stone:rgb(0x917c6f),
                                 door:rgb(airport ? 0x204b67:0xe58242),slate:rgb(0x3d484f),
                                 trim:rgb(airport ? 0x174556:0xf4ecd5),accent:rgb(0xf6b633))
            m.drawModel(model,at,palette)
            if medium {
                m.t=at
                m.label(airport ? "ISLAND   AIR   FREIGHT":"MAZ   /   FLOWER   ORDERS",V3(0,2.77,0.068),V2(2.99,0.351),0xffecce,0x1e3b46)
                m.t = .identity
                m.airCart(Basis(v3(order.cart,atlas.contactY(order.cart)),order.yaw-0.13),airport,detail)
            }
        }
    }
}

extension Mesh {
    func airCart(_ root:Basis,_ cargo:Bool,_ near:Bool) {
        let tyre=rgb(0x1c252a),trim=rgb(0x2f535d),deck=rgb(0xa9936d)
        let yellow=rgb(cargo ? 0xe9952f:0x28665f)
        t=root
        box(V3(0,0.343,0),V3(1.488,0.14,0.815),yellow,.paint)
        box(V3(0,0.426,0),V3(1.416,0.046,0.782),deck)
        for k:Float in [-1,1] {
            for j:Float in [-1,1] {
                let p=V3(j*0.551,0.165,0.331*k)
                t=root.moved(p,k*pi/2)
                axle(.zero,0.168,0.102,tyre,near ? 10:5,.rubber)
                if near {
                    axle(.zero,0.097,0.119,trim,9,.metal)
                    axle(.zero,0.04,0.137,yellow,8)
                }
            }
            t=root
            box(V3(-0.72,0.746,k*0.363),V3(0.041,0.857,0.041),trim,.metal)
        }
        box(V3(-0.72,1.152,0),V3(0.051,0.051,0.76),tyre,.rubber)
        box(V3(-0.72,0.787,0),V3(0.036,0.046,0.729),trim,.metal)
        if cargo {
            for i in 0...3 {
                let j=Float(i%2),k=Float(i/2)
                let p=V3(-0.343+0.683*j,0.589+0.284*k,0)
                t=root.moved(p)
                let c=rgb(i==3 ? 0xdabc8b:0xb6905f)
                box(.zero,V3(0.623,0.281,0.677),c)
                if near {
                    box(.zero,V3(0.062,0.285,0.681),c*1.19)
                    box(V3(0.161,0.018,0.343),V3(0.195,0.114,0.011),rgb(0xeae8d1))
                    label("ISC",V3(0.161,0.018,0.354),V2(0.128,0.067),0x152632,0)
                }
            }
        } else {
            for i in 0...1 {
                let p=V3(-0.327+Float(i)*0.685,0.452,0)
                flowerCrate(root.moved(p),FlowerBox(east:i==1),true)
            }
        }
        t = .identity
    }
}
