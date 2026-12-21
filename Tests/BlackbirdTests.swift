import Foundation
import simd

extension Jobs {
    static func blackbirdTests(_ catalog: Catalog, _ check: (Bool, String) -> Void) throws {
        let bank = SaveBank(URL(fileURLWithPath: "Build/BlackbirdCheck", isDirectory: true))

        func fixture(_ depot: Site) -> Game {
            let game = Game(catalog, bank)
            game.automatic = false
            game.state.pos = depot.p
            game.state.yaw = depot.yaw
            game.refresh()
            return game
        }

        func enter(_ car: Parked, in game: Game) {
            game.state.pos = car.p + right(dir(car.yaw)) * (car.model.width / 2 + 1.1)
            game.state.yaw = car.yaw
            game.toggleVehicle()
        }

        let depots = Blackbird.depots.map(catalog.site)
        var orders = Set<Int>()
        for depot in depots {
            let game = fixture(depot)
            check(game.blackbirdPrompt?.1 == "Take an order from Bev", "Bev advertises work at " + depot.title)
            game.action()
            if let order = game.state.blackbird?.order, let car = game.state.blackbirdCar(order) {
                orders.insert(car.id)
                check(order.depot == depot.id && game.goal?.p == car.p && car.model == order.model &&
                      game.state.law.level == 0 && game.state.parked.contains(where: { $0.id == car.id }),
                      "Bev gives directions to a real parked car at " + depot.title)
            } else {
                check(false, "Blackbird has an available order at " + depot.title)
            }
        }
        check(orders.count == depots.count, "the five Blackbird forecourts give distinct local orders")

        let depot = depots[0]
        let game = fixture(depot)
        let startingCash = game.state.cash
        game.wanted(1, "order fixture")
        game.action()
        check(game.state.blackbird?.order == nil, "Bev refuses to issue an order under pursuit")
        game.state.law = Law()
        game.action()
        guard let order = game.state.blackbird?.order, let target = game.state.blackbirdCar(order),
              let runabout = game.state.parked.first(where: { $0.id == catalog.carID }) else {
            throw JobTestError.fail("missing Blackbird fixture cars")
        }
        enter(runabout, in: game)
        check(game.state.car?.id == runabout.id && game.state.law.level == 0 &&
              game.state.blackbird?.order?.phase == .scouting, "an ordinary car never matches Bev’s order")
        game.toggleVehicle()
        enter(target, in: game)
        check(game.state.car?.id == target.id && game.state.law.level == 2 &&
              game.state.blackbird?.order?.phase == .evading, "entering the ordered car triggers a real pursuit")
        try bank.save(game.state, game.checkpoint)

        let resumed = fixture(depot)
        resumed.load()
        check(resumed.state.blackbird == game.state.blackbird && resumed.state.car?.id == target.id &&
              resumed.state.law.level == 2 && resumed.goal?.p == depot.p,
              "loading retains the ordered vehicle, pursuit and return destination")
        resumed.state.pos = depot.p
        resumed.state.yaw = depot.yaw
        resumed.action()
        check(resumed.state.car?.id == target.id && resumed.state.cash == startingCash &&
              resumed.state.blackbird?.order?.phase == .evading, "Bev turns away a hot car")
        resumed.state.law.cops = []
        resumed.state.law.spawn = 3
        resumed.state.law.cold = resumed.state.law.searchTime - 0.008
        resumed.step(1/60, Control())
        check(resumed.state.law.level == 0 && resumed.state.blackbird?.order?.phase == .returning,
              "the live patrol search must expire before handover")

        resumed.state.pos = depot.p
        resumed.state.speed = 3
        resumed.action()
        check(resumed.state.car?.id == target.id && resumed.state.cash == startingCash, "Bev waits for the car to stop")
        resumed.state.speed = 0
        resumed.state.car?.hp = 54
        let pay = resumed.state.car.map(Blackbird.payout) ?? 0
        check(pay > 0 && pay < Blackbird.fee(order.model), "body damage reduces the fee")
        resumed.action()
        check(!resumed.state.driving && resumed.state.blackbird?.order?.phase == .unloading &&
              resumed.state.cash == startingCash, "handover starts with the original parked shell and door transfer")
        try bank.save(resumed.state, resumed.checkpoint)

        let finished = fixture(depot)
        finished.load()
        finished.step(1/60, Control())
        check(finished.state.blackbird?.order == nil && finished.state.blackbird?.delivered == 1 &&
              finished.state.cash == startingCash + pay && finished.state.blackbirdCar(order) == nil,
              "loading during handover pays exactly once and removes the sold shell")
        finished.step(1/60, Control())
        check(finished.state.cash == startingCash + pay, "repeat simulation ticks cannot pay out twice")
        check(finished.state.hasBreakers && finished.state.availableStations.contains(7) && finished.state.availableStations.last==8 &&
              !fixture(depots[0]).state.hasBreakers, "Bev unlocks Breakers on the first completed handover")
        finished.state.station=7
        finished.store()
        let tuned=try bank.load().run
        check(tuned.station==7 && tuned.availableStations.contains(7),"Breakers plays after a manual save and reload")
        finished.state.pos = depot.p
        finished.action()
        guard let next = finished.state.blackbird?.order, let nextCar = finished.state.blackbirdCar(next) else {
            throw JobTestError.fail("Bev did not issue a repeat order")
        }
        check(next.vehicle != target.id, "the next order uses a different car")
        enter(nextCar, in: finished)
        finished.mode = .busted
        finished.action()
        check(finished.mode == .street && finished.state.blackbird?.order == nil &&
              finished.state.blackbirdCar(next) == nil && finished.state.cash == max(0, startingCash + pay - 180),
              "arrest confiscates the active car and uses the ordinary fine")
        finished.state.pos = depot.p
        finished.action()
        check(finished.state.blackbird?.order != nil, "arrest leaves Bev available for another attempt")
        finished.cancelBlackbird()
        check(finished.state.blackbird?.order == nil, "cancelling an order returns to free roam")

        let old = fixture(depot)
        try bank.save(old.state, nil)
        let legacy = try bank.load().run
        check(legacy.blackbird == nil && legacy.validBlackbird, "road books without Blackbird data keep loading")
    }
}
