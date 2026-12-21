import Foundation
import simd

extension Game {
    var nearestBox:Site? {
        let p=state.pos
        return catalog.markers.lazy.filter{$0.callBox && self.world.sameLand(p,$0.p)}.min {
            distance_squared(p,$0.p)<distance_squared(p,$1.p)
        }
    }
}
