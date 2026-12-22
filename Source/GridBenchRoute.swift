import Foundation
import simd

/// Repeatable moving fixtures for an offscreen benchmark. Each one starts
/// from a fresh run and drives the existing simulation with ordinary input.
enum GridBenchSite:String,CaseIterable {
    case boulevard,h6,roof,level1,ground,forecourt,mooring

    var title:String {
        switch self {
        case .boulevard:return "Central H6 boulevard"
        case .h6:return "Meridian H6 approach"
        case .roof:return "Meridian roof"
        case .level1:return "Meridian level 1"
        case .ground:return "Meridian ground and H6 return"
        case .forecourt:return "Comfort Zone forecourt"
        case .mooring:return "Long Stay mooring garden"
        }
    }
    var hour:Float {
        switch self {
        case .boulevard,.h6,.roof,.level1,.ground:return 22.4
        case .forecourt:return 15.9
        case .mooring:return 19.1
        }
    }
    var rain:Float {
        switch self {
        case .boulevard,.h6,.roof,.level1,.ground:return 0.84
        case .forecourt:return 0.06
        case .mooring:return 0.21
        }
    }

    func make(_ game:Game)throws->GridBenchRoute {
        game.automatic=false
        game.routeEnabled=false
        game.showIntro=0
        game.weather = .fixed
        game.overrideHour=hour
        game.state.hours=hour
        game.state.wet=rain
        game.state.precipitation=rain

        switch self {
        case .boulevard,.h6:
            let x:Float=self == .boulevard ? 5483.0:5769.0
            let near=game.world.nearest(V2(x,8620))
            guard game.world.roads.indices.contains(near.id) else {
                throw GameError.message(title+" • H6 approach missing")
            }
            let road=game.world.roads[near.id]
            let reverse=near.f.x<0
            let start=reverse ? road.meters-near.along:near.along
            let last=min(road.meters-7,start+(self == .boulevard ? 140:85))
            guard road.code=="H6",last-start>66 else {
                throw GameError.message(title+" • expected H6 at \(near.pos), found \(road.code) from \(road.a) to \(road.b) with \(last-start) m ahead")
            }
            let cap:Float=self == .boulevard ? 16:13
            var trail=Trail(title,cap)
            for m in stride(from:start,through:last,by:0.75) {
                trail.append(road.sample(m,reverse:reverse,offset:-road.style.lane).p)
            }
            trail.plan()
            return try roadGame(game,trail,cap*0.68)

        case .forecourt:
            let z=ComfortZone.centre
            let start=z+V2(0,1.51)
            let approach=z+V2(0,-17.8)
            let b=z+V2(0,-23.1),c=V2(5814.1,8832.41),merge=V2(5821.4,8832.41)
            var trail=Trail(title,8)
            trail.append(start)
            trail.append(approach)
            for i in 1...20 {
                let t=Float(i)/20,u=1-t
                trail.append(approach*(u*u*u)+b*(3*u*u*t)+c*(3*u*t*t)+merge*(t*t*t))
            }
            trail.append(V2(5844,merge.y))
            trail.plan()
            return try roadGame(game,trail,5.8)

        case .roof,.level1,.ground:
            let bay=DemoWheel.bay(.rooftop)
            game.enter(Parked(id:CairnSix.Demonstrator.rooftop.rawValue,p:bay.pose.p,yaw:bay.yaw,
                              model:.cairn,color:CairnSix.factoryColour,storey:bay.pose.support))
            game.state.visitor=VisitorPass()
            let goal:MultiStorey.Support = .deck(self == .roof ? 2:self == .level1 ? 1:0)
            var pilot=GridBenchRoute.deck(DemoWheel(start:.rooftop,route:.closeTicket))
            // Rehearse the drive to the requested floor before timing.
            // Neither the car nor its support is assigned during descent.
            var ticks=0
            while game.state.storey != goal && ticks<4200 {
                try pilot.step(game)
                ticks+=1
            }
            guard game.state.storey==goal else {
                throw GameError.message(title+" • did not reach the starting floor")
            }
            return pilot

        case .mooring:
            let points=[LongStay.at(-28.46,9.0),LongStay.at(-28.46,1.1),
                        LongStay.at(-28.46,-12.29),MooringGarden.southGate]
            game.state.pos=points[0]
            game.state.yaw=yawOf(points[1]-points[0])
            game.refresh()
            let pilot=RoadTest(game,part:"intro")
            pilot.actions=points.dropFirst().map{.walk($0,0.32)}
            return .road(pilot)
        }
    }

    private func roadGame(_ game:Game,_ trail:Trail,_ starting:Float)throws->GridBenchRoute {
        guard trail.path.count>2 else {throw GameError.message(title+" • insufficient drive samples")}
        let p=trail.path[0],yaw=yawOf(trail.path[1]-p)
        game.enter(Parked(id:9799,p:p,yaw:yaw,model:.hatch,color:0xd5e3df))
        game.state.speed=starting
        game.refresh()
        let pilot=RoadTest(game,part:"intro")
        pilot.actions=[.drive(trail)]
        return .road(pilot)
    }
}

enum GridBenchRoute {
    case deck(DemoWheel)
    case road(RoadTest)

    mutating func step(_ game:Game)throws {
        let input:Control
        switch self {
        case .deck(var pilot):
            input=pilot.control(game.state)
            guard !pilot.lineLost else {
                throw GameError.message("Grid benchmark lost the deck path at \(game.state.pos)")
            }
            self = .deck(pilot)
        case .road(let pilot):
            input=pilot.finished ? Control(brake:true):pilot.tick(game)
            if let issue=pilot.issue {throw GameError.message(issue)}
        }
        game.step(1/60,input)
        guard game.mode == .street else {
            throw GameError.message("Grid benchmark left the street at \(game.state.pos)")
        }
    }
}
