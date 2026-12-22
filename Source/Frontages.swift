import Foundation
import simd

extension Frontage {
    func colours(_ lot:Lot,_ bay:Int)->ArtPaint {
        var dice=RNG(lot.seed &* 233 + 2049 + 83*bay)
        func take(_ colors:[Int])->V3 {rgb(dice.pick(colors))}
        let ink=take([0x173d43,0x16384e,0x0d5955,0x2c4f51,0x355367,0x723d38])
        let light=take([0xf6f0df,0xece5d5,0xe3dbbe,0xfff6e4])
        let slate=take([0x3c4853,0x465865,0x465259,0x3f494b,0x324051])
        let ochre=take([0xc87837,0xa94b32,0x944238,0xd89938])
        var paint=ArtPaint(door:ink,slate:slate,trim:light,accent:ochre,rooms:true)
        switch self {
        case .brick,.forge,.linen:paint.surface = .redBrick
        case .granite,.harbour:paint.surface = .limewash
        case .grit,.closehouse,.closebar,.closeshop:paint.surface = .gritstone
        case .harl,.croft:paint.surface = .harling
        case .island:paint.surface = .flagstone
        case .inn:paint.surface = .limewash
        case .grid:break
        }
        switch self {
        case .granite,.harbour,.inn:
            paint.wall=take([0xbab097,0xb8b2a8,0x9d988a,0xdbd5ba,0xc3ba9e,0x948f86])
            paint.stone=take([0x8a887f,0x8f8d82,0xaaa795,0xb9ad94])
            paint.accent=take([0x387a77,0x924734,0x1a5059,0x24574c,0x264761,0x496773])
            if self == .harbour {
                paint.wall=take([0xd7d2b9,0xb8c9bf,0xd8ba98,0xf0deaf,0xedd9c6,0xe7e4ce,0xa4b4b7])
                if dice.chance(0.3) {paint.door=ochre}
            }
            if self == .inn {
                paint.wall=lot.p.y>4400 && dice.chance(0.54) ? rgb(0xb47655):light
                if lot.sign=="THE LAST STOP" {paint.door=rgb(0x153f3c);paint.accent=rgb(0x194f42)}
            }
        case .brick,.linen,.forge:
            paint.wall=take([0xad6048,0x964932,0xae6041,0x97533d,0xb7724e])
            paint.stone=take([0xd5b385,0xd1ad80,0xc89767])
            paint.accent=take([0x273541,0x46322b,0x604037,0x824638])
            if let works=lot.localWorks {
                switch works {
                case .cutlers:
                    paint.wall=take([0x874839,0xa8614b,0x874332])
                    paint.door=take([0x2b524e,0x38545e,0x52273a])
                case .rolling:
                    paint.wall=take([0x894937,0xa26047,0x9c493c])
                    paint.accent=take([0x3d5b5d,0x455264,0xb06638])
                case .grinders:
                    paint.wall=take([0x9d5846,0x814439,0xa15e44])
                    paint.stone=take([0xd4b786,0xe4c292,0xc3a475])
                    paint.trim=take([0xd8c8a0,0xe4d4ac])
                case .forge:break
                }
            } else if self == .linen {
                paint.wall=take([0xa1503c,0x994433,0xab5135,0x955443])
                paint.trim=rgb(0xf2ecdd)
                paint.door=take([0x1e595a,0x256892,0xad3328,0xd58129,0x171e29])
            } else if self == .brick && dice.chance(0.55) {
                paint.slate=take([0x795446,0x96462e,0x844636,0x784a40])
            }
        case .grit:
            paint.wall=take([0xb19d76,0x958268,0xaa8d68,0x918676,0xb19b7d])
            paint.stone=take([0xccb892,0xc7aa7f,0xb9a983])
            paint.trim=take([0xeee5cd,0xd7caaa,0x493e34])
            paint.accent=ink
        case .closehouse,.closeshop,.closebar:
            let pale=self == .closebar || (self == .closehouse ? dice.chance(0.16):dice.chance(0.76))
            paint.wall=pale ? take([0xc9aa79,0xb19a76,0xc8ac7f,0xb99a70,0xc4b398]):
                                take([0x994634,0xb96045,0x98513a,0xa35c47,0xb66a4d,0x914d37])
            paint.stone=pale ? take([0xe6c99d,0xd7bf99,0xc2ab8a]):take([0xc88063,0xd99272,0xbd7257])
            paint.door=take([0x134841,0x4b2927,0x10454c,0x112d45,0x38243b])
            paint.trim=take([0xf1e5c7,0xe0dbcf,0xdfd1bd,0xf9ecd8])
            paint.accent=take([0x713333,0x2b5a58,0x8f3726,0x263f63,0x6b2543])
            paint.slate=take([0x303644,0x364453,0x414857,0x545359])
        case .croft,.harl:
            paint.wall=take([0xe2dfcf,0xd7d3be,0xc9cbc0,0xddd5bc,0xd5c6b1,0xf4f2e6])
            paint.stone=take([0x929286,0x9d927f,0x827c72])
            paint.door=take([0x294b58,0xa23f2b,0x285550,0x263746])
            paint.accent=ink
        case .island:
            paint.wall=take([0xb5a484,0xa19a84,0xc0afa0,0x817b6d,0xc2b79a,0xe2d6be])
            paint.stone=take([0x917253,0x846f5b,0x948572,0xa98066])
            paint.accent=ink
            paint.slate=take([0x605c52,0x4e5355,0x42474b,0x65655e])
        case .grid:
            paint.wall=take([0xc8be9f,0xaeada6,0xe0d7c5,0xb7b4a8,0xcfc7b9])
            paint.stone=take([0x8d8a7d,0x90887a,0x879497])
            paint.door=ink
            paint.accent=take([0x287880,0x33515b,0x356168,0x8b5234,0x27415b])
        }
        return paint
    }
}
extension Mesh {
    func frontage(_ lot:Lot,_ root:Basis)->Bool {
        guard let kind=lot.frontage,let model=ArtLibrary.shared?[lot.localWorks?.rawValue ?? kind.rawValue,lod] else {return false}
        let plan=StreetPlan(lot,kind)
        if let style=lot.gridShop(plan),drawGridShop(style,lot,root,plan) {return true}
        for bay in 0..<plan.bays {
            var palette=kind.colours(lot,kind == .grid ? 0:bay)
            palette.eaves=plan.height
            for tier in 0..<plan.tiers {
                let (offset,scale)=plan.shape(bay,tier)
                let frame=root.moved(offset)
                drawModel(model,frame.scaled(scale),palette)
                if kind.tenement {
                    if lod<2 {stairDetails(lot,kind,bay,frame,scale)}
                    continue
                }
                if lod<2 && lot.localWorks == .forge,let iron=ArtLibrary.shared?["forgeframes",lod] {
                    drawModel(iron,frame.scaled(scale),palette)
                }
                if lod<2 && kind == .grid && tier==0 && Redway.near(lot.p,31) {
                    gardenLobby(lot,plan,bay,palette)
                }
                if lod<2 && kind == .harbour && !lot.sign.isEmpty && bay==plan.bays/2 {
                    plantBoxes(lot,frame,scale)
                }
                if lod<2 && !lot.sign.isEmpty && bay==plan.bays/2 && tier==0 {
                    if kind == .harbour,let shop=ShopWindow.kind(lot) {
                        display(shop,lot,frame,scale,palette)
                    }
                    t=frame
                    fascia(ShopWindow.title(lot),kind,scale,palette)
                }
            }
        }
        t=root
        return true
    }
    private func flowers(_ seed:Int)->ArtPaint {
        let colour=[0xe8463f,0xde4d77,0xef3034,0xd13066,0xeb4539,0xf88064]
        return ArtPaint(accent:rgb(colour[seed%colour.count]))
    }
    private func plantBoxes(_ lot:Lot,_ frame:Basis,_ scale:V3) {
        guard let book=ArtLibrary.shared else {return}
        let seed=lot.seed
        let trader=ShopWindow.kind(lot)
        // Keep the detailed window boxes on the busiest traders. Small
        // displays hold up at street distance with the coarser planting.
        let boxes=trader == .fruit || seed%5==1 ? lod:1
        if (trader != nil || seed%4==1),let sprouts=book["sillblooms",boxes] {
            let house=frame.scaled(scale)
            for x:Float in [2.25,5.45] {
                if lod==1 {
                    // The middle-distance terrace omits the planter itself.
                    t=house
                    box(V3(x,3.25,6.155),V3(1.24,0.33,0.32),rgb(0x346053),.matte)
                }
                drawModel(sprouts,house.moved(V3(x,3.42,6.24)),flowers(seed))
            }
        }
        if let lift=lot.basketLift,let basket=book["wallbasket",trader != nil ? lod:1] {
            let bolt=frame.moved(V3(7.29*scale.x,lift,6*scale.z-0.007))
            drawModel(basket,bolt,flowers(seed+2))
        }
    }
    func plantTub(_ tub:TownPlanter) {
        let level=tub.seed%3==0 ? 1:lod
        guard let model=ArtLibrary.shared?["townpot",level] else {return}
        drawModel(model,Basis(v3(tub.p,tub.height),tub.yaw+Float(tub.seed%11)*0.55),flowers(tub.seed+1))
        t = .identity
    }
    private func display(_ shop:ShopWindow,_ lot:Lot,_ frame:Basis,_ size:V3,_ paint:ArtPaint) {
        guard let book=ArtLibrary.shared else {return}
        let wall=frame.moved(V3(-5.30*size.x,0,6*size.z))
        let face=wall.scaled(V3(size.x,size.y,1))
        var fittings=paint
        fittings.rooms=false
        fittings.surface=nil
        if shop == .fruit {
            fittings.door=rgb(0x1a5544)
            fittings.accent=rgb([0x367356,0xa34435,0x275f4e,0x296477][lot.seed%4])
            if let display=book["fruitwindow",lod] {drawModel(display,face,fittings)}
            let arm=wall.moved(V3(size.x*5.54,0,-0.008))
            if let sign=book["pearsign",lod] {drawModel(sign,arm,fittings)}
        } else {
            fittings.accent=rgb([0xaa3f27,0xab6037,0xc78726,0x19536c,0x276252][lot.seed%5])
        }
        if let canvas=book["sunblind",lod] {drawModel(canvas,face,fittings)}
    }
    private func fascia(_ title:String,_ kind:Frontage,_ s:V3,_ palette:ArtPaint) {
        let point:V3,extent:V2
        var ink=0xfff2d8
        switch kind {
        case .harbour:
            point=V3(-3.75,3.075,6.316)*s
            extent=V2(7.94*s.x,0.41*s.y)
        case .inn:
            point=V3(0,3.07,6.797)*s
            extent=V2(15.92*s.x,0.485*s.y)
            ink=0xffdea2
        case .forge:
            point=V3(0,2.77,7.042)*s
            extent=V2(2.64*s.x,0.409*s.y)
            ink=0x192630
        case .grid:
            point=V3(0,2.79,8.052)*s
            extent=V2(6.26*s.x,0.336*s.y)
        default:
            let width=min(kind.metres.x*s.x*0.7,Float(title.count)*0.49+1.28)
            let y:Float=(kind == .croft ? 2.49:2.74)*s.y
            let z=(kind.metres.z*0.5+(kind == .croft ? 1.69:0.29))*s.z
            let h=clamp(0.65*s.y,0.56,0.8)
            let color=kind == .linen || kind == .croft ? rgb(0x143942):palette.door
            box(V3(0,y,z-0.14),V3(width,h+0.125,0.29),color*0.69,.sign)
            if lod==0 {
                box(V3(0,y+h*0.5+0.016,z),V3(width+0.12,0.072,0.13),palette.trim,.metal)
            }
            point=V3(0,y,z+0.012)
            extent=V2(width-0.31,h*0.785)
        }
        label(title,point,extent,ink)
    }
}

extension Mesh {
    func stairDetails(_ lot:Lot,_ kind:Frontage,_ bay:Int,_ frame:Basis,_ size:V3) {
        t=frame
        let n=lot.seed+bay*157
        let names=ClydesideShop.signs(lot,kind,bay)
        func name(_ str:String,_ x:Float,_ y:Float,_ z:Float,_ width:Float,_ height:Float,_ tint:Int) {
            label(str,V3(x,y,z)*size,V2(width*size.x,height*size.y),tint)
        }
        // Number the tiled stairs independently of the paired shop units.
        let number=String(1+n%178)
        if kind == .closehouse {
            name(number,0,2.97,5.87,0.41,0.23,0x402722)
            if n%4==0 {
                name(["ARGYLE","RIVERSIDE","THE CRESCENT","ELDER PLACE","QUEENS TERRACE"][(n/4)%5],0,3.70,5.811,2.52,0.24,0x543b29)
            }
            lamps.append(frame.at(V3(0,2.63,4.97)*size))
        } else if kind == .closebar {
            name(number,-6.70,2.83,5.817,0.4,0.206,0xffedca)
            name(names[0],1.09,2.93,5.927,12.98,0.352,0xffdf90)
            lamps.append(frame.at(V3(6.95,2.48,4.95)*size))
            for x:Float in [-4.95,4.10] {lamps.append(frame.at(V3(x,3.47,6.32)*size))}
        } else {
            name(number,0,2.83,5.819,0.392,0.20,0xffedca)
            for (i,x) in [Float(4.29),-4.29].enumerated() {
                name(names[i],x,3.10,5.901,5.93,0.328,0xfff0d2)
                lamps.append(frame.at(V3(x,3.41,6.30)*size))
            }
            if lod==0 {windowGoods(n,frame.scaled(size))}
        }
    }

    // The shop window is a 2.8 m glazed cabinet with 70 cm of depth.
    // In the record shop LP sleeves face the street. The repair shop
    // sells bakelite radios. A third has groceries on a stepped shelf.
    private func windowGoods(_ seed:Int,_ shop:Basis) {
        let old=t
        defer {t=old}
        t=shop.moved(V3(-4.36,0.736,5.303))
        let base=t,wood=rgb(0x936847),midnight=rgb(0x213035),bone=rgb(0xe8d3a4)
        let colors=[0xa5422e,0xe4bc56,0x244572,0x8ca573,0x642b4e,0xe26842]
        for j in 0..<2 {
            let y=Float(j)*0.638
            box(V3(0,y,-0.013),V3(2.746,0.052,0.49),wood,.trim)
            for i in 0..<4 {
                t=base.moved(V3(-0.98+Float(i)*0.642,y+0.036,0.07),Float((i+j)%3-1)*0.074)
                let col=rgb(colors[(seed+i+j*4)%colors.count])
                switch seed%3 {
                case 0:
                    box(V3(0,0.23,0),V3(0.459,0.459,0.052),col,.trim)
                    box(V3(0,0.393,0.032),V3(0.372,0.034,0.019),bone,.trim)
                    t=t.moved(V3(0,0.191,0.036),0,-pi*0.5)
                    cylinder(.zero,0.142,0.012,midnight,10)
                    cylinder(V3(0,0.011,0),0.059,0.013,bone,8)
                case 1:
                    if let radio=ArtLibrary.shared?["weatherbox",1] {
                        drawModel(radio,t.scaled(V3(repeating:0.871)),ArtPaint())
                    }
                default:
                    box(V3(0,0.112,0),V3(0.609,0.224,0.421),wood,.trim)
                    box(V3(0,0.105,0.213),V3(0.293,0.114,0.017),bone,.trim)
                    for k in -1...1 {cylinder(V3(Float(k)*0.173,0.268,0.02),0.096,0.126,col,6,top:0.063)}
                }
            }
            t=base
        }
    }
}

enum GridShop:String,CaseIterable {
    case portway,saxon,chaffron
    func colour(_ seed:Int)->ArtPaint {
        var rng=RNG(seed &* 7123 &+ 44325)
        func pick(_ colors:[Int])->V3 {rgb(rng.pick(colors))}
        var p=ArtPaint(slate:rgb(0x4b4f52),rooms:true)
        switch self {
        case .portway:
            p.wall=pick([0x7a5a3a,0x574942,0x446571,0x704d31])
            p.stone=pick([0xc4bba6,0xdcd4c2,0xbbbcba])
            p.door=pick([0x1d3557,0x123935,0x293846])
        case .saxon:
            p.wall=pick([0x7e3329,0x8d442f,0x934730,0x74362c])
            p.stone=pick([0xd9c7a2,0xefdbb5,0xe3c399])
            p.door=pick([0x25614f,0x284646,0x235873])
        case .chaffron:
            p.wall=pick([0xe7d9bc,0xc5ced0,0xe7deca])
            p.stone=pick([0xd2c09c,0x9db5b9,0xd6b198])
            p.door=pick([0x2c4f9e,0x245169,0x30657b])
            p.paint=pick([0xf2c230,0xd87738,0xddac38])
        }
        return p
    }
    // Only the central bay carries the trading name. Adjacent units
    // advertise departments that match the physical window displays.
    func fascia(_ seed:Int,_ bay:Int,_ bays:Int)->String {
        let names:[String],wings:[String]
        switch self {
        case .portway:
            names=["TONE & PICTURE","OXLEY RECORDS","THE HI FI CENTRE","BEACON ELECTRIC",
                   "RADIO SERVICES","MIDGRID AUDIO","SOUND & VISION","GRANGE RENTALS",
                   "BLETCHLEY HI FI","FENNY ELECTRIC","PAULS TV & RADIO","NEEDLE DROP","TOWN TV"]
            wings=["TV REPAIRS","RECORD DEPT","HOME ELECTRICAL","AUDIO SHOWROOM","SERVICE DESK"]
        case .saxon:
            names=["THE GUILD","VILLAGE MUTUAL","BUCKS ASSURANCE","HEARTH & HOME",
                   "BOND & BOND","WALNUT TRUST","NORTH BUCKS BANK","PENNY SAVERS",
                   "LOWLAND CREDIT","WOBURN MUTUAL","LITTLE OUSE BANK","FORTH FINANCE","AMBER TRUST"]
            wings=["FOREIGN EXCHANGE","BUSINESS CENTRE","SAVINGS","HOME LOANS","INSURANCE"]
        case .chaffron:
            names=["TILE SHED","ROLL END CITY","ON THE ROLL","TUFT & WEFT",
                   "CIVIC CARPETS","RUG WAREHOUSE","WESTCROFT FLOORS","LINOS OF OLNEY",
                   "BIG PILE","CROSSLEY CARPETS","TREAD SOFTLY","THE UNDERLAY CO","CUT TO FIT"]
            wings=["SAMPLES","CURTAINS","END OF ROLL","FITTING DESK","TRADE COUNTER"]
        }
        let mid=bays/2
        if bay==mid {return names[abs(seed)%names.count]}
        let wing=bay<mid ? bay:bay-1
        return wings[(abs(seed/3)+wing)%wings.count]
    }
    var rearPlate:V3 {
        switch self {
        case .portway:return V3(6.30,3.20,-8.091)
        case .saxon:return V3(0.70,3.10,-8.091)
        case .chaffron:return V3(4,3.31,-8.142)
        }
    }
}

extension Lot {
    func gridShop(_ plan:StreetPlan)->GridShop? {
        // Leave the walk-through V6 arcade, station gardens, high rises
        // and quayside returns on the original pierced shopfront model.
        guard plan.kind == .grid,p.y>7850,p.y<9430,plan.tiers==1,
              p.x>0,!onArcade,!Redway.near(p,31),
              seed != 7663,seed != 7664,seed != 7665,seed != 7667,
              plan.spacing>11.5,plan.spacing<29,plan.depth>9,plan.depth<24
        else {return nil}
        let stamp=abs(Int(p.x)*109 + Int(p.y)*11 + seed*97)
        if (stamp/19)%9<4 || (stamp%9==0 && sign.isEmpty) {return nil}
        return GridShop.allCases[(stamp/7)%3]
    }
}
extension Mesh {
    private func drawGridShop(_ style:GridShop,_ lot:Lot,_ root:Basis,_ plan:StreetPlan)->Bool {
        guard let shell=ArtLibrary.shared?[style.rawValue,lod] else {return false}
        let size=V3(plan.spacing-(plan.bays>1 ? 0.045:0),max(plan.height,9.18),lot.size.z)
        let scale=size/V3(20,12,16)
        let ink=style.colour(lot.seed)
        for i in 0..<plan.bays {
            let frame=root.moved(V3((Float(i)+0.5-Float(plan.bays)*0.5)*plan.spacing,0,0))
            drawModel(shell,frame.scaled(scale),ink)
            if lod>=2 {continue}
            let title=style.fascia(lot.seed,i,plan.bays)
            t=frame
            if !title.isEmpty {
                let span=min(12.88,Float(title.count)*0.64+0.43)
                label(title,V3(0,3.30,8.295)*scale,V2(span*scale.x,0.738*scale.y),0xfff0c5,0)
                label("DELIVERIES",style.rearPlate*scale,V2(3.99*scale.x,0.388*scale.y),0xffeed4,0,back:true)
            }
        }
        t=root
        return true
    }
}
