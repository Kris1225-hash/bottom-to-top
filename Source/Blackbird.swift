import Foundation
import simd

enum Blackbird {
    // Bev hires the forecourts on quiet stretches with room to pull off.
    // Use the existing garage, driveway and map pin at every stop.
    static let depots = ["shop0", "shop1", "shop4", "shop8", "shop10"]
    static let models: [Vehicle] = [.rally, .coupe, .hatch, .classic, .van, .taxi]
    static let pickup = "@blackbird/pickup"
    static let handover = "@blackbird/handover"

    static func fee(_ model: Vehicle) -> Int {
        switch model {
        case .rally, .coupe: return 650
        case .classic: return 590
        default: return 520
        }
    }

    static func payout(_ car: Parked) -> Int {
        let fraction = 0.5 + 0.5 * Double(clamp(car.hp, 0, 100)) / 100
        return Int((Double(fee(car.model)) * fraction).rounded())
    }
}

struct BlackbirdBook: Codable, Equatable {
    var sequence = 0
    var delivered = 0
    var order: BlackbirdOrder?
}

struct BlackbirdOrder: Codable, Equatable {
    enum Phase: String, Codable {
        case scouting, evading, returning, unloading
    }

    let depot: String
    let vehicle: Int
    let model: Vehicle
    var phase = Phase.scouting
}

extension Run {
    func blackbirdCar(_ order: BlackbirdOrder) -> Parked? {
        if car?.id == order.vehicle { return car }
        return parked.first { $0.id == order.vehicle }
    }

    var validBlackbird: Bool {
        guard let book = blackbird else { return true }
        guard (0..<10_000).contains(book.sequence), book.delivered >= 0 else { return false }
        guard let order = book.order else { return true }
        guard job == nil, trial == nil, !aboard,
              Blackbird.depots.contains(order.depot), Blackbird.models.contains(order.model),
              order.vehicle > 0, let designated = blackbirdCar(order),
              designated.model == order.model, (0...100).contains(designated.hp) else { return false }
        switch order.phase {
        case .scouting, .unloading: return car?.id != order.vehicle
        case .evading, .returning: return true
        }
    }
}

extension Game {
    func blackbirdAtlasSite(_ site: Site) -> Site {
        guard Blackbird.depots.contains(site.id) else { return site }
        return Site(id: site.id, type: site.type, title: site.title + " / Blackbird Salvage",
                    p: site.p, yaw: site.yaw, story: site.story)
    }

    private func blackbirdDepot(_ id: String) -> Site? {
        guard Blackbird.depots.contains(id), let i = catalog.lookup[id] else { return nil }
        return catalog.markers[i]
    }

    private var blackbirdContact: Site? {
        guard let site = closest, site.type == .garage,
              Blackbird.depots.contains(site.id) else { return nil }
        return site
    }

    private func blackbirdAtHandover(_ order: BlackbirdOrder) -> Bool {
        guard order.phase != .scouting, let site = blackbirdContact,
              site.id == order.depot else { return false }
        if state.driving { return state.car?.id == order.vehicle }
        guard let car = state.blackbirdCar(order) else { return false }
        // The contact already puts Jo on the right forecourt. Once the
        // ordered car is in it too, walking round the far side to bring
        // Bev the keys must never turn this action into cancellation.
        return distance_squared(car.p, site.p) < sq(site.radius)
    }

    func blackbirdGoal() -> Site? {
        guard let order = state.blackbird?.order,
              let depot = blackbirdDepot(order.depot) else { return nil }
        if order.phase == .unloading { return nil }
        if order.phase == .scouting || state.car?.id != order.vehicle {
            guard let car = state.blackbirdCar(order) else { return nil }
            return Site(id: Blackbird.pickup, type: .board, title: car.model.name,
                        p: car.p, yaw: car.yaw, story: -1)
        }
        return Site(id: Blackbird.handover, type: .garage, title: "Bev / " + depot.title,
                    p: depot.p, yaw: depot.yaw, story: -1)
    }

    var blackbirdPrompt: (String, String)? {
        guard state.job == nil, state.trial == nil, !state.aboard, !state.cycling,
              !state.projecting, !state.atDeck, !state.atOche else { return nil }
        let order = state.blackbird?.order
        if order?.phase == .unloading { return nil }
        if let order, blackbirdAtHandover(order) {
            return ("E", state.law.level > 0 ? "Bev’s forecourt is closed" : "Hand over to Bev")
        }
        if !state.driving, let i = nearbyCar, let order, state.parked[i].id == order.vehicle {
            return ("F", order.phase == .scouting ? "Lift the " + order.model.name : "Get back in the " + order.model.name)
        }
        if !state.driving, blackbirdContact != nil {
            return ("E", order == nil ? "Take an order from Bev" : "Cancel Bev’s order")
        }
        return nil
    }

    private func blackbirdOffer(_ depot: Site, _ sequence: Int) -> BlackbirdOrder? {
        let index = Blackbird.depots.firstIndex(of: depot.id) ?? 0
        let preferred = Blackbird.models[(index + sequence) % Blackbird.models.count]
        let local = state.parked.filter { car in
            let d = distance_squared(car.p, depot.p)
            return d > sq(140) && d < sq(6_500) && car.id > 0 && car.id != catalog.theftID &&
                   car.hp >= 75 && Blackbird.models.contains(car.model) && world.sameLand(car.p, depot.p)
        }.sorted { a, b in
            let da = distance_squared(a.p, depot.p), db = distance_squared(b.p, depot.p)
            return da == db ? a.id < b.id : da < db
        }
        let close = local.prefix(10)
        let candidates = close.filter { $0.model == preferred } + local
        for car in candidates {
            let road = world.nearest(car.p, extended: true)
            guard road.id >= 0, road.dist < 32, world.roads[road.id].style != .motorway,
                  !floorHazard(car.p) else { continue }
            var route = NavPath()
            route.update(world, depot.p, car.p, Blackbird.pickup, 0)
            guard route.points.count > 2, route.distance < 8_000 else { continue }
            return BlackbirdOrder(depot: depot.id, vehicle: car.id, model: car.model)
        }
        return nil
    }

    // Called at street-level action dispatch before the ordinary site opens.
    func blackbirdAction() -> Bool {
        guard state.job == nil, state.trial == nil, !state.aboard, !state.cycling,
              !state.projecting, !state.atDeck, !state.atOche else { return false }
        if let order = state.blackbird?.order {
            if order.phase == .unloading { return true }
            if blackbirdAtHandover(order) {
                guard state.law.level == 0 else {
                    say("Bev: If they can see you, they can see me.", 4)
                    return true
                }
                guard abs(state.speed) < 1.15 else { say("Stop in the forecourt"); return true }
                if state.driving {
                    toggleVehicle()
                    guard !state.driving else { return true } // A blocked door leaves the order intact.
                }
                state.blackbird?.order?.phase = .unloading
                say("Bev: Leave us the keys, love.", 4)
                return true
            }
            if !state.driving, blackbirdContact != nil {
                cancelBlackbird()
                return true
            }
            if let site = closest, site.type == .job || site.type == .sprint || site.type == .port {
                say("Finish or cancel Bev’s order first", 4)
                return true
            }
            return false
        }
        guard !state.driving, let depot = blackbirdContact else { return false }
        guard state.law.level == 0 else {
            say("Bev: Come back when you’ve lost your audience.", 4)
            return true
        }
        var book = state.blackbird ?? BlackbirdBook()
        guard let order = blackbirdOffer(depot, book.sequence) else {
            say("Bev: Nothing local today. Try another forecourt.", 5)
            return true
        }
        book.sequence = (book.sequence + 1) % 10_000
        book.order = order
        state.blackbird = book
        nav = NavPath()
        refresh()
        let line = book.delivered == 0
            ? "Bev: Blackbird Salvage. I pay for runners, not excuses."
            : "Bev: Back for more? I’ve marked a runner on your map."
        say(line, 5)
        emit("Blackbird order • " + order.model.name + " / " + depot.title)
        sound?(.accept)
        store(true)
        return true
    }

    func blackbirdEntered(_ car: Parked) {
        guard let order = state.blackbird?.order,
              car.id == order.vehicle, car.model == order.model else { return }
        if order.phase == .unloading {
            let wanted = state.law.level > 0
            state.blackbird?.order?.phase = wanted ? .evading : .returning
        }
        guard order.phase == .scouting else { return }
        state.blackbird?.order?.phase = .evading
        wanted(2, "Blackbird vehicle reported stolen")
        nav = NavPath()
        emit("Blackbird picked up " + car.model.name)
    }

    func updateBlackbird() {
        guard mode == .street, let order = state.blackbird?.order else { return }
        if order.phase == .evading && state.law.level == 0 {
            state.blackbird?.order?.phase = .returning
            say("Bev: Lovely. Bring it round the forecourt.", 4)
            store(true)
        }
        guard order.phase == .unloading, transfer == nil else { return }
        guard state.law.level == 0 else {
            state.blackbird?.order?.phase = .evading
            return
        }
        guard let depot = blackbirdDepot(order.depot),
              let car = state.parked.first(where: { $0.id == order.vehicle }),
              distance_squared(car.p, depot.p) < sq(depot.radius) else {
            state.blackbird?.order?.phase = .returning
            return
        }
        let pay = Blackbird.payout(car)
        state.parked.removeAll { $0.id == order.vehicle }
        state.tuned.removeAll { $0 == order.vehicle }
        state.blackbird?.order = nil
        let unlock = !state.hasBreakers
        state.blackbird?.delivered += 1
        state.cash += pay
        nav = NavPath()
        refresh()
        if unlock {say("Bev   /   +£\(pay)   /   Breakers 105.8 unlocked", 6)}
        else {say("Bev: I’ll see it off. Here’s £\(pay).", 5)}
        emit("Blackbird delivered " + car.model.name + " +£\(pay)")
        sound?(.success)
        store(true)
    }

    func cancelBlackbird() {
        guard state.blackbird?.order != nil else { return }
        state.blackbird?.order = nil
        nav = NavPath()
        refresh()
        say("Bev: I’ll cross that one off.", 4)
        emit("Blackbird order cancelled")
        store(true)
    }

    // Apply the regular fine or recovery fee afterwards. The car is seized
    // only if the player already took an order vehicle.
    func blackbirdInterrupted() {
        guard let order = state.blackbird?.order, order.phase != .scouting else { return }
        state.blackbird?.order = nil
        if state.car?.id == order.vehicle { state.car = nil }
        state.parked.removeAll { $0.id == order.vehicle }
        state.tuned.removeAll { $0 == order.vehicle }
        emit("Blackbird order lost")
    }
}
