import Foundation
import simd

// Shared terrain model for driving, contact probes, props, collision and streamed meshes.
private let heights:[(Float,Float)] = [
    (-90,10),(0,12),(180,13),(480,21),(880,15),(1090,9),(1460,15),(1800,30),
    (2150,42),(2430,19),(2800,34),(3090,16),(3400,22),(3720,38),(4030,28),
    (4490,39),(4810,34),(5120,26),(5360,38),(5900,21),(6400,15),(6720,14),
    (7320,25),(7660,18),(7970,15),(9490,15),(10000,32),(10570,25),(11100,16),
    (11800,25),(12120,17),(12600,30),(13090,24),(13330,16),(13700,16),(14200,32),
    (14600,23),(15140,13),(15570,17),(16010,30),(16400,26),(16800,41),(17250,54),
    (17770,80),(18200,52),(18600,34),(18990,28),(19400,16),(19920,10),(20300,12),
    (20850,22),(21400,55),(21720,47),(22300,18),(22750,11),(23100,15),(23600,27),
    (24100,22),(24490,35),(24900,13),(25220,19),(25800,39),(26300,48),(26830,76),
    (27300,95),(27670,122),(28100,93),(28660,68),(29250,55),(29600,42),(30020,65),
    (30400,48),(30780,21),(31120,10),(31540,11),(31810,23),(32090,11),(32480,16),
    (33040,11),(33450,20),(33750,34),(33960,19),(34270,22),(34550,12),(35200,10),
    (35500,14),(35700,25),(35890,18),(36100,32),(36340,37)
]
private let profile:[Float] = {
    var j=0
    return (0..<9400).map {i -> Float in
        let z=Float(i)*4-160
        while j+2<heights.count && z>heights[j+1].0 {j+=1}
        let a=heights[j],b=heights[j+1]
        return mix(a.1,b.1,ease(a.0,b.0,z))
    }
}()
@inline(__always) func grade(_ z:Float)->Float {
    let i=clamp((z+160)*0.25,0,Float(profile.count-2))
    return mix(profile[Int(i)],profile[Int(i)+1],i-Float(Int(i)))
}
@inline(__always) func gradeSlope(_ z:Float)->Float {(grade(z+2)-grade(z-2))*0.25}
// The coastline used by the original road and plot survey remains the
// datum. Break up the last few metres of each headland independently so
// that a closer cliff model cannot move a house or a parked car upstream.
enum Headland {
    static func reach(_ p:V2)->Float {
        if p.y<148 && abs(p.x)<351 {return (1-ease(183,351,abs(p.x)))*(1-ease(16,148,p.y))}
        if p.y>35770 && abs(p.x-1440)<390 {return (1-ease(196,390,abs(p.x-1440)))*ease(35770,36100,p.y)}
        return 0
    }
    static func seam(_ p:V2)->Float {
        let x=p.x-0.163*p.y
        let i=V2(x,p.y)*0.051
        return 11+5.6*sin(x*0.065)+6*(noise(i)-0.5)+4.7*(noise(i*3.13)-0.5)
    }
    static func lip(_ p:V2,_ coast:Float)->Bool {
        guard coast<31,reach(p)>0.25 else {return false}
        return coast-seam(p)<9
    }
    static func front(_ x:Float,_ north:Bool)->Float {
        if north {return 35432+32*sin(x*0.016)+max(0,1-sq((x-1460)/537))*1010}
        return -68+abs(x)*0.32-13*sin(x*0.027)
    }
}
// The Fal now opens onto the eastern coast of the Lizard. Preserve the
// old outline for plot generation, so this inlet cannot move later towns.
func inlet(_ p:V2)->Float {
    let original=plotInlet(p)
    let x=p.x,z=p.y
    if x<360 || z<325 || z>1100 {return original}
    let width=1-ease(591,968,z)
    let side=450+140*width+20*sin(z*0.018)+22*sin(z*0.008)
    let west=side-x
    let north=z-995-25*cos((x-500)*0.012)
    let east=x-743-66*width-23*sin(z*0.034)
    // The east shore turns into a headland in the open sea. The older
    // z=500 map join cast a perfectly straight cliff across the roadstead.
    let tip=z-459+43*cos((x-869)*0.012)+18*sin(x*0.037)+7*cos(x*0.064)
    let bank=max(west,north,min(east,tip))
    if z<500 {
        let sweep=ease(333,495,z)
        let old=392+z*0.4-x+42*sin(z*0.013)
        // Crop the very distant plane before interpolating. Otherwise
        // the width of this beach scales with longitude.
        return min(z-Headland.front(x,false),mix(max(-118,old),bank,sweep))
    }
    return min(original,bank)
}
func plotInlet(_ p:V2)->Float {
    if p.x < -3500 {return offshoreInlet(p)}
    let x=p.x,z=p.y
    if z<500 {
        let west = x+412+0.17*z+46*sin(z*0.013)
        let tip = z-Headland.front(x,false)
        let east = 392+z*0.4-x+42*sin(z*0.013)
        return min(west,tip,east)
    }
    if z>950 && z<1180 && x>330 && x<610 {
        return length((p-V2(515,990))*V2(0.8,1.1))-74
    }
    if z>19690 && z<20900 && x<1580 {
        let west=x-1120+sin(z*0.023)*30
        let banks=abs(z-20295)-443+sin(x*0.012)*53+sin(x*0.037)*7
        return max(west,banks)
    }
    // Combine the firths with the open coast. Cutting one distance field
    // off where another begins used to leave a wall east of Dornoch.
    if z>30900 {
        var shore:Float=1000
        if z<31830 {
            shore=abs(z-31413+sin((x-800)*0.004)*38)-68+max(0,520-x)
        }
        if z>31750 && z<32550 {
            shore=min(shore,abs(z-32172+sin(x*0.008)*43)-47+max(0,610-x))
        }
        if z>32470 && z<33400 {
            shore=min(shore,abs(z-32970+sin(x*0.011)*44)-55+max(0,945-x))
        }
        if z>32600 {
            let east=min(2540,1360+0.595*(z-33000))+sin(z*0.014)*42-x
            let northern=Headland.front(x,true)-z
            shore=min(shore,max(32990-z,east),northern)
        }
        return shore
    }
    return 1000
}
func isBridge(_ p:V2)->Bool {
    if p.x < -3500 {return !Scilly.owns(p) && p.x < -11000 && offshoreInlet(p)<14}
    return (p.y>31270 && p.y<31530 && abs(p.x-800)<60) ||
    (p.y>32070 && p.y<32290 && abs(p.x-715)<103) ||
    (p.y>32860 && p.y<33090 && abs(p.x-1110)<94)
}
@inline(__always) func noiseHash(_ x:Int,_ y:Int)->Float {
    var a=UInt32(truncatingIfNeeded:x) &* 1597334677 ^ UInt32(truncatingIfNeeded:y) &* 3812015801
    a=(a^(a>>16)) &* 0x7feb352d
    a=(a^(a>>15)) &* 0x846ca68b
    return Float((a^(a>>16))>>8)/16777216
}
func noise(_ p:V2)->Float {
    let a=Int(floor(p.x)),b=Int(floor(p.y))
    let s=ease(0,1,p.x-Float(a)),t=ease(0,1,p.y-Float(b))
    return mix(mix(noiseHash(a,b),noiseHash(a+1,b),s),mix(noiseHash(a,b+1),noiseHash(a+1,b+1),s),t)
}
// The start is a pair of paved pull-ins. Their four edges also mask the
// random grass, fences and rocks, including when terrain tiles change LOD.
enum LizardYard {
    static let pub=V4(-14.36,-3.6,3.8,31.2)
    static let service=V4(3.60,17.15,17.8,57.5)
    static let coupe=V4(-14.6,-3.60,42.6,55.1)
    static let forecourts=[pub,service,coupe]
    static func contains(_ p:V2,_ extra:Float=0)->Bool {
        guard p.y>=3.8-extra && p.y<=57.5+extra && abs(p.x)<18+extra else {return false}
        for rect in forecourts where p.x>=rect.x-extra && p.x<=rect.y+extra &&
            p.y>=rect.z-extra && p.y<=rect.w+extra {return true}
        return false
    }
    static func paving(_ p:V2)->Bool {return p.x < -7.25 && p.y<32}
    static func lift(_ p:V2)->Float {paving(p) ? 0.138:0.084}
}
struct RoadSection {
    let bridge,urban,intersection,walk:Bool
    let lift:Float
}
extension Road {
    var surfaceLift:Float {Float(id%7)*0.0018+(ring ? 0.014:0)}
}
extension Network {
    func surface(_ road:Road,_ i:Int)->RoadSection {
        let a=road.points[i],b=road.points[i+1],mid=(a.p+b.p)*0.5
        let bridge=isBridge(mid),style=road.style
        let urban=style == .urban || style == .avenue || style == .quay ||
            (!road.ring && style != .motorway && town(mid,margin:-17) != nil)
        let junction=(a.s<8 || road.meters-b.s<8) && !road.ring
        return RoadSection(bridge:bridge,urban:urban,intersection:junction,
                           walk:urban && !bridge && !junction && !road.ring,lift:road.surfaceLift)
    }
    // A visual contact probe accounts for the actual thickness of rendered
    // road, kerb and paving. Navigation, captures and saved XY stay stable.
    func contactY(_ p:V2)->Float {
        if let (link,q)=span(p) {return link.height(q.y)}
        if let deck=walkway(p) {return deck}
        if LizardYard.contains(p) {return grade(p.y)+LizardYard.lift(p)}
        let hit=nearest(p)
        if hit.id>=0 && hit.edge<=2.62 {
            let road=roads[hit.id]
            let top=grade(p.y)+0.095+road.surfaceLift
            if hit.edge<=0 {return top}
            let section=surface(road,hit.section)
            if section.walk {
                let kerb:Float=hit.edge<0.21 ? 0.102:0.072
                return top+kerb*MiltonKerbs.scale(road,p)*FishQuay.kerbScale(road,hit.along,hit.side)*HarbourKerbs.scale(road,hit.along,hit.side)
            }
            if !section.urban && !road.ring && !section.bridge && hit.edge<0.54 {return top-0.042}
            if section.bridge && hit.edge<1.5 {return top}
        }
        return floorY(p)
    }
    @inline(__always) func regionID(_ z:Float)->Int {
        var lo=0,hi=regions.count
        while lo+1<hi {let k=(lo+hi)>>1;if regions[k].start<=z {lo=k} else {hi=k}}
        return lo
    }
    func town(_ p:V2,margin:Float=0)->Town? {
        for place in towns where abs(place.p.y-p.y)<place.radius+margin && distance_squared(place.p,p)<sq(place.radius+margin) {return place}
        return nil
    }
    func area(_ p:V2)->String {
        if abs(p.y-994)<34 && abs(p.x-433)<55 &&
            (FishQuay.insideDeck(p) || FishQuay.loading.distanceTo(p)<1.5 || distance_squared(p,FishQuay.boat)<sq(11)) {
            return "Penryn Quay"
        }
        if FirthBank.near(p) && (FirthBank.frontage.distanceTo(p)<24 || FirthBank.nearest(p).edge<11) {return "North Kessock"}
        if SoundWatch.onIsland(p) {return "Tresco"}
        if let place=town(p)?.name ?? district(p)?.name {return place}
        if p.x > -3500 && p.y>=718 && p.y<2500 {
            if p.y<1100 {return "Wendron"}
            if p.y<1540 {return "Carrick"}
            if p.y<1930 {return "Clay Country"}
            return p.y<2320 ? "Bodmin Moor":"Tamar Valley"
        }
        if p.y>31430 && p.y<32115 {return "Black Isle"}
        return regions[regionID(p.y)].district
    }
    @inline(__always) func centerX(_ z:Float)->Float {
        let k=clamp(z*0.125,0,Float(byZ.count-2))
        return mix(byZ[Int(k)],byZ[Int(k)+1],k-Float(Int(k)))
    }
    func terrain(_ p:V2,edge known:Float?=nil,plotSurvey:Bool=false)->Float {
        let z=p.y,h=grade(z)
        let edge=known ?? edgeDistance(p)
        if (edge<=4 && !isBridge(p)) || LizardYard.contains(p,5.7) {return h}
        let region=regionID(z)
        let relief:Float=Scilly.owns(p) ? 14:p.x < -11000 ? 12:p.x < -3500 ? 56:mix(regions[max(0,region-1)].relief,regions[region].relief,ease(0,220,z-regions[region].start))
        let coast=plotSurvey ? plotInlet(p):inlet(p)
        let flank=abs(p.x-(Scilly.owns(p) ? Scilly.centre.x+698:p.x < -11000 ? -14900:p.x < -3500 ? -7200:centerX(z)))
        let broad=noise(p*0.0037)
        let medium=noise(p*0.0115)
        let fine=noise(p*0.042)
        let local=2.3*(medium-0.42)+0.82*(fine-0.5)
        let mountain=(0.06+sq(broad)*1.55+0.21*(medium-0.5))*relief
        let ramp=ease(4,28,edge)
        // A binary town-radius test makes an abrupt escarpment where a
        // hillside meets the last terrace. Ease back to the open slope.
        var townEdge:Float=94
        for place in towns where abs(place.p.y-z)<place.radius+townEdge {
            townEdge=min(townEdge,distance(p,place.p)-place.radius)
            if townEdge<=23 {break}
        }
        let flatten=mix(0.18,1,ease(23,94,townEdge))
        let away=ease(35,415,flank)
        let swell=ramp*local+mountain*(0.07*ramp+away*ease(5,32,edge))
        var ground=h+flatten*swell
        // The plot survey is a fixed input to the street generator. A
        // changed acceptance test here would reshuffle all later car IDs.
        if !plotSurvey && p.x>0 && z>16384 && z<35840 {
            let far=edge>23 ? mix(edge,valleys.clearance(p),ease(23,30,edge)):edge
            let strength=ease(0,100,p.x)*ease(16384,17200,z)*(1-ease(34900,35840,z))
            let base=ramp*local+mountain*(0.037*ramp+away*0.47*ease(11,244,far))
            ground=mix(ground,h+flatten*base,strength)
            ground+=Upland.relief(p,far,coast)
            if HillLoch.vicinity(p) {ground=HillLoch.floor(p,far,ground)}
        }
        if !plotSurvey && z>19300 && z<21400 && p.x>0 && p.x<1500 && edge>17 {
            // Gentle hills behind the tidal flats instead of a sheer shelf
            // at the western limit of the compressed Solway inlet.
            let shores=ease(19300,19700,z)*(1-ease(20900,21400,z))*(1-ease(1130,1500,p.x))
            let shelf=0.08+0.43*ease(6,324,coast)
            ground=mix(ground,h+swell*shelf,shores*ease(17,110,valleys.clearance(p)))
        }
        if !plotSurvey && z>36272 && abs(p.x-1398)<186 {
            let q=p-V2(1398,36318.66)
            let station=1-ease(0,14,length(simd_max(abs(q)-V2(17.5,16.6),.zero)))
            ground=mix(ground,h,station)
            // A long shallow dip towards the cliff lets you see water
            // from the plateau. Keep the original road, cliff and soundings.
            let drop=ease(21,87,q.y)*ease(-8,18,coast)*(1-ease(76,186,abs(q.x)))
            ground-=drop*(12.6+1.7*medium)
        }
        if coast<58 {
            var cliff=ease(-10,39,coast)
            if !plotSurvey && edge>6 && coast > -18 && coast<55 {
                let weight=Headland.reach(p)*ease(6,23,edge)
                if weight>0 {
                    let d=coast-Headland.seam(p)
                    let face=ease(-7.9,7.6,d)
                    let scarp=face*0.86+ease(-13.9,23,d)*0.14
                    cliff=mix(cliff,scarp,weight)
                    let ledge=(fine-0.4)*4.6+(medium-0.47)*4.3
                    ground+=weight*ledge*(1-ease(5,29,d))
                }
            }
            let fall=isBridge(p) ? Float(1):ease(3,24,edge)
            ground=mix(ground,mix(-8,ground,cliff),fall)
        }
        if Scilly.owns(p) && !plotSurvey {
            ground=SoundWatch.ground(p,IslandStrip.ground(p,ground,edge))
        }
        if let (ramp,q)=span(p,margin:13),!plotSurvey || ramp.site != "scilly" {
            let mask=(1-ease(5,16,abs(q.x)))*(1-ease(ramp.end-10,ramp.end,q.y))
            ground=mix(ground,min(ground,ramp.height(q.y)-0.45),mask)
        }
        return ground
    }
    func floorY(_ p:V2)->Float {
        if let h=FishQuay.surface(p) {return h}
        if let d=FirthBank.surface(p) {return d}
        if let (link,q)=span(p) {return link.height(q.y)}
        if let deck=walkway(p) {return deck}
        let e=edgeDistance(p)
        if e<0.22 {return grade(p.y)+0.095}
        if isBridge(p) && e<1.5 {return grade(p.y)+0.08}
        return terrain(p,edge:e)
    }
    func groundPoint(_ p:V2,_ lift:Float=0)->V3 {v3(p,floorY(p)+lift)}
    func asphalt(_ p:V2,_ lift:Float=0)->V3 {v3(p,grade(p.y)+0.095+lift)}
    func terrainTint(_ p:V2,_ height:Float,_ e:Float)->V3 {
        let k=regionID(p.y)
        let a=rgb(regions[max(0,k-1)].grass),b=rgb(regions[k].grass)
        let base=Scilly.owns(p) ? rgb(0x86a35d):p.x < -11000 ? rgb(0x9da057):p.x < -3500 ? rgb(0x6c994f):lerp(a,b,ease(0,180,p.y-regions[k].start))
        let patches=noise(p*0.029), n=noise(p*0.081)
        // Broad salt grass, warm pasture and cool margins. Keep the
        // larger bands continuous across tile boundaries and at distance.
        let meadow=noise(p*0.009+V2(3.23,11.92))
        let cool=base*V3(0.67,0.801,0.985)
        let sun=base*V3(0.99,0.922,0.878)+V3(0.02,0.014,0.027)
        var c=lerp(cool,sun,ease(0.16,0.81,meadow+patches*0.32-0.16))*(0.768+patches*0.271+n*0.159)
        if p.x > -3500 && (k==12 || k==7 || k==8 || k==14) {
            c=lerp(c,rgb(0x885f73),0.57*ease(0.54,0.84,noise(p*0.036)))
        }
        if e>4 && height>1.5 && height<139 && inlet(p)>14 && town(p,margin:6)==nil {
            let uv=Holding.survey(p),plot=Holding(uv)
            if !Holding.high(p) || plot.crop<=2 {
                let flat=1-ease(12,46,height-grade(p.y))
                let mask=flat*ease(4,15,e)*ease(14,36,inlet(p))
                c=plot.tone(p,uv,c,mask)
            }
        }
        let rock=rgb(k>10 ? 0x797671:0x857f6b)
        let dy=height-grade(p.y)
        if p.x>0 && p.y>25000 && p.y<35000 {
            if dy>13 {c=Upland.exposed(p,height,dy,c)}
        } else {
            c=lerp(c,rock,ease(14,65,dy))
            if height>148 {c=lerp(c,rgb(0xe9e4d9),ease(154,197,height+n*25))}
        }
        if HighlandWoods.region(p),e>9,inlet(p)>17,!isBridge(p),town(p,margin:8)==nil {
            c=HighlandWoods.shade(p,height,e,c)
        }
        if HillLoch.vicinity(p) {
            let strand=abs(height-HillLoch.level)
            if strand<3 && e>9 {c=lerp(c,rgb(0x84735e)*(0.73+n*0.39),1-ease(0.3,3,strand))}
        }
        if inlet(p)<36 && e>6 {c=lerp(c,rock,1-ease(10,36,inlet(p)))}
        let hard=Headland.reach(p)
        if hard>0 && e>6 && inlet(p)<41 {
            let d=inlet(p)-Headland.seam(p)
            let north=p.y>30000
            let ledge=rgb(north ? 0x574445:0x494747)
            let exposure=1-ease(2.9,10.8,d)
            let turf=lerp(rgb(0x687443),rgb(0xa89a4a),sat(n*0.48+patches*0.55))
            let stone=ledge*(0.75+0.33*n+0.38*patches)
            c=lerp(c,lerp(turf,stone,exposure),hard*ease(6,15,e)*(1-ease(9,25,d)))
        }
        if p.y>36215 && e>1.3 && p.y<36420 && abs(p.x-1398)<190 {
            let q=length(p-V2(1398,36318.66))
            let hue=lerp(rgb(0x616644),rgb(0xa79753),sat(n*0.57+patches*0.53))
            let clumps=0.74*ease(0.57,0.82,noise(p*0.094+V2(8.1,3.4)))
            let moor=lerp(hue,rgb(0x925675),clumps)
            c=lerp(c,moor,(1-ease(47,96,q))*ease(1.3,4,e)*ease(16,34,inlet(p)))
        }
        if height<2.3 {
            let tidal=p.y>16900 || p.x < -3500
            c=rgb(Scilly.owns(p) ? 0xe2c994:tidal ? 0x787464:0xb29066)*(0.67+n*0.28+0.22*patches)
        }
        return c
    }
}

extension Network {
    // A wall with the correct offset from one road can still cut straight
    // through a different one, particularly on the diverging slip roads.
    func vergeClear(_ a:V2,_ b:V2)->Bool {
        let n=max(2,Int(ceil(distance(a,b)/1.6)))
        for i in 0...n {
            let p=lerp(a,b,Float(i)/Float(n))
            if edgeDistance(p)<1.62 || span(p,margin:1.4) != nil {return false}
        }
        return true
    }
}
