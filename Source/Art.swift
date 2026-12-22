import Foundation
import simd

// The wing rigs use metres throughout, including the two positions of
// the neck on the standing and flying birds. Facing +Z, +X is right.
enum GullRig {
    static let neck=V3(0,0.018,0.178),perch=V3(0,0.373,0.095)
    static let shoulder=V3(0.050,0.012,0.045),wrist=V3(0.345,0.046,0.098)
    static let span:Float=1.48
}
// Material batches stay contiguous. A joint lives at its real Blender pivot.
// Local meshes are immutable so all tile jobs can share them without locking.
struct ArtFace {
    let a,b,c,n:V3
}
struct ArtBatch {
    let channel:UInt32
    let material:Paint
    let color:V3
    let faces:[ArtFace]
}
struct ArtPart {
    let name:String
    let pivot:V3
    let pieces:[ArtBatch]
}
struct Plate {
    let center:V3
    let size:V2
    let back:Bool

    // The plate stock is a rectangular "mark" face. Find the outermost
    // long, thin patch at each end once, when the Blender pack is read.
    static func locate(_ body:ArtPart)->[Plate] {
        var ends=[Bool:Plate]()
        for piece in body.pieces where piece.material == .mark {
            for triangle in piece.faces where abs(triangle.n.z)>0.94 {
                let low=simd_min(triangle.a,simd_min(triangle.b,triangle.c))
                let high=simd_max(triangle.a,simd_max(triangle.b,triangle.c))
                let box=high-low,at=(low+high)*0.5+body.pivot
                guard box.x>0.39 && box.x<0.68 && box.y>0.081 && box.y<0.20,
                      abs(at.x)<0.5,abs(at.z)>1.61,at.y<1.5 else {continue}
                let back=at.z<0
                if let saved=ends[back],abs(saved.center.z)>=abs(at.z) {continue}
                let size=V2(box.x*0.93,box.y*0.90)
                ends[back]=Plate(center:at,size:size,back:back)
            }
        }
        return [ends[false],ends[true]].compactMap{$0}
    }
}
// Identify door leaves from the shipped rear wall itself. The two
// triangles share X bounds and a threshold, even after Blender repacks
// the faces. A drainpipe, mullion or the dark end of a sign is too thin.
struct YardDoor:Hashable {
    let x,width,sill,z:Float
    static func find(_ body:ArtPart)->[YardDoor] {
        var result=Set<YardDoor>()
        for piece in body.pieces where piece.channel==10 && piece.material == .matte {
            for f in piece.faces where f.n.z < -0.999 {
                let lo=simd_min(f.a,simd_min(f.b,f.c))+body.pivot
                let hi=simd_max(f.a,simd_max(f.b,f.c))+body.pivot
                let edge=hi-lo
                guard hi.z < -4.49,edge.z<0.004,lo.y > -0.01,lo.y<0.20,
                      edge.x>0.74,edge.x<1.32,edge.y>1.9,edge.y<2.3 else {continue}
                result.insert(YardDoor(x:(lo.x+hi.x)*0.5,width:edge.x,sill:lo.y,z:lo.z))
            }
        }
        return result.sorted{$0.x<$1.x}
    }
}
struct ArtModel {
    let parts:[ArtPart]
    let triangles:Int
    let plates:[Plate]
    let yards:[YardDoor]
    init(parts:[ArtPart],triangles:Int) {
        self.parts=parts
        self.triangles=triangles
        let body=parts.first{$0.name=="body"}
        plates=body.map(Plate.locate) ?? []
        yards=body.map(YardDoor.find) ?? []
    }
}
struct ArtKey:Hashable {
    let name:String
    let level:Int
}
struct ArtPack {
    let models:[ArtKey:ArtModel]
    init(_ data:Data) throws {
        guard data.count<128*1024*1024 else {throw GameError.message("Oversized art pack")}
        models=try data.withUnsafeBytes { raw in
            var cursor=0
            func need(_ n:Int) throws {
                guard cursor+n<=raw.count else {throw GameError.message("Truncated art pack at byte \(cursor)")}
            }
            func word()throws->UInt32 {
                try need(4)
                defer{cursor+=4}
                return UInt32(littleEndian:raw.loadUnaligned(fromByteOffset:cursor,as:UInt32.self))
            }
            func name()throws->String {
                try need(32)
                defer{cursor+=32}
                let bytes=raw[cursor..<(cursor+32)].prefix(while:{$0 != 0})
                guard !bytes.isEmpty,bytes.count<32,let result=String(bytes:bytes,encoding:.ascii) else {throw GameError.message("Invalid Blender name")}
                return result
            }
            func vec()throws->V3 {
                let xyz=try V3(Float(bitPattern:word()),Float(bitPattern:word()),Float(bitPattern:word()))
                guard length_squared(xyz)<64e6 else {throw GameError.message("Bad vertex or anchor at \(cursor)")}
                return xyz
            }
            func count(_ cap:Int) throws -> Int {
                let value=Int(try word())
                guard value>0 && value<=cap else {throw GameError.message("Bad art pack count \(value) at \(cursor)")}
                return value
            }
            guard try word()==0x324d5442 else {throw GameError.message("Unknown Blender pack version")}
            var rows=[ArtKey:ArtModel]()
            for _ in 0..<(try count(4096)) {
                let key=ArtKey(name:try name(),level:Int(try word()))
                guard rows[key]==nil && key.level<=2 else {throw GameError.message("Duplicate art or incorrect detail for \(key.name)")}
                var parts=[ArtPart](), triangles=0
                for _ in 0..<(try count(256)) {
                    let id=try name(),p=try vec()
                    guard !parts.contains(where:{$0.name==id}) else {throw GameError.message("Duplicate joint \(id)")}
                    var batches=[ArtBatch]()
                    for _ in 0..<(try count(4096)) {
                        let slot=try word(),m=try word(),rgb8=try word()
                        guard slot<=13,m<Paint.mirror.rawValue,let mat=Paint(rawValue:m),rgb8<=0xffffff else {throw GameError.message("Unknown art material")}
                        let total=try count(200000)
                        try need(total*48)
                        var faces=[ArtFace]()
                        faces.reserveCapacity(total)
                        for _ in 0..<total {
                            let a=try vec(),b=try vec(),c=try vec(),n=try vec()
                            guard abs(length_squared(n)-1)<0.005 else {throw GameError.message("Invalid Blender normal")}
                            faces.append(ArtFace(a:a,b:b,c:c,n:n))
                        }
                        triangles+=total
                        batches.append(ArtBatch(channel:slot,material:mat,color:rgb(Int(rgb8)),faces:faces))
                    }
                    parts.append(ArtPart(name:id,pivot:p,pieces:batches))
                }
                rows[key]=ArtModel(parts:parts,triangles:triangles)
            }
            guard cursor==raw.count else {throw GameError.message("Unexpected trailing bytes in art pack")}
            return rows
        }
    }
}

enum Portrait:String,CaseIterable {
    case treve="portraittreve",nance="portraitnance",jory="portraitjory",martin="portraitmartin",loveday="portraitloveday"
    case effie="portraiteffie",alec="portraitalec"
    case denise="portraitdenise",audrey="portraitaudrey",hector="portraithector"
    case comfort="portraitcomfort",reg="portraitreg",imogen="portraitimogen"
    case senga="portraitsenga",rafferty="portraitrafferty"
    case win="portraitwin",keast="portraitkeast"
    case dace="portraitdace",hedley="portraithedley",halves="portraithalves"
    case courier="portraitlead",dock="portraitdock",town="portraittown"
    case mix="portraitmix",satchel="portraitsatchel",isla="portraitisla"
    static func local(_ kind:Int)->Portrait {
        switch kind%4 {case 0:return .dock;case 1:return .town;case 2:return .mix;default:return .satchel}
    }
    func blinking(_ time:Float,_ seed:Int)->Bool {
        // Keep the clock on the actor. A camera cut or a step through
        // a doorway never starts another blink.
        let offset=Float(seed%41)
        let period:Float=5.87+0.56*cos(offset)
        let moment=(time+0.917*offset).truncatingRemainder(dividingBy:period)
        return abs(moment-0.935)<0.068 || abs(moment-period*0.697)<0.062
    }
    func colours(_ base:ArtPaint)->ArtPaint {
        var p=base
        if self == .isla {p.hair=rgb(0x97462f)}
        p.portrait=true
        p.wall=p.skin*V3(0.833,0.758,0.718)
        p.stone=p.skin*V3(0.65,0.364,0.477)+V3(0.116,0.051,0.044)
        p.trim=p.hair*0.86+V3(0.183,0.134,0.101)
        return p
    }
}

struct ArtLibrary {
    private let assets:[ArtKey:ArtModel]
    subscript(_ name:String,_ level:Int)->ArtModel? {assets[ArtKey(name:name,level:level)]}
    var keys:[ArtKey] {Array(assets.keys)}
    static let bundled:Result<ArtLibrary,Error>=Result {
        let local=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("art/Packs")
        let packaged=Bundle.main.bundleURL.pathExtension=="app"
        let directory=packaged ? Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/Models"):local
        let library=try ArtLibrary(at:directory)
        let required=[
            (["hatch","coupe","van","rally","taxi","classic","patrol","truck","wren","northline","recovery","kite"],3),
            (["granite","harbour","inn","brick","grit","harl","croft","linen","island","grid","forge"],3),
            (["lizard","dunnet","tide","firth","firthhome","netloft","ferryinn","creeler"],3),
            (["chapel","service","coastbook"],3),(["callbox","tape","relay","postcard","fieldkit"],2),
            (["belfry","stronghold"],3),(["megalith","lintel","endpost","grazer"],2),
            (["three_spires","wheal","coinage"],3),(["recordfair","escapement","pasties","posies","rackwax","racktime","rackbread","rackrose"],2),
            (["turnboard","yieldpost","refuge","belisha","waypost"],2),
            (["pillar","bench","bin","shelter","barrow","dyke"],2),
            (["wheelie","logshed","herbpair","airer"],2),(["plover"],2),(["cyclegrip","cyclelid"],1),
            (["lastcup","freehub","secondspin"],2),(["cupblade","gearblade","waxblade"],2),
            (["pots","fishboxes","drying","lifering"],2),
            (["halfmodel","helmwheel","ferrybill","highseat","brassdart"],2),
            (["publicbar","snug","greenlamp","dartcase"],2),
            (["fruitwindow","sunblind","pearsign","sillblooms","wallbasket","townpot"],2),
            (["ewe","cropping","fivebar","stile","bale"],2),(["stag","hind"],2),
            (["seaarch","seastack","skerry","bluff"],2),
            (["pilotrib","glasshouse","postplane","cargo_hatch","pontoon","perch","watchhouse","cordyline"],3),(["canbuoy","coble","paperwhites","listener","listening_post","agapanthus","harakeke"],2),
            (["cabin_road","cabin_sport","cabin_classic","cabin_work","cabin_wren"],1),
            (["pennine"],3),(["brassstaff","staffhand"],1),
            (["bookinghall","totem","penninebench","linekey"],2),
            (["stand24","flag24","riveroffice"],2),(["cutlers","rolling","grinders"],3),
            (["forgeframes","stripcoil","barrack","toolstore","yardstock"],2),(["dayoffice"],3),
            (["wrenchair","wrenbench","wrenfare","wrenstow"],1),
            (["panel_road","panel_sport","panel_classic","panel_work"],1),
            (["seat_road","seat_sport","seat_classic","seat_work"],1),
            (["turbine","mast","receiver","dockcrane","stack","cooling","grain"],3),
            (["scots","larch","silver","rowan"],3),(["hornbeam","limetree"],3),(["treeguard"],2),
            (["elm","oak","pine","spruce"],3),(["outcrop","heather","gorse"],2),
            (["bentgrass","sedge","buttercup"],1),(["timingarch","pennant"],2),
            (["weighhouse","forklift","stillage","skip","pallet"],2),
            (["denise","audrey","hector","effie","alec","hallchair"],2),(["denisebag","squeezebox","ripple","scoop"],2),
            (["loveday","comb","rosecan","ladder","portraitkit","schoolradio","wickflat"],2),(["washmitt"],1),
            (["fisherlift","dace","hedley","treve","nance","jory","martin"],2),(["lotbin"],3),
            (["senga","rafferty","donnie","aggie","maryhill","comfort","reg","imogen"],2),
            (["wincopper","wincardy","keast","crossingstick"],2),
            (["boxbass","boxbow","boxfiddle","boxguitar","boxhorn","boxvoice","raffkit","ticketlight"],3),
            (["portway","saxon","chaffron"],3),
            (["paperbox","crier","vintagepress"],3),(["foldedcopy"],2),
            (["platers","bandstand","frontmix","mirrorball","stackbox"],3),(["pennybank","tuppence"],3),(["closehouse","closebar","closeshop"],3),(["puffer","doohoose","clydebollard","swivel","quayladder"],3),
            (["sunchair","elevenses","weatherbox","windowboat","coinbag","pennyskip"],2),
            (["gull"],3),(["quaygull"],2),
            (["kelham"],3),(["gantry","hoist","magnet","toolchest"],2),
            (Portrait.allCases.map(\.rawValue),1),
            (["lanternegress","lightmosaic","railfrieze","maytree","hebe"],2),
            (["routeboard","countyplate","skygantry","kerbspan"],2),
            (["picturehouse","lantern","filmcan","reelpost","clubseat","sheffieldrack","rushbox","courtlamp","courtbed"],2),
            (["courier","grip","oilcloth","chequer","prince"],1),(["walker0","walker1","walker2","walker3"],2)
        ]
        for (names,levels) in required {
            for id in names {
                for level in 0..<levels where library[id,level]==nil {
                    throw GameError.message("Missing \(id) model at level \(level). Restore art/Packs and rebuild.")
                }
            }
        }
        return library
    }
    static let rigidBudgets:[String:[Int]]=[
        "crier":[790,185,40],"foldedcopy":[550,96],"vintagepress":[2900,645,110],
        "portway":[2200,580,98],"saxon":[2200,580,98],"chaffron":[2200,580,98],
        "hallchair":[1750,300],"denisebag":[1700,360],"scoop":[900,180],
        "sunchair":[1540,144],"elevenses":[1950,194],"weatherbox":[880,80],
        "puffer":[4700,960,205],"doohoose":[2350,510,126],
        "swivel":[1600,325,72],"clydebollard":[552,108,28],"quayladder":[390,88,32],
        "boxbass":[1780,360,66],"boxbow":[278,68,16],"boxfiddle":[1380,278,48],"boxguitar":[1830,320,67],
        "boxhorn":[1720,339,62],"boxvoice":[660,132,28],"raffkit":[4740,969,184],"ticketlight":[940,158,32],
        "platers":[8160,1820,304],"bandstand":[3380,690,118],
        "frontmix":[2500,450,100],"mirrorball":[700,200,52],"stackbox":[1024,180,46],
        "closehouse":[2960,610,148],"closebar":[3480,688,154],"closeshop":[3210,615,148],
        "windowboat":[2570,298],"coinbag":[606,78],"pennyskip":[2570,312],
        "crossingstick":[1120,156],"tuppence":[7600,1680,260],"pennybank":[10800,3600,850],
        "cutlers":[2150,350,84],"rolling":[1780,324,76],
        "grinders":[1960,336,84],"forge":[400,156,70],
        "dayoffice":[4400,830,140],"yardstock":[1300,210]
    ]
    static let streetBudgets:[String:(Int,Int)]=[
        "forgeframes":(1170,226),"stripcoil":(870,144),"barrack":(860,156),"toolstore":(1460,220),
        "bookinghall":(5400,1140),"linekey":(1680,352),"totem":(496,154),"penninebench":(728,164),
        "stand24":(1850,452),"flag24":(536,144),"riveroffice":(3200,738),
        "kerbspan":(792,220),"routeboard":(540,146),"countyplate":(430,130),"skygantry":(1560,400),
        "maytree":(1080,258),"hebe":(556,96),
        "lanternegress":(448,124),"lightmosaic":(496,144),"railfrieze":(496,144),
        "lantern":(2020,580),"picturehouse":(1560,440),"filmcan":(376,108),
        "rushbox":(1260,360),"reelpost":(500,126),"clubseat":(350,92),
        "sheffieldrack":(232,76),"courtlamp":(580,132),"courtbed":(1120,224)
    ]
    static var shared:ArtLibrary? {try? bundled.get()}
    init(at base:URL)throws {
        let files=try FileManager.default.contentsOfDirectory(at:base,includingPropertiesForKeys:nil)
            .filter{$0.pathExtension=="btm"}.sorted{$0.lastPathComponent<$1.lastPathComponent}
        // Read and decode disjoint packs in parallel before the first frame.
        let lock=NSLock()
        var results=[Result<ArtPack,Error>]()
        DispatchQueue.concurrentPerform(iterations:files.count) { index in
            let pack=Result {try ArtPack(Data(contentsOf:files[index],options:.mappedIfSafe))}
            lock.lock();results.append(pack);lock.unlock()
        }
        var all=[ArtKey:ArtModel]()
        for result in results {
            for (key,m) in try result.get().models {
                guard all[key]==nil else {throw GameError.message("Art name clash for \(key.name)")}
                if (key.name=="grip" || key.name.hasPrefix("seat_") || key.name.hasPrefix("panel_")),
                   m.parts.first(where:{$0.name=="body"})?.pivot != .zero {
                    throw GameError.message("Incorrect driver model pivot for \(key.name)")
                }
                if let budget=Self.rigidBudgets[key.name] {
                    guard budget.indices.contains(key.level),m.triangles<=budget[key.level],
                          m.parts.count==1,m.parts[0].name=="body",m.parts[0].pivot == .zero else {
                        throw GameError.message("Unexpected triangle budget or part count in "+key.name)
                    }
                }
                if key.name=="squeezebox" || key.name=="ripple" {
                    let band=key.name=="squeezebox"
                    let parts:Set<String>=band ? ["treble","folds","bass","straps"]:["body","band","lid"]
                    let budget=band ? [6100,1150]:[2000,320]
                    guard budget.indices.contains(key.level),m.triangles<=budget[key.level],
                          Set(m.parts.map(\.name))==parts,m.parts.count==parts.count,
                          m.parts.first(where:{$0.name==(band ? "folds":"body")})?.pivot == .zero else {
                        throw GameError.message("Incorrect passenger prop or hinge in "+key.name)
                    }
                }
                if key.name=="brassstaff" || key.name=="staffhand" {
                    let hand=key.name=="staffhand"
                    let parts:Set<String>=hand ? ["body","fingers","thumb"]:["body"]
                    guard key.level==0,m.triangles<=(hand ? 1300:840),m.parts.count==parts.count,
                          Set(m.parts.map(\.name))==parts,m.parts.first(where:{$0.name=="body"})?.pivot == .zero else {
                        throw GameError.message("Steel Valley staff or hand joint mismatch")
                    }
                }
                if key.name=="pennine" {
                    var pivots:[String:V3]=["body":.zero]
                    if key.level<2 {
                        for x:Float in [-1,1] {for z:Float in [-1,1] {for side:Float in [-1,1] {
                            let name=(x<0 ? "L":"R")+(z<0 ? "B":"F")+(side<0 ? "b":"f")
                            pivots[name]=V3(x*1.363,0.925,z*4.02+side*0.32)
                        }}}
                    }
                    guard (0...2).contains(key.level),m.triangles<=[8800,2900,560][key.level],
                          m.parts.count==pivots.count,Set(m.parts.map(\.name))==Set(pivots.keys),
                          m.parts.allSatisfy({distance($0.pivot,pivots[$0.name]!)<0.0001}) else {
                        throw GameError.message("Pennine Rail door pivots or geometry budget")
                    }
                }
                if key.name=="postplane" {
                    let joints=Dictionary(uniqueKeysWithValues:m.parts.map{($0.name,$0.pivot)})
                    guard joints.count==3,joints["body"] == .zero,let l=joints["propL"],let r=joints["propR"],
                          distance(l,V3(-2.26,2.18,1.86))<0.001,distance(r,V3(2.26,2.18,1.86))<0.001 else {
                        throw GameError.message("Post plane is missing its twin propellers")
                    }
                }
                if key.name=="pilotrib" {
                    guard m.parts.count==2,m.parts.contains(where:{$0.name=="body" && $0.pivot == .zero}),
                          m.parts.contains(where:{$0.name=="outboard" && distance($0.pivot,V3(0,0.46,-2.83))<0.001}) else {
                        throw GameError.message("Launch is missing its outboard")
                    }
                }
                if key.name.hasPrefix("cabin_") {
                    let joints=Dictionary(uniqueKeysWithValues:m.parts.map{($0.name,$0.pivot)})
                    guard joints["body"] == .zero,let rim=joints["wheel"],distance(rim,V3(0,-0.252,0.420))<0.0001 else {
                        throw GameError.message("Incorrect cabin joints on \(key.name)")
                    }
                }
                if let kind=Portrait(rawValue:key.name) {
                    let pivot=V3(0,1.50,-0.005)
                    let budget:Int
                    switch kind {
                    case .effie,.alec,.denise,.audrey,.hector:budget=2800
                    case .treve,.nance,.jory,.martin,.loveday:budget=2500
                    case .senga,.rafferty,.comfort,.reg,.imogen,.dace,.hedley,.halves:budget=2900
                    case .win,.keast:budget=2600
                    case .isla:budget=1720
                    default:budget=1500
                    }
                    guard m.triangles<=budget else {throw GameError.message("Portrait over budget • "+key.name)}
                    guard m.parts.count==3,
                          Set(m.parts.map(\.name))==["head","eyes","closed"],
                          m.parts.allSatisfy({distance($0.pivot,pivot)<0.0002}) else {
                        throw GameError.message("Incorrect eye or neck rig for \(key.name)")
                    }
                }
                if key.name=="cyclelid" || key.name=="cyclegrip" {
                    let helmet=key.name=="cyclelid"
                    let pivot:V3=helmet ? V3(0,1.5,-0.005):.zero
                    guard m.parts.count==1,m.parts[0].name==(helmet ? "head":"body"),
                          distance(m.parts[0].pivot,pivot)<0.0001,m.triangles<=(helmet ? 900:720) else {
                        throw GameError.message("Freehub kit needs its socket and triangle budget")
                    }
                }
                if let ceiling=Self.streetBudgets[key.name] {
                    var joints:[String:V3]=["body":.zero]
                    if key.name=="lantern" {
                        joints["feed"]=V3(0.228,1.70,0.247)
                        joints["take"]=V3(0.228,1.70,-0.247)
                    }
                    if key.name=="rushbox" {joints["shutter"]=V3(0,1.01,0.392)}
                    guard key.level<2,m.triangles<=(key.level==0 ? ceiling.0:ceiling.1),
                        m.parts.count==joints.count,Set(m.parts.map(\.name))==Set(joints.keys),
                        m.parts.allSatisfy({distance($0.pivot,joints[$0.name]!)<0.0001}) else {
                        throw GameError.message("Invalid joints or triangle budget for " + key.name)
                    }
                }
                if key.name=="gull" || key.name=="quaygull" {
                    let flying=key.name=="gull"
                    let limit=flying ? [1650,470,104]:[1380,350]
                    let left=V3(-1,1,1)
                    var axes:[String:V3]=["body":.zero,"head":flying ? GullRig.neck:GullRig.perch]
                    if flying {
                        axes["armR"]=GullRig.shoulder;axes["armL"]=GullRig.shoulder*left
                        axes["tipR"]=GullRig.wrist;axes["tipL"]=GullRig.wrist*left
                    }
                    guard limit.indices.contains(key.level),m.triangles<=limit[key.level],
                          m.parts.count==axes.count,Set(m.parts.map(\.name))==Set(axes.keys),
                          m.parts.allSatisfy({distance_squared($0.pivot,axes[$0.name]!)<1e-8}) else {
                        throw GameError.message("Invalid gull rig or triangle count")
                    }
                }
                if key.name=="kite" {
                    let axes:[String:V3]=["body":.zero,"main":V3(0,3.02,0),
                                          "tail":V3(0.32,2.80,-6.38),"eye":V3(0,0.56,2.25)]
                    guard (0...2).contains(key.level),m.triangles<=[6800,1650,320][key.level],
                          m.parts.count==axes.count,Set(m.parts.map(\.name))==Set(axes.keys),
                          m.parts.allSatisfy({distance_squared($0.pivot,axes[$0.name]!)<1e-8}) else {
                        throw GameError.message("Invalid observation aircraft rig or triangle count")
                    }
                }
                if key.name=="dyke" {
                    guard (0...1).contains(key.level),m.triangles<=[860,152][key.level],
                          m.parts.count==1,m.parts[0].pivot == .zero else {
                        throw GameError.message("Caithness dyke origin or triangle count")
                    }
                }
                if key.name=="coastbook" {
                    guard (0...2).contains(key.level),m.triangles<=[5000,990,170][key.level],
                          m.parts.count==2,m.parts.contains(where:{$0.name=="body" && $0.pivot == .zero}),
                          m.parts.contains(where:{$0.name=="bulb" && distance($0.pivot,V3(0,2.29,-0.14))<0.001}),
                          m.parts.allSatisfy({p in p.pieces.allSatisfy{($0.material == .lamp)==(p.name=="bulb")}}) else {
                        throw GameError.message("Coast book, lantern pivot or emissive batch")
                    }
                }
                if key.name=="plover" {
                    let points:[String:V3]=["body":.zero,"wheelB":V3(0,0.345,-0.535),
                        "wheelF":V3(0,0.345,0.535),"fork":V3(0,0.345,0.535),
                        "crank":V3(0,0.310,-0.110),"pedalR":V3(0.125,0.31,0.05),"pedalL":V3(-0.125,0.31,-0.27)]
                    let joints=Dictionary(uniqueKeysWithValues:m.parts.map{($0.name,$0.pivot)})
                    guard m.parts.count==points.count,m.triangles<=(key.level==0 ? 4200:1240),
                          points.allSatisfy({key,value in joints[key].map{distance($0,value)<0.0001}==true}) else {
                        throw GameError.message("Incorrect Freehub bicycle joint or triangle count")
                    }
                }
                let localActor=["wincopper","wincardy","keast","senga","rafferty","donnie","aggie","maryhill","comfort","reg","imogen","dace","hedley","treve","nance","jory","martin","loveday","denise","audrey","hector","effie","alec"].firstIndex(of:key.name)
                if let i=localActor {
                    guard (0...1).contains(key.level),m.triangles<=[[9000,1500],[4700,1300],[4900,1350],[5100,1200],[5100,1200],[3600,930],[3600,930],[3600,930],[5100,1200],[5100,1200],[5100,1200],[5150,1200],[5150,1200],[4200,1200],[4200,1200],[4200,1200],[4200,1200],[5100,1200],[5100,1200],[5100,1200],[5100,1200],[5100,1200],[5100,1200]][i][key.level],m.parts.count==13 else {
                        throw GameError.message("Check the figure budget for "+key.name)
                    }
                    if i==0 && key.level==0 {
                        let inks=[0x8a4a2b,0xb3653a,0xe39a62].map(rgb)
                        let discs=m.parts.flatMap(\.pieces).filter{inks.contains($0.color)}.reduce(0){$0+$1.faces.count}
                        guard discs==412*14 else {throw GameError.message("Win has lost a penny • "+String(discs)+" triangles")}
                    }
                }
                let outfit=["oilcloth","chequer","prince"].contains(key.name)
                if outfit && (m.triangles>4800 || m.parts.count != 13 || key.level != 0) {
                    throw GameError.message("Wardrobe rig exceeds the fitted level budget")
                }
                if outfit || key.name=="courier" || key.name.hasPrefix("walker") || localActor != nil {
                    let required=["body","torso","head","armL","armR","forearmL","forearmR",
                                  "thighL","shinL","shoeL","thighR","shinR","shoeR"]
                    let joints=Dictionary(uniqueKeysWithValues:m.parts.map{($0.name,$0.pivot)})
                    guard required.allSatisfy({joints[$0] != nil}) else {throw GameError.message("Incomplete rig for \(key.name)")}
                    for s in ["L","R"] {
                        guard let hip=joints["thigh"+s],let knee=joints["shin"+s],let ankle=joints["shoe"+s],
                              hip.y-knee.y>0.15,knee.y-ankle.y>0.15 else {
                            throw GameError.message("Short leg joint on \(key.name) side \(s)")
                        }
                    }
                }
                if key.name=="stag" || key.name=="hind" {
                    let joints=Dictionary(uniqueKeysWithValues:m.parts.map{($0.name,$0.pivot)})
                    guard joints["body"]==V3.zero,let neck=joints["neck"],let head=joints["head"],
                          head.y>neck.y+0.26 && neck.y>0.6 else {
                        throw GameError.message("Missing spine for \(key.name)")
                    }
                    for leg in ["lf","rf","lh","rh"] {
                        guard let hip=joints[leg],let knee=joints[leg+"_lower"],hip.y-knee.y>0.22,knee.y>0.26 else {
                            throw GameError.message("Incorrect leg joints on \(key.name) \(leg)")
                        }
                    }
                }
                all[key]=m
            }
        }
        assets=all
    }
}
struct ArtPaint {
    var paint=V3(repeating:1)
    var skin=rgb(0xae7150),hair=rgb(0x392b29),coat=rgb(0xf7a426),trousers=rgb(0x233745)
    var wall=rgb(0xcabf9c),stone=rgb(0xb09876),door=rgb(0x1a544b),slate=rgb(0x344754)
    var trim=rgb(0xf4efe2),accent=rgb(0xf4a12c)
    var car=false,lights=false,stop=false,response=false
    var clock:Float=0
    var bookBulb=false
    var trainHead=false
    var naturalStone=false
    var portrait=false
    var highland=false
    var beacon=false
    var blade=false
    var rooms=false
    var surface:Paint?
    var eaves:Float=0
    @inline(__always) func resolve(_ b:ArtBatch)->(V3,Paint) {
        var tint:V3
        switch b.channel {
        case 1:tint=paint
        case 2:tint=paint*0.664
        case 3:tint=paint*0.82+V3(repeating:0.18)
        case 4:tint=skin
        case 5:tint=hair
        case 6:tint=coat
        case 7:tint=trousers
        case 8:tint=wall
        case 9:tint=stone
        case 10:tint=door
        case 11:tint=slate
        case 12:tint=trim
        case 13:tint=accent
        default:tint=b.color
        }
        var material:Paint=naturalStone && b.material == .stone ? .crag:b.material
        if b.channel==4 || (portrait && (b.channel==8 || b.channel==9)) {material = .complexion}
        if let surface {
            if b.channel==8 && (material == .stone || material == .matte) {
                material=surface
            } else if b.channel==9 && material == .stone {
                material=surface == .flagstone || surface == .gritstone ? surface:.graniteBlock
            } else if b.channel==12 && material == .matte && surface == .limewash {
                material = .limewash
            }
        }
        if highland {
            if material == .leaf {material = .crown}
            if material == .matte && (b.channel==9 || b.channel==13) {material = .bark}
        }
        if beacon && material == .lamp {material = .belisha}
        if bookBulb && !lights && material == .lamp {material = .metal;tint=rgb(0x624f40)}
        if blade {
            if material == .glow {material = .neon}
            if material == .lit {material = .lightbox}
        }
        if trainHead && material == .tail {material = .trim}
        if car {
            if material == .window {material = .windscreen}
            if material == .lamp && !lights {material = .trim}
            if material == .tail {
                if !stop && !lights {material = .trim}
                if stop {tint=rgb(0xff3924)}
            }
            if response && material == .paint {material = .reflectiveInk}
            if material == .police {
                // Both banks use blue lenses. The old white centre could
                // disappear against a shop window in the opposite lane.
                let centre=tint.x>0.60
                if Int(clock*6.5).isMultiple(of:2)==centre {
                    material = .trim;tint=rgb(0x1238b3)
                } else {
                    tint=rgb(centre ? 0x135cff:0x042dff)
                }
            }
        }
        return (tint,material)
    }
}
// Only moving fittings enter the per-frame mesh. A streamed tile owns
// the pivot, paint and scale alongside the baked building it attaches to.
struct TurningPart {
    let part:ArtPart
    let base:Basis
    let paint:ArtPaint
    let turnsPerHour:Float
    var radiansPerSecond:Float=0
    var phase:Float=0

    func pose(_ hour:Float,_ seconds:Float,_ recording:(position:V2,yaw:Float)?=nil)->Basis {
        if part.name=="capsule" {
            let onAir=recording.map{distance_squared($0.position,xz(base.p))<0.12} ?? false
            return base.moved(part.pivot,onAir ? recording?.yaw ?? 0:0)
        }
        let angle=tau*turnsPerHour*hour+radiansPerSecond*seconds+phase
        return base.moved(part.pivot,0,0,angle)
    }
}
extension Mesh {
    // Both triangles of a rectangular window share identical bounds.
    // Keep a panel-local address on those vertices without changing the
    // on-disk format, Metal stride or the albedo used in reflection rays.
    // Signed normal.w tags the pane. Its magnitude carries the seed, column
    // count, number of storeys and top edge. The alpha byte carries U.
    private func pane(_ face:ArtFace,_ root:Basis,_ prototype:Vertex,_ office:Bool) {
        let low=simd_min(face.a,simd_min(face.b,face.c))
        let high=simd_max(face.a,simd_max(face.b,face.c))
        let dim=high-low,axis=dim.x>=dim.z ? 0:2
        guard dim.y>0.08,dim[axis]>0.06,abs(face.n.y)<0.12 else {
            for p in [face.a,face.b,face.c] {
                var corner=prototype
                corner.pos=root.at(p)
                v.append(corner)
            }
            return
        }
        let centre=root.at((low+high)*0.5)
        let hash=(Int(centre.x*4) &* 521) ^ (Int(centre.y*6) &* 73) ^ (Int(centre.z*4) &* 947)
        let columns=office ? clamp(Int((dim[axis]/3).rounded()),1,10):1
        let tall=office && dim.y>3.8
        let code=((hash&255)<<6) | ((columns-1)<<2) | (tall ? 2:0)
        func corner(_ p:V3)->Vertex {
            var out=prototype
            out.pos=root.at(p)
            out.normal.w = -Int16(1+code+(p.y>low.y+dim.y*0.5 ? 1:0))
            let u=sat((p[axis]-low[axis])/dim[axis])
            let flip=axis==0 ? face.n.z<0:face.n.x>0
            out.tint.w=UInt8(((flip ? 1-u:u)*255).rounded())
            return out
        }
        v.append(corner(face.a));v.append(corner(face.b));v.append(corner(face.c))
    }

    // This path shares colour and normal packing across each triangle. The
    // inverse transpose also handles lots with unequal width and depth.
    func drawPart(_ part:ArtPart,_ root:Basis,_ palette:ArtPaint) {
        let nx=root.x/max(1e-8,length_squared(root.x)),ny=root.y/max(1e-8,length_squared(root.y)),nz=root.z/max(1e-8,length_squared(root.z))
        for batch in part.pieces {
            let (color,paint)=palette.resolve(batch)
            let proto=Vertex(.zero,up,color,paint.rawValue)
            let glazed=palette.rooms && (paint == .window || paint == .office)
            let wall=paint.rawValue>=Paint.limewash.rawValue && paint.rawValue<=Paint.flagstone.rawValue
            let course=wall ? UInt8(clamp(palette.eaves*12,0,255)):0
            for face in batch.faces {
                let n=unit(nx*face.n.x+ny*face.n.y+nz*face.n.z)*32000
                var vertex=proto
                vertex.normal=SIMD4(Int16(n.x),Int16(n.y),Int16(n.z),32000)
                if glazed {pane(face,root,vertex,paint == .office);continue}
                if wall {
                    // Pack height above threshold in an unused component.
                    // Positive values keep this distinct from window IDs.
                    vertex.tint.w=course
                    for q in [face.a,face.b,face.c] {
                        vertex.pos=root.at(q)
                        vertex.normal.w=Int16(clamp((vertex.pos.y-root.p.y+2)*512,0,32000))
                        v.append(vertex)
                    }
                    continue
                }
                vertex.pos=root.at(face.a);v.append(vertex)
                vertex.pos=root.at(face.b);v.append(vertex)
                vertex.pos=root.at(face.c);v.append(vertex)
            }
        }
    }
    func drawModel(_ model:ArtModel,_ root:Basis,_ paint:ArtPaint) {
        for part in model.parts {drawPart(part,root.moved(part.pivot),paint)}
    }
}
