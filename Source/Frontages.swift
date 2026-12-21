import Foundation
import simd

// Shape is chosen from the town and footprint, once for all three levels.
// The palette seed is independent of streaming order and camera position.
enum Frontage:String,CaseIterable {
    case granite,harbour,inn,brick,grit,harl,croft,linen,island,grid,forge

    var metres:V3 {
        switch self {
        case .granite:return V3(12,5.8,10)
        case .harbour:return V3(16,6,12)
        case .inn:return V3(17,5.9,13)
        case .brick:return V3(14,6,10)
        case .grit:return V3(14,6.1,11)
        case .harl:return V3(14,6.2,10)
        case .croft:return V3(11,3.55,9)
        case .linen:return V3(14,6,10)
        case .island:return V3(11,3.8,9)
        case .grid:return V3(18,10,14)
        case .forge:return V3(20,9,14)
        }
    }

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
        case .grit:paint.surface = .gritstone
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
            if self == .linen {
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
extension Lot {
    var frontage:Frontage? {
        let z=p.y
        let commercial=kind == .office || kind == .city
        switch kind {
        case .mill,.works,.warehouse:return .forge
        case .pub:return .inn
        case .cottage,.croft,.city,.office:break
        default:return nil
        }
        if Scilly.owns(p) {return commercial && (!sign.isEmpty || seed%4==0) ? .harbour:.granite}
        if p.x < -11000 {return .island}
        if p.x < -3500 {return size.y>12 ? .grid:.linen}
        if z<4410 {
            if commercial && (!sign.isEmpty || seed%4==0) {return .harbour}
            return .granite
        }
        if z>=7850 && z<9430 && commercial {return .grid}
        if z<12800 {return .brick}
        if z<20250 {
            if commercial && z<14620 && (size.y>11 || seed%6==0) {return .forge}
            return .grit
        }
        if z>25400 && (size.y<5.25 || kind == .croft) {return .croft}
        return .harl
    }
}

// Broad sites repeat an architectural module instead of stretching one set
// of doors and windows across the entire street. Landmark offices step in
// above the podium. Every level uses the same plan and fascia position.
struct StreetPlan {
    let kind:Frontage
    let bays,tiers:Int
    let spacing,height,depth:Float
    init(_ lot:Lot,_ kind:Frontage) {
        self.kind=kind
        let d=lot.size,base=kind.metres
        bays=clamp(Int((d.x/base.x).rounded()),1,6)
        tiers=kind == .grid ? clamp(Int((d.y/base.y).rounded()),1,3):1
        spacing=d.x/Float(bays)
        depth=d.z
        let y=d.y/Float(tiers)
        let minScale:Float=kind == .forge ? 0.72:kind == .grid ? 0.76:0.90
        let maxScale:Float=kind == .forge ? 1.32:kind == .grid ? 1.25:1.13
        height=base.y*max(lot.canopyScale,clamp(y/base.y,minScale,maxScale))
    }
    func shape(_ bay:Int,_ level:Int)->(V3,V3) {
        let f=Float(level)
        let span=spacing*(1-0.074*f)-(bays>1 ? (kind == .grid ? 0.04:0.39):0)
        let sx=(Float(bay)+0.5-Float(bays)*0.5)*spacing*(1-0.074*f)
        let position=V3(sx,height*f,-depth*0.013*f)
        let scale=V3(span,height,depth*(1-0.14*f))/kind.metres
        return (position,scale)
    }
}
extension Mesh {
    func frontage(_ lot:Lot,_ root:Basis)->Bool {
        guard let kind=lot.frontage,let model=ArtLibrary.shared?[kind.rawValue,lod] else {return false}
        let plan=StreetPlan(lot,kind)
        for bay in 0..<plan.bays {
            var palette=kind.colours(lot,kind == .grid ? 0:bay)
            palette.eaves=plan.height
            for tier in 0..<plan.tiers {
                let (offset,scale)=plan.shape(bay,tier)
                let frame=root.moved(offset)
                drawModel(model,frame.scaled(scale),palette)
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
