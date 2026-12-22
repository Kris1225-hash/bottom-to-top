import simd

enum PaperKind {
    case box, kiosk

    var size:V3 {
        switch self {
        case .box:return V3(0.78,1.36,0.58)
        case .kiosk:return V3(2.74,2.75,1.87)
        }
    }

    var readerDistance:Float {size.z*0.5+0.92}
}

struct PaperPlace {
    let id:Int
    let p:V2
    let yaw:Float
    let h:Float
    let area:String
    let kind:PaperKind
    let board:V2?
    let boardHeight:Float?

    var box:OBB {OBB(p,xz(kind.size),yaw)}
    var stand:V2 {p+dir(yaw)*kind.readerDistance}
    var boardBox:OBB? {board.map{OBB($0,V2(0.603,0.48),yaw)}}
}

enum PaperRoute {
    static let wallType=15

    /// Fixed addresses keep each round in place across world regeneration.
    static func places(_ c:Catalog)->[PaperPlace] {
        let districts=Set(c.world.districts.map(\.id))
        return addresses.flatMap {area,list -> [PaperPlace] in
            let district=area == "belfast" ? "antrim":area
            if ["belfast","orkney","scilly"].contains(area),!districts.contains(district) {return []}
            return list.map {item in
                PaperPlace(id:item.id,p:item.p,yaw:item.yaw,h:c.contactY(item.p),
                           area:area,kind:item.kind,board:item.board,boardHeight:item.board.map(c.contactY))
            }
        }
    }

    private struct Address {
        let id:Int
        let p:V2
        let yaw:Float
        let kind:PaperKind
        let board:V2?

        init(_ id:Int,_ p:V2,_ yaw:Float,_ kind:PaperKind,_ board:V2?=nil) {
            self.id=id;self.p=p;self.yaw=yaw;self.kind=kind;self.board=board
        }
    }

    private static let addresses:[(String,[Address])]=[
        ("lizard",[
            Address(101,V2(-8.40,9.75),1.55006,.box), // last stop pub
            Address(102,V2(-8.00,22.59),1.53141,.box,V2(-7.88,21.41)), // lizard phone
            Address(103,V2(16.05,48.35),-1.62752,.box), // southwave studio
            Address(104,V2(-226.75,236.00),-2.25962,.box), // tide fm
            Address(105,V2(-343.50,241.25),-2.12236,.box), // kynance wharf
        ]),
        ("truro",[
            Address(201,V2(371.53,1437.11),1.61329,.kiosk,V2(371.92,1439.28)), // truro record shop
            Address(202,V2(365.00,1568.25),0.62137,.box,V2(366.00,1567.62)), // cathedral turn
            Address(203,V2(434.00,1074.50),2.74848,.box,V2(432.94,1073.98)), // penryn ferry
            Address(204,V2(162.75,1107.25),-0.66324,.box), // penryn high street
        ]),
        ("west",[
            Address(301,V2(2132.57,3303.77),2.73532,.box), // red soil
            Address(302,V2(4867.85,7167.48),-0.86704,.box), // bicester workshop
            Address(303,V2(3943.25,5804.25),1.66729,.box), // swindon high street
            Address(304,V2(4659.13,6694.20),1.51576,.box), // oxford cloister walk
        ]),
        ("mk",[
            Address(401,V2(5540.25,8424.25),3.14159,.kiosk,V2(5538.09,8424.18)), // the centre plaza
            Address(402,V2(5869.81,8547.72),-1.57080,.box), // cod shop
            Address(403,V2(5440.50,8926.00),-1.57080,.box), // v6 auto
            Address(404,V2(6065.00,8738.75),1.27005,.box), // marina north footway
        ]),
        ("yorkshire",[
            Address(501,V2(4874.06,13415.93),-1.53816,.kiosk,V2(4874.06,13418.09)), // picture palace
            Address(502,V2(4853.07,13337.17),1.61763,.box), // kelham street
            Address(503,V2(4779.94,13927.29),2.13811,.box), // steel end forecourt
            Address(504,V2(4918.75,14814.75),0.78714,.box), // wakefield
        ]),
        ("cumbria",[
            Address(601,V2(1210.25,20244.75),-2.48182,.kiosk,V2(1208.50,20246.02)), // solway ferry
            Address(602,V2(2828.08,18556.41),-2.10732,.box), // penrith garage
            Address(603,V2(4425.75,17191.40),0.48896,.box), // greta
            Address(604,V2(2742.75,19408.50),-0.73141,.box), // carlisle
        ]),
        ("glasgow",[
            Address(701,V2(930.00,22713.84),3.13123,.kiosk,V2(927.84,22713.75)), // canting south loft
            Address(702,V2(1022.00,23046.25),1.69353,.box,V2(1021.92,23045.07)), // slipway turntable
            Address(703,V2(1122.00,22929.75),3.13573,.box), // glasgow union
            Address(704,V2(1579.00,23768.25),-1.48259,.box), // stirling high street
            Address(705,V2(2150.85,24969.00),-1.96248,.box), // the bothy
        ]),
        ("highlands",[
            Address(801,V2(791.75,31212.75),1.57080,.box), // inverness centre
            Address(802,V2(1992.48,25978.69),1.12982,.box), // pitlochry
            Address(803,V2(2181.00,25554.25),1.49255,.box), // dunkeld high street
            Address(804,V2(1267.07,29573.67),1.37478,.box), // spey service
        ]),
        ("wick",[
            Address(901,V2(2366.35,34533.41),1.95964,.box), // wick studio
            Address(902,V2(2402.00,35356.00),-2.69153,.box,V2(2400.91,35356.45)), // north coast pier
            Address(903,V2(1205.25,35135.75),-1.69143,.box), // thurso high street
            Address(904,V2(1392.75,36301.25),1.63879,.box), // headland
        ]),
        ("belfast",[
            Address(1001,V2(-7216.50,10191.00),0.08964,.kiosk,V2(-7218.65,10191.26)), // titanic quarter
            Address(1002,V2(-7397.25,10366.50),0.11630,.box), // press run
            Address(1003,V2(-7298.50,11096.50),-1.33971,.box), // carrickfergus
            Address(1004,V2(-7318.50,13110.50),0.08865,.box,V2(-7317.32,13110.46)), // larne news desk
        ]),
        ("orkney",[
            Address(1101,V2(-14886.25,32049.25),3.00295,.box,V2(-14887.41,32049.02)), // st margaret’s ferry
            Address(1102,V2(-14623.75,33092.25),0.29782,.box), // burray
            Address(1103,V2(-15351.00,35815.00),1.50405,.kiosk,V2(-15350.79,35812.85)), // kirkwall cathedral
            Address(1104,V2(-15371.25,35998.50),-0.49029,.box), // kirkwall harbour
        ]),
        ("scilly",[
            Address(1201,V2(-22221.50,1088.25),-3.08967,.kiosk,V2(-22223.66,1088.29)), // hugh town quay
            Address(1202,V2(-22098.25,1086.25),3.06570,.box), // florist
            Address(1203,V2(-21657.75,1021.50),2.28581,.box), // old town shops
            Address(1204,V2(-21239.75,684.25),-3.02463,.box), // air freight
        ]),
    ]

    static func installWalls(_ places:[PaperPlace],in c:Catalog) {
        for place in places {
            c.addWall(place.box,place.kind.size.y,place.h,wallType,solid:place.kind == .kiosk)
            if let board=place.boardBox,let h=place.boardHeight {
                c.addWall(board,1.01,h,wallType)
            }
        }
    }
}
