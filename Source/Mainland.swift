import Foundation
import simd

// Original road atlas in game metres. +x east, +z north. Control points encode
// the journey and junction topology, not survey coordinates or real distances.
extension Network {
    func createMainland(){
        regions = [
            Region(start:-500,name:"Cornwall",district:"The Lizard",grass:0x91ae54,accent:0xf89a4d,relief:13,forest:0.55),
            Region(start:2500,name:"Devon",district:"Dartmoor",grass:0x7ba555,accent:0xf5bb66,relief:32,forest:0.84),
            Region(start:4410,name:"Wessex",district:"Salisbury Plain",grass:0xc2bb5f,accent:0xd29f54,relief:19,forest:0.36),
            Region(start:6290,name:"Oxfordshire",district:"Vale of White Horse",grass:0x8fac58,accent:0xdeb878,relief:13,forest:0.76),
            Region(start:7850,name:"Buckinghamshire",district:"Milton Keynes",grass:0x81a863,accent:0x65c4c9,relief:6,forest:0.60),
            Region(start:9660,name:"The Midlands",district:"The M1",grass:0x96ac5d,accent:0xe5a55a,relief:17,forest:0.54),
            Region(start:12800,name:"Yorkshire",district:"Steel Valley",grass:0x89a15d,accent:0xd46b41,relief:38,forest:0.64),
            Region(start:15900,name:"North Yorkshire",district:"The Dales",grass:0x90a456,accent:0xb490c6,relief:53,forest:0.32),
            Region(start:17930,name:"Cumbria",district:"North Pennines",grass:0x789456,accent:0xc68d74,relief:65,forest:0.58),
            Region(start:20250,name:"Scotland",district:"Southern Uplands",grass:0x84965d,accent:0x8a9fbb,relief:50,forest:0.78),
            Region(start:22600,name:"Central Scotland",district:"The Forth Valley",grass:0x73955a,accent:0xbf7058,relief:27,forest:0.84),
            Region(start:25400,name:"Perthshire",district:"Highland Line",grass:0x879558,accent:0xd88847,relief:63,forest:1.15),
            Region(start:27800,name:"Highlands",district:"Cairngorms",grass:0x99834f,accent:0xae819d,relief:102,forest:0.58),
            Region(start:31300,name:"Highlands",district:"Easter Ross",grass:0x829956,accent:0x8db4ab,relief:60,forest:0.72),
            Region(start:34000,name:"Caithness",district:"North Coast",grass:0x98a062,accent:0xd7a279,relief:20,forest:0.18)
        ]
        typealias J=Junction
        let south=[
            J("lizard",0,0,"A3083",.lane), J("green",0,145,"A3083",.lane),
            J("field",52,290,"A3083",.lane),J("cove",20,420,"A3083",.lane),
            J("church",-112,554,"A3083",.lane),J("downs",-128,743,"A3083",.lane),
            J("helston",-35,945,"A394",.urban,19),J("penryn",165,1120,"A39"),
            J("truro",382,1320,"A39",.urban,21),J("carland",407,1550,"A30"),
            J("bodmin",705,1830,"A30"),J("tor",955,1940,"A30"),
            J("minions",1105,2150,"A30"),J("tamar",1370,2460,"A30"),
            J("oke",1510,2770,"A30"),J("moor",1690,2900,"A30"),
            J("exeter",2030,3170,"A30",.primary,24),J("honiton",2260,3370,"A30"),
            J("blackdown",2380,3630,"A303"),J("ilminster",2690,3870,"A303"),
            J("hay",2970,3970,"A303"),J("mere",3340,4260,"A303"),
            J("winter",3510,4540,"A303"),J("stones",3880,4700,"A303"),
            J("amesbury",4150,4860,"A338",.primary,20),J("bourne",4190,5140,"A338"),
            J("marl",4080,5400,"A346"),J("swindon",3950,5790,"A420"),
            J("vale",4090,6090,"A420"),J("white",4400,6260,"A420"),
            J("oxford",4670,6620,"A34",.primary,24),J("wood",4680,6940,"A34"),
            J("bicester",4910,7240,"A4421"),J("bucks",5050,7600,"A421"),
            J("bottled",5310,7860,"A421"),J("mkEntry",5430,8030,"V6",.avenue),
            J("h8",5430,8200,"V6",.avenue,24),J("h7",5430,8410,"V6",.avenue,25),
            J("h6",5430,8620,"V6",.avenue,24),J("h5",5430,8830,"V6",.avenue,25),
            J("h4",5430,9040,"V6",.avenue,24),J("mkExit",5430,9220,"A5",.avenue),
            J("newport",5620,9470,"M1",.motorway),J("northampton",5580,9920,"M1",.motorway),
            J("watford",5300,10490,"M1",.motorway),J("leicester",5220,11060,"M1",.motorway),
            J("soar",5300,11580,"M1",.motorway),J("nottingham",5320,12050,"M1",.motorway),
            J("sherwood",5160,12530,"M1",.motorway),J("mills",5050,12950,"A61"),
            J("sheffield",4860,13260,"A61",.urban,22),J("don",4860,13530,"A61",.urban),
            J("furnace",4780,13770,"A61",.urban),J("steel",4820,14040,"M1",.motorway),
            J("barnsley",5030,14400,"M1",.motorway),J("wakefield",4930,14820,"M1",.motorway),
            J("leeds",4900,15270,"A1(M)",.motorway),J("wetherby",5090,15640,"A1(M)",.motorway)
        ]
        let north=[
            J("ripon",4990,16080,"A1(M)",.motorway),J("valeN",4730,16500,"A1(M)",.motorway),
            J("scotch",4720,16930,"A66",.primary,26),J("greta",4490,17160,"A66"),
            J("bowes",4190,17330,"A66"),J("stainmore",3950,17680,"A66"),
            J("summit",3660,17850,"A66"),J("kirkby",3440,18100,"A66"),
            J("eden",3140,18320,"A66"),J("penrith",2850,18440,"M6",.primary,22),
            J("m6",2700,18750,"M6",.motorway),J("carlisle",2730,19410,"M6",.motorway),
            J("esk",2660,19880,"M6",.motorway),J("gretna",2420,20250,"A74(M)",.motorway),
            J("lockerbie",2140,20640,"A74(M)",.motorway),J("moffat",2070,21120,"A74(M)",.motorway),
            J("beattock",1770,21500,"M74",.motorway),J("clyde",1510,22040,"M74",.motorway),
            J("hamilton",1170,22490,"M73",.motorway),J("glasgow",1140,22920,"M80",.motorway),
            J("kilsyth",1360,23320,"M80",.motorway),J("stirling",1570,23760,"A9"),
            J("dunblane",1510,24130,"A9"),J("gleneagles",1870,24530,"A9"),
            J("perth",2170,24830,"A9",.primary,23),J("tay",2070,25190,"A9"),
            J("dunkeld",2190,25540,"A9"),J("pitlochry",2020,25940,"A9",.urban),
            J("killie",1880,26200,"A9"),J("blair",1620,26470,"A9"),
            J("glen",1410,26750,"A9"),J("garry",1510,27070,"A9"),
            J("drum",1390,27360,"A9"),J("pass",1140,27620,"A9"),
            J("dal",980,27950,"A9"),J("loch",1020,28220,"A9"),
            J("king",850,28560,"A9"),J("newton",940,28890,"A9"),
            J("spey",1210,29210,"A9"),J("aviemore",1280,29550,"A9"),
            J("forest",1140,29910,"A9"),J("slochd",1250,30290,"A9"),
            J("moy",1090,30570,"A9"),J("ness",800,30930,"A9",.urban,24),
            J("inverness",800,31200,"A9"),J("kessock",800,31430,"A9"),
            J("black",660,31780,"A9"),J("cromarty",700,32160,"A9"),
            J("tain",1030,32550,"A9"),J("dornoch",1110,32960,"A9"),
            J("brora",1340,33280,"A9"),J("helmsdale",1620,33620,"A9"),
            J("berriedale",1840,33840,"A9",.lane),J("hair",1760,33960,"A9",.lane),
            J("braes",1900,34090,"A9"),J("lybster",2070,34260,"A99"),
            J("wick",2370,34520,"A99",.urban),J("keiss",2380,34830,"A99",.lane),
            J("groats",2450,35150,"A836",.lane),J("gills",2140,35310,"A836",.lane),
            J("mey",1820,35370,"A836",.lane),J("dunnet",1510,35450,"B855",.lane),
            J("brough",1530,35620,"B855",.lane),J("moorN",1410,35790,"B855",.lane),
            J("pool",1470,35950,"B855",.lane),J("cairn",1370,36130,"B855",.lane),
            J("head",1400,36310,"B855",.quay)
        ]
        buildTrunk(south+north)
        makeCornwall()
        makeGrid()
        makeNorth()
        makeTowns()
    }
    func makeCornwall(){
        branch("green","church",.lane,"KYNANCE", [V2(-94,170),V2(-227,225),V2(-271,354),V2(-220,462)],name:"surf")
        branch("surf1","surf2",.quay,"SLIPWAY",[V2(-291,208),V2(-345,227),V2(-360,300)],name:"jetty")
        branch("field","helstone",.lane,"COAST RD",[V2(201,291),V2(310,368),V2(267,493),V2(315,634),V2(248,770),V2(108,827)],name:"east")
        // Old Tin Road gives way to the B3297 at Wendron. One flared
        // approach feeds the roundabout instead of two overlapping arms.
        node("wendron",V2(-149,992))
        branch("downs","wendron",.trail,"OLD TIN RD",[V2(-296,716),V2(-346,835),V2(-268,946)],name:"tin")
        curve("wendron","helstonw",.lane,"B3297",unit(V2(0.5,-0.86)),unit(V2(1,0.19)))
        branch("wendron","trurow",.lane,"B3297",[V2(-137,1104),V2(-72,1244),V2(61,1357),V2(244,1391)],name:"croft")
        branch("penryn","truroe",.quay,"HARBOUR",[V2(276,1040),V2(449,1070),V2(529,1154),V2(494,1272)],name:"quay")
        branch("truroe","bodmin",.primary,"A390",[V2(668,1280),V2(840,1410),V2(888,1650)],name:"clay")
        branch("carland","minions",.lane,"B3274",[V2(313,1653),V2(422,1872),V2(689,2096),V2(888,2210)])
        branch("tor","tamar",.trail,"GRANITE WAY",[V2(1084,1804),V2(1290,1875),V2(1422,2120),V2(1479,2303)])
        branch("oke","exeterw",.lane,"B3212",[V2(1412,3007),V2(1465,3206),V2(1740,3286)])
        branch("exetere","ilminster",.primary,"A35",[V2(2280,3087),V2(2530,3175),V2(2690,3360),V2(2610,3610)])
        branch("mere","amesburyw",.lane,"B3083",[V2(3270,4480),V2(3430,4820),V2(3720,4970),V2(3940,4995)])
        branch("stones","amesburye",.trail,"DROVE",[V2(3960,4515),V2(4250,4550),V2(4370,4710)])
        branch("bourne","swindon",.primary,"A4",[V2(4380,5320),V2(4460,5590),V2(4270,5820)])
        branch("white","oxfordw",.urban,"BOTLEY RD",[V2(4350,6430),V2(4410,6580),V2(4510,6670)])
        branch("oxforde","bicester",.urban,"A41",[V2(4820,6630),V2(4920,6800),V2(5000,7060)])
        // Join the western end of H8. The direct chord used to cross
        // the planted centre of the V5 circle.
        node("park0",V2(5000,8200))
        branch("bucks","park0",.lane,"B4033",[V2(4900,7830),V2(4920,8050),V2(4980,8120)],name:"bway")
    }
    func makeGrid(){
        // H roads run east-west and V roads north-south. All 15 circles
        // have independent clockwise quarter arcs, including the side roads.
        for (i,h) in ["h8","h7","h6","h5","h4"].enumerated() {
            let z=8200+Float(i)*210
            let west="v5"+h,east="v7"+h
            round(west,V2(5190,z),20);round(east,V2(5670,z),20)
            rings(west);rings(east)
            let hcode=h.uppercased()
            link(west+"e",h+"w",.avenue,hcode)
            link(h+"e",east+"w",.avenue,hcode)
            if i>0 {
                let prev="h"+String(9-i)
                for v in ["v5","v7"] {link(v+prev+"n",v+h+"s",.avenue,v.uppercased())}
            }
            for (idx,x) in [Float(5000),5860].enumerated(){
                let key=(idx==0 ? "park":"canal")+String(i)
                node(key,V2(x,z))
                link(idx==0 ? west+"w":east+"e",key,.urban,hcode)
                if i>0 {link((idx==0 ? "park":"canal")+String(i-1),key,.urban,idx==0 ? "V4":"V8")}
            }
        }
        branch("mkEntry","v5h8s",.urban,"SAXON",[V2(5290,8000),V2(5190,8070)])
        branch("mkEntry","v7h8s",.urban,"GRAFTON",[V2(5580,7980),V2(5670,8090)])
        branch("v5h4n","mkExit",.urban,"A5",[V2(5190,9160),V2(5280,9230)])
        branch("v7h4n","newport",.avenue,"M1 J14",[V2(5670,9230),V2(5780,9350)])
        branch("park1","park3",.urban,"ESTATE",[V2(4830,8440),V2(4760,8610),V2(4820,8800)])
        branch("canal1","canal3",.urban,"MARINA",[V2(6040,8410),V2(6090,8630),V2(6020,8830)])
    }
    func makeNorth(){
        branch("northampton","leicester",.primary,"A5199",[V2(5380,9990),V2(5090,10290),V2(4940,10610),V2(4980,10920)])
        branch("soar","sherwood",.urban,"A52",[V2(5510,11650),V2(5610,11830),V2(5620,12100),V2(5480,12330)])
        branch("mills","steel",.motorway,"M1",[V2(5250,13200),V2(5260,13630),V2(5100,13990)],name:"bypass")
        branch("sheffieldw","furnace",.urban,"WEST ST",[V2(4680,13260),V2(4520,13360),V2(4510,13550),V2(4590,13770)],name:"mill")
        branch("sheffielde","steel",.urban,"A6178",[V2(5010,13260),V2(5110,13440),V2(5040,13690),V2(5020,13860)],name:"foundry")
        branch("mill2","don",.urban,"RIVER ST",[V2(4700,13540)],name:"work")
        link("don","foundry1",.urban,"QUAY ST")
        link("furnace","foundry2",.urban,"FORGE RD")
        branch("mill3","barnsley",.lane,"A629",[V2(4430,14010),V2(4490,14220),V2(4760,14400)])
        branch("wakefield","wetherby",.urban,"A61",[V2(4760,14900),V2(4640,15110),V2(4600,15380),V2(4750,15570),V2(4930,15600)],name:"leedsW")
        link("leedsW2","leeds",.urban,"A64")
        branch("ripon","scotchw",.lane,"B6271",[V2(4720,16060),V2(4470,16220),V2(4350,16540),V2(4420,16830)])
        branch("scotche","stainmore",.primary,"A67",[V2(4930,17020),V2(4960,17370),V2(4710,17620),V2(4410,17760),V2(4100,17840)])
        branch("bowes","eden",.trail,"HIGH PASS",[V2(4060,17140),V2(3770,17240),V2(3580,17470),V2(3400,17550),V2(3150,17810),V2(3220,18050)],name:"ridge")
        branch("kirkby","penrithe",.lane,"B6542",[V2(3430,18370),V2(3320,18570),V2(3100,18640)])
        branch("penrithw","carlisle",.lane,"A6",[V2(2520,18380),V2(2350,18600),V2(2370,18970),V2(2490,19280)])
        branch("carlisle","gretna",.primary,"B721",[V2(2920,19590),V2(2940,19880),V2(2770,20140)])
        branch("gretna","moffat",.primary,"A75",[V2(1990,20180),V2(1690,20320),V2(1580,20640),V2(1760,20980)],name:"solway")
        branch("solway1","solway2",.quay,"PORT",[V2(1410,20210),V2(1190,20250),V2(1200,20430)],name:"port")
        branch("hamilton","kilsyth",.urban,"A8",[V2(910,22590),V2(690,22770),V2(680,23040),V2(870,23240),V2(1130,23360)],name:"west")
        branch("west1","glasgow",.avenue,"CLYDESIDE",[V2(910,22910)])
        branch("stirling","perthw",.primary,"A84",[V2(1290,23950),V2(1200,24270),V2(1420,24690),V2(1780,24930)])
        branch("perthe","dunkeld",.urban,"A93",[V2(2420,24880),V2(2490,25170),V2(2340,25450)])
        branch("dunkeld","blair",.lane,"B8079",[V2(1980,25510),V2(1730,25670),V2(1460,25820),V2(1370,26120)],name:"birks")
        branch("glen","pass",.trail,"OLD A9",[V2(1170,26740),V2(1000,26950),V2(1080,27160),V2(975,27410)],name:"old")
        branch("dal","newton",.lane,"LOCH RD",[V2(1190,28030),V2(1370,28280),V2(1360,28580),V2(1110,28750)],name:"water")
        branch("spey","slochd",.lane,"B970",[V2(1440,29200),V2(1640,29450),V2(1550,29730),V2(1600,30010)])
        branch("nessw","black",.urban,"A862",[V2(540,30900),V2(350,31070),V2(310,31410),V2(430,31690)])
        branch("nesse","inverness",.urban,"HARBOUR",[V2(1020,30930),V2(1100,31090),V2(1020,31230)])
        branch("black","tain",.lane,"B9176",[V2(420,31960),V2(460,32220),V2(720,32540)])
        branch("dornoch","helmsdale",.lane,"B9168",[V2(880,33120),V2(910,33410),V2(1190,33640)])
        branch("lybster","dunnet",.primary,"A9 / A836",[V2(1880,34480),V2(1650,34550),V2(1400,34840),V2(1200,35120),V2(1290,35350)],name:"thurso")
        branch("groats","gills",.quay,"PIER RD",[V2(2480,35270),V2(2390,35350),V2(2260,35370)],name:"orkney")
        branch("brough","pool",.trail,"PEAT TRACK",[V2(1690,35660),V2(1750,35880),V2(1650,35990)])
        ports=[
            Crossing(port:"Solway freight",destination:"Northern Ireland",from:nodes["port1"]!,scene:"belfast",installed:false),
            Crossing(port:"North coast pier",destination:"Orkney",from:nodes["orkney1"]!,scene:"orkney",installed:false),
            Crossing(port:"Penryn quay",destination:"Isles of Scilly",from:nodes["quay1"]!,scene:"scilly",installed:false)
        ]
    }
    func makeTowns(){
        func add(_ key:String,_ name:String,_ radius:Float,_ type:Int=0) {
            let p=nodes[key] ?? circles.first{$0.id==key}!.center
            towns.append(Town(name:name,p:p,radius:radius,kind:type,node:key))
        }
        add("green","The Lizard",103)
        add("jetty1","Kynance",102)
        add("helston","Helston",162)
        add("penryn","Penryn",114)
        add("quay1","Falmouth",142)
        add("truro","Truro",220,1)
        add("bodmin","Bodmin",132)
        add("oke","Okehampton",115)
        add("exeter","Exeter",246,1)
        add("honiton","Honiton",106)
        add("mere","Mere",90)
        add("amesbury","Amesbury",142)
        add("swindon","Swindon",195,1)
        add("oxford","Oxford",250)
        add("bicester","Bicester",140)
        add("h6","Milton Keynes",736,2)
        add("newport","Newport Pagnell",146)
        add("northampton","Northampton",192,1)
        add("leicester","Leicester",271,1)
        add("nottingham","Nottingham",346,3)
        add("don","Sheffield",509,3)
        add("barnsley","Barnsley",150,3)
        add("wakefield","Wakefield",169,3)
        add("leeds","Leeds",386,1)
        add("ripon","Ripon",132)
        add("scotch","Scotch Corner",106)
        add("bowes","Bowes",119)
        add("kirkby","Kirkby Stephen",139)
        add("penrith","Penrith",190)
        add("carlisle","Carlisle",225,3)
        add("gretna","Gretna",171)
        add("port1","Solway Pier",130,3)
        add("lockerbie","Lockerbie",142)
        add("glasgow","Glasgow",542,1)
        add("stirling","Stirling",212)
        add("perth","Perth",255,3)
        add("dunkeld","Dunkeld",92,4)
        add("pitlochry","Pitlochry",188,4)
        add("blair","Blair Atholl",92,4)
        add("king","Kingussie",97,4)
        add("aviemore","Aviemore",135,4)
        add("inverness","Inverness",380,1)
        add("tain","Tain",126,4)
        add("brora","Brora",98,4)
        add("helmsdale","Helmsdale",120,4)
        add("wick","Wick",212,4)
        add("groats","John o’ Groats",120,4)
        add("thurso3","Thurso",112,4)
        add("dunnet","Dunnet",87,4)
    }
}
