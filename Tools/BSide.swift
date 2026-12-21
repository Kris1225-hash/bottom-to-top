// B-side. A 29-bar edit played through two copies of the in-game radio desk.
// At 116 bpm in 4/4 this is exactly a minute. See Tools/Stops.py to build it.
import Foundation
import simd

@main enum BSide {
    static let hz = 48_000
    static let bars = 29
    static func main() throws {
        guard CommandLine.arguments.count == 2, RadioCut.bpm == 116 else {
            throw NSError(domain: "BSide", code: 1)
        }
        let out = URL(fileURLWithPath: CommandLine.arguments[1])
        var desk = Groove(), wheel = Groove()
        var iron = FieldTake(), bells = FieldTake()
        iron.add(0.56, -0.30, false)
        iron.add(0.46, 0.19, false)
        iron.add(0.59, -0.24, false)
        bells.add(0.59, -0.40, false)
        bells.add(0.50, 0.32, true)
        bells.add(0.39, -0.04, true)
        bells.add(0.48, 0.17, false)
        var studio = RadioCut(kick: 0, snare: 0, bass: 0, keys: 0)
        var field = RadioCut(kick: 0, snare: 0, bass: 0, keys: 0,
                             field: true, iron: iron, bronze: bells)
        let length = 60 * hz
        var samples = [V2](repeating: .zero, count: length)
        var returns = [V2](repeating: .zero, count: Int((Double(hz) * 45 / 116).rounded()))
        var seed: UInt32 = 116, mid: Float = 0
        var lastBar = -1
        var lowPass = V2.zero, dc = V2.zero
        var peak: Float = 0, sum: Double = 0
        for i in 0..<length {
            let bar = i * bars / length
            if bar != lastBar {
                // Kick, clap, bass, keys, wheel and two bells. Bit zero is the downbeat.
                let pattern: [UInt16]
                switch bar {
                case 0:       pattern = [0,0,0,0,0,0x0101]
                case 1:       pattern = [0,0,0x0101,0x0020,0x1010,0x4000]
                case 2...3:   pattern = [0x0101,0,0x4141,0x04a2,0x1010,0x0800]
                case 4...6:   pattern = [0x1111,0x1010,0x4345,0x88a2,0x4000,0x0000]
                case 7:       pattern = [0x0141,0xb010,0x0345,0x0288,0xa000,0x1000]
                case 8...10:  pattern = [0x1941,0x1010,0x4521,0x9228,0x0004,0x0000]
                case 11:      pattern = [0x0111,0x0010,0x0341,0x0422,0x1000,0x8000]
                case 12:      pattern = [0,0,0,0,0,0x0041]
                case 13:      pattern = [0,0,0x0101,0x0200,0x1010,0x0000]
                case 14:      pattern = [0x0101,0,0x0345,0x2808,0x1010,0x0001]
                case 15:      pattern = [0x0101,0x1010,0x0345,0x0820,0x4040,0x0400]
                case 16...18: pattern = [0x1111,0x1010,0x4345,0x88a2,0x0400,0]
                case 19:      pattern = [0x0911,0x1010,0x4345,0x8228,0x6000,0x0008]
                case 20...22: pattern = [0x1141,0x1010,0x4521,0x9228,0x0200,0x0000]
                case 23:      pattern = [0x0111,0x0010,0x0145,0x02a2,0x4000,0x1000]
                case 24...25: pattern = [0x1111,0,0x4345,0x88a2,0x1010,0x0040]
                case 26:      pattern = [0x0101,0,0x4141,0x0822,0x1010,0x0100]
                case 27:      pattern = [0x0101,0,0x0101,0x0022,0x0010,0x0400]
                default:      pattern = [0x0001,0,0x0001,0x0001,0,0x0001]
                }
                studio.kick = pattern[0]
                studio.snare = pattern[1]
                studio.bass = pattern[2]
                studio.keys = pattern[3]
                field.snare = pattern[4]
                field.keys = pattern[5]
                lastBar = bar
            }
            seed = seed &* 1664525 &+ 1013904223
            let noise = Float(seed >> 9) * (1 / 4194304) - 1
            mid += (noise - mid) * 0.137
            let a = desk.sample(studio, Float(hz), noise, mid)
            let b = wheel.sample(field, Float(hz), noise, mid)
            let pair = a + b * 0.95
            let stereo = V2(pair.x - pair.y, pair.x + pair.y)
            let offset = i % returns.count
            lowPass += (returns[offset] - lowPass) * 0.24
            returns[offset] = V2(stereo.y, stereo.x) + V2(lowPass.y, lowPass.x) * 0.28
            var sound = stereo + lowPass * 0.165
            dc += (sound - dc) * 0.0013
            let gain = 1.56 * min(1, Float(i) / 220) * min(1, Float(length - i - 1) / Float(hz))
            sound = (sound - dc) * gain
            let frame = V2(tanh(sound.x), tanh(sound.y))
            samples[i] = frame
            peak = max(peak, abs(frame.x), abs(frame.y))
            sum += Double(dot(frame, frame))
        }
        guard peak.isFinite && peak < 1 && sum > 1 else {throw NSError(domain:"BSide",code:2)}
        try samples.withUnsafeBytes { try Data($0).write(to:out, options:.atomic) }
        print(String(format:"B-side • %d samples per channel at %d Hz • peak %.2f dBFS • RMS %.2f dBFS",
                     length, hz, 20*log10(peak), 10*log10(sum / Double(length * 2))))
    }
}
