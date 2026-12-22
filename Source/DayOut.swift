import Foundation
import simd

/// Starting positions for a fresh road book. Mission vehicles and equipment
/// still come from the ordinary acceptance or borrowing interactions.
enum DayTicket {
    struct Starter {
        let p:V2
        let yaw:Float
        let model:Vehicle
        init(_ x:Float,_ z:Float,_ yaw:Float,_ model:Vehicle = .hatch) {
            p=V2(x,z);self.yaw=yaw;self.model=model
        }
    }
    struct Stop {
        let feet:V2
        let hour:Float
        let weatherClock:Float
        let starter:Starter?
        init(_ x:Float,_ z:Float,_ hour:Float,_ weatherClock:Float,_ starter:Starter?=nil) {
            feet=V2(x,z);self.hour=hour;self.weatherClock=weatherClock;self.starter=starter
        }
    }

    // Positions are in world metres. The existing nearby car serves Dead
    // air, Borrowed time and both timed starts. The bicycle, bus and launch
    // stay with their contacts, as do the two story crews' escape cars.
    private static let stops:[Stop]=[
        Stop(-8.804,13.096,8.45,0),                                      // 0 Dead air
        Stop(373.683,1422.704,17.85,26),                                 // 1 Borrowed time
        Stop(4154.989,4959.413,12.15,0),                                 // 2 Chalk run
        Stop(5419,8280.55,14.40,180,Starter(5415.6,8277,0)),              // 3 Grid failure
        Stop(4853.145,13349.966,17.68,95,Starter(4849.825,13351.597,0.05159)), // 4 Hot metal
        Stop(4426.636,17190.640,10.60,225,Starter(4426.097,17186.385,-1.07511,.rally)), // 5 High water
        Stop(1997.069,25969.590,8.70,120,Starter(1995.38,25967.076,-0.44141)), // 6 The quiet mile
        Stop(2372.791,34549.900,15.70,225,Starter(2370.12,34550.062,0.28539)), // 7 One last signal
        Stop(-7395,10366.55,15.15,269,Starter(-7398.600,10368.286,-1.45049,.van)), // 8 Press run
        Stop(-14802,32070.55,13.70,180,Starter(-14803.225,32064.83,1.25960,.van)), // 9 Between tides
        Stop(-230.4,242.34,10.50,0,Starter(-225.821,240.075,2.46217)),     // 10 Iron and bronze
        Stop(5420.45,8508.403,13.60,225),                                // 11 Grid fifteen
        Stop(-22102,1085.45,15.80,225,Starter(-22109.658,1087.227,1.52589,.van)), // 12 Petal to the metal
        Stop(-22189.143,1180.225,10.30,245),                             // 13 Soundings
        Stop(5439.564,8569.815,16.80,225),                               // 14 The long cut
        Stop(4625.941,13554.556,18.57,95),                               // 15 Clocking off
        Stop(4897.334,7245.633,16.15,0,Starter(4899.501,7242.183,0.52381)), // 16 Two of a kind
        Stop(370.882,1510.441,14.90,390),                                 // 17 Small change
        Stop(970.47,22794.61,17.75,340),                                // 18 Box office
        Stop(5812,8866.18,15.48,149),                                    // 19 Demonstrator
        Stop(403.38,1009.24,5.75,10)                                      // 20 Lot 47
    ]

    static func stop(_ id:Int)->Stop? {stops.indices.contains(id) ? stops[id]:nil}
    static func available(_ id:Int,_ c:Catalog)->Bool {
        guard stop(id) != nil,contracts.indices.contains(id) else {return false}
        return c.lookup[contracts[id].start] != nil
    }
}

extension Game {
    /// Start a day ticket on the already-selected, isolated SaveBank.
    /// The session owns profile selection and decides when to autosave.
    func dayOut(_ id:Int) {
        guard let stop=DayTicket.stop(id),DayTicket.available(id,catalog) else {return}
        let contact=catalog.site(contracts[id].start)
        fresh()
        state.pos=stop.feet
        state.yaw=yawOf(contact.p-stop.feet)
        state.goal=contact.id
        state.hours=stop.hour
        // Weather fronts use the persisted ambient simulation clock. An
        // offset gives the ticket its forecast without freezing the front
        // or starting any mission timer, radio scene or unlock.
        state.clock=stop.weatherClock
        let rain=Weather.rainfall(at:stop.feet,time:stop.weatherClock)
        state.precipitation=rain
        state.wet=rain
        if let starter=stop.starter,let i=state.parked.firstIndex(where:{$0.id==catalog.carID}) {
            let id=state.parked[i].id
            let color=state.parked[i].model==starter.model ? state.parked[i].color:starter.model.paint
            state.parked[i]=Parked(id:id,p:starter.p,yaw:starter.yaw,model:starter.model,color:color)
        }

        weather = .fronts
        overrideHour=nil;photoMode=false;routeEnabled=true
        showIntro=id==0 ? 14:0
        notice="";lawNotice="";lastArea=world.area(state.pos)
        regionClock=0;saveClock=0
        jam=0;drift=0;lastBlock=0;stuckAt=0;raceCount=0
        startEast=false;marketRoute=false;viaWicker=false
        refresh()
    }
}
