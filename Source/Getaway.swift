import Foundation
import simd

// A dispatch description belongs to the last confirmed sighting. Keep the
// vehicle identity alongside the model so getting back in a reported car
// restores the original lookout, even after an unseen change on foot.
enum PatrolSubject:Codable,Equatable {
    case driver(Int,Vehicle)
    case cyclist
    case pedestrian

    init(_ run:Run) {
        if let car=run.car {self = .driver(car.id,car.model)}
        else {self=run.cycling ? .cyclist:.pedestrian}
    }

    var description:String {
        switch self {
        case let .driver(_,model):return model.name
        case .cyclist:return "Plover rider"
        case .pedestrian:return "person on foot"
        }
    }
}

struct Getaway:Codable {
    enum Contact:String,Codable {case sighted,searching,unmatched,checking}
    var reported:PatrolSubject
    var contact:Contact = .sighted
    var earlierReports=[PatrolSubject]()
    var candidate:PatrolSubject?
    var scrutiny:Float=0
    var roadblock:V2?
    var blockWarning:Float=0
    var changedReport:Float=0
    var sweep=[V2]()
    var kite:Kite?
    var pursuitPace:Float?
    static let paceWindow:Float=2.25

    var hint:String {
        if (pursuitPace ?? 0)>0.12 {return "Slow down • patrol calling for backup"}
        if kite?.onBeam==true {return "In the beam • get under cover"}
        if blockWarning>0 {return "Marked car blocking the lane ahead"}
        if changedReport>0 && contact == .sighted {return "Radio update • "+reported.description}
        switch contact {
        case .sighted:return "In sight • "+reported.description
        case .searching:
            if earlierReports.contains(.pedestrian) {return "Out of sight • find an unreported car"}
            if case .driver=reported {return "Out of sight • switch cars or go on foot"}
            return "Out of sight • keep cover or find a car"
        case .unmatched:return "Still looking for "+reported.description
        case .checking:return "Patrol checking your description"
        }
    }

    mutating func identify(_ subject:PatrolSubject) {
        if reported != subject {
            let previous=reported
            earlierReports.removeAll{$0==previous || $0==subject}
            earlierReports.append(reported)
            reported=subject
            changedReport=3.6
        }
        scrutiny=0;contact = .sighted
    }

    mutating func observe(_ subject:PatrolSubject,visible:Bool,witnessed:Bool,checking:Bool,dt:Float)->Bool {
        blockWarning=max(0,blockWarning-dt)
        changedReport=max(0,changedReport-dt)
        if candidate != subject {scrutiny=0}
        candidate=subject
        if subject==reported || earlierReports.contains(subject) {
            scrutiny=0
            if visible {identify(subject)} else {contact = .searching}
            return visible
        }
        scrutiny=checking && visible ? scrutiny+dt:0
        if visible && (witnessed || scrutiny>=1.6) {
            identify(subject)
            return true
        }
        contact=scrutiny>0 ? .checking:.unmatched
        return false
    }
}
