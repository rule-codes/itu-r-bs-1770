import ISO_9899
import Testing

@testable import ITU_R_BS_1770

@Suite struct `Programme Tests` {
    static func sine(decibels: Double, hertz: Double = 997, phase: Double = 0, seconds: Double, rate: Double = 48_000) -> [Float] {
        let amplitude = ISO.`9899`.Math.pow(10, decibels / 20)
        return (0..<Int(seconds * rate)).map { index in
            Float(amplitude * ISO.`9899`.Math.sin(2 * Double.pi * hertz * Double(index) / rate + phase))
        }
    }

    static func stereo(_ samples: [Float], rate: Double = 48_000) throws -> ITU.R.BS.`1770`.Programme {
        try ITU.R.BS.`1770`.Programme(channels: [samples, samples], rate: rate)
    }

    static func peak(at index: Int, of channel: [Float]) -> Double {
        var highest = Double(abs(channel[index]))
        for phase in 1...3 {
            var sum = 0.0
            for offset in -15...16 where channel.indices.contains(index + offset) {
                let t = Double(offset) - Double(phase) / 4
                let window = 0.5 + 0.5 * ISO.`9899`.Math.cos(Double.pi * t / 16)
                sum += Double(channel[index + offset]) * (ISO.`9899`.Math.sin(Double.pi * t) / (Double.pi * t) * window)
            }
            highest = max(highest, abs(sum))
        }
        return highest
    }

    static func powers(of programme: ITU.R.BS.`1770`.Programme) -> [Double] {
        let shelf = ITU.R.BS.`1770`.Biquad.shelf(at: programme.rate)
        let pass = ITU.R.BS.`1770`.Biquad.highPass(at: programme.rate)
        let sums = programme.channels.map { channel in
            pass.filtered(shelf.filtered(channel.map(Double.init))).reduce(into: [0.0]) { $0.append(($0.last ?? 0) + $1 * $1) }
        }
        let block = Int((programme.rate * 0.4).rounded())
        let step = Int((programme.rate * 0.1).rounded())
        let count = programme.channels.first?.count ?? 0
        guard count >= block else { return [] }
        return stride(from: 0, through: count - block, by: step).map { start in
            zip(sums, programme.weights).reduce(0.0) { $0 + $1.1 * ($1.0[start + block] - $1.0[start]) / Double(block) }
        }
    }

    @Test(arguments: [0, -48_000, 4.9, .nan, .infinity, 1e300])
    func `a rate without a step of 100 ms in whole samples is refused`(rate: Double) {
        do throws(ITU.R.BS.`1770`.Programme.Error) {
            _ = try ITU.R.BS.`1770`.Programme(channels: [[0, 1, 0]], rate: rate)
            Issue.record("\(rate) is taken as a rate")
        } catch {
            guard case .rate(let refused) = error else {
                Issue.record("\(error)")
                return
            }
            #expect(refused == rate || refused.isNaN && rate.isNaN)
        }
    }

    @Test(arguments: [5, 1e18])
    func `the lowest and a very high rate have blocks of 400 ms`(rate: Double) throws {
        let programme = try ITU.R.BS.`1770`.Programme(channels: [[0, 1, 0]], rate: rate)
        #expect(programme.momentary.count == (rate == 5 ? 2 : 0))
    }

    @Test(arguments: [0, 1, 3, 4, 5, 47, 1_000, 19_199, 19_200, 19_201, 24_000, 50_000])
    func `the power of each block is the weighted mean square of its samples, over all channels`(count: Int) throws {
        let left = Self.sine(decibels: -12, seconds: 2).prefix(count)
        let right = Self.sine(decibels: -30, hertz: 80, phase: 1, seconds: 2).prefix(count)
        for rate in [48_000.0, 4_800] {
            let programme = try ITU.R.BS.`1770`.Programme(channels: [Array(left), Array(right)], rate: rate, weights: [1, 1.41])
            #expect(programme.powers == Self.powers(of: programme))
        }
    }

    @Test func `the K-weighting reproduces the recommendation's 48 kHz coefficients`() {
        let shelf = ITU.R.BS.`1770`.Biquad.shelf(at: 48_000)
        let pass = ITU.R.BS.`1770`.Biquad.highPass(at: 48_000)
        let table = (
            shelf: (b: [1.53512485958697, -2.69169618940638, 1.19839281085285], a: [-1.69065929318241, 0.73248077421585]),
            pass: (b: [1.0, -2.0, 1.0], a: [-1.99004745483398, 0.99007225036621])
        )
        let values = [shelf.b0, shelf.b1, shelf.b2, shelf.a1, shelf.a2, pass.b0, pass.b1, pass.b2, pass.a1, pass.a2]
        for (value, expected) in zip(values, table.shelf.b + table.shelf.a + table.pass.b + table.pass.a) {
            #expect(abs(value - expected) < 1e-7, "\(value) against \(expected)")
        }
    }

    @Test func `a stereo 997 Hz sine at -23 dBFS measures -23 LUFS, at 48 and at 44.1 kHz`() throws {
        for rate in [48_000.0, 44_100] {
            let loudness = try Self.stereo(Self.sine(decibels: -23, seconds: 5, rate: rate), rate: rate).loudness
            #expect(abs(loudness - ITU.R.BS.`1770`.Loudness(-23)) < 0.05, "\(rate): \(loudness)")
        }
    }

    @Test func `silence and a tail 25 dB down are gated out, and silence alone measures minus infinity`() throws {
        let tone = Self.sine(decibels: -20, seconds: 5)
        let quiet = Self.sine(decibels: -45, seconds: 5)
        let silence = [Float](repeating: 0, count: tone.count)
        let alone = try Self.stereo(tone).loudness
        let straddled = alone.shifted(by: 10 * ISO.`9899`.Math.log10(48.5 / 50))
        let trailingSilence = try Self.stereo(tone + silence).loudness
        let trailingQuiet = try Self.stereo(tone + quiet).loudness
        let silent = try Self.stereo(silence).loudness
        #expect(abs(trailingSilence - straddled) < 0.001)
        #expect(abs(trailingQuiet - straddled) < 0.001)
        #expect(silent == .silence)
    }

    @Test func `a quarter-rate sine sampled 45 degrees off its crest reads 3 dB higher as a true peak`() throws {
        let samples = Self.sine(decibels: 0, hertz: 12_000, phase: Double.pi / 4, seconds: 1)
        let programme = try ITU.R.BS.`1770`.Programme(channels: [samples], rate: 48_000)
        let sampled = 20 * ISO.`9899`.Math.log10(Double(samples.map { abs($0) }.max() ?? 0))
        #expect(abs(sampled - -3.01) < 0.01, "\(sampled)")
        #expect(abs(programme.peak) < 0.1, "\(programme.peak)")
    }

    @Test func `a steady sine's momentary loudness is its integrated loudness, a block every 100 ms`() throws {
        let programme = try Self.stereo(Self.sine(decibels: -23, seconds: 2))
        let momentary = programme.momentary
        #expect(momentary.count == 17)
        #expect(momentary.allSatisfy { abs($0 - programme.loudness) < 0.05 }, "\(momentary)")
        #expect(try Self.stereo(Self.sine(decibels: -23, seconds: 0.3)).momentary.isEmpty)
    }

    @Test func `the true peak at each sample is at least the sample, and the largest is the programme's peak`() throws {
        let samples = Self.sine(decibels: 0, hertz: 12_000, phase: Double.pi / 4, seconds: 0.1)
        let programme = try ITU.R.BS.`1770`.Programme(channels: [samples], rate: 48_000)
        let peaks = programme.peaks[0]
        #expect(zip(peaks, samples).allSatisfy { $0 >= Double(abs($1)) })
        #expect(abs(20 * ISO.`9899`.Math.log10(peaks.max() ?? 0) - programme.peak) < 1e-9)
    }

    @Test func `the one-pass true peak at each sample is exactly the plain per-sample formula`() {
        var state: UInt64 = 0x2545_F491_4F6C_DD1D
        let noise = (0..<4_800).map { _ -> Float in
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Float(Double(state >> 11) / Double(1 << 53) * 2 - 1)
        }
        let signals: [String: [Float]] = [
            "silence": [Float](repeating: 0, count: 4_800),
            "full-scale sine near a quarter of Nyquist": Self.sine(decibels: 0, hertz: 5_997, phase: 0.3, seconds: 0.1),
            "impulse": (0..<4_800).map { $0 == 2_400 ? 1 : 0 },
            "noise": noise,
            "shorter than the interpolation": [0.5, -1, 0.25],
            "empty": [],
        ]
        for (name, channel) in signals {
            let plain = channel.indices.map { Self.peak(at: $0, of: channel) }
            #expect(ITU.R.BS.`1770`.Programme.peaks(of: channel) == plain, "\(name)")
        }
    }

    @Test func `a programme without channels, or with empty ones, is silent and has no blocks`() throws {
        for channels in [[], [[]], [[], []]] as [[[Float]]] {
            let programme = try ITU.R.BS.`1770`.Programme(channels: channels, rate: 48_000)
            #expect(programme.loudness == .silence)
            #expect(programme.momentary.isEmpty)
            #expect(programme.peak == -.infinity)
        }
    }

    @Test func `channels of different lengths are refused`() {
        #expect(throws: ITU.R.BS.`1770`.Programme.Error.lengths([3, 2])) {
            try ITU.R.BS.`1770`.Programme(channels: [[0, 0, 0], [0, 0]], rate: 48_000)
        }
    }

    @Test func `weights that don't match the channels one to one are refused`() {
        #expect(throws: ITU.R.BS.`1770`.Programme.Error.weights(channels: 3, weights: 2)) {
            try ITU.R.BS.`1770`.Programme(channels: [[0], [0], [0]], rate: 48_000, weights: [1, 1])
        }
    }

    @Test func `the filter computes the difference equation from its five coefficients`() {
        let feedForward = ITU.R.BS.`1770`.Biquad(b0: 1, b1: 0.5, b2: 0.25, a1: 0, a2: 0)
        let feedback = ITU.R.BS.`1770`.Biquad(b0: 1, b1: 0, b2: 0, a1: -0.5, a2: 0)
        #expect(feedForward.filtered([1, 0, 0, 0]) == [1, 0.5, 0.25, 0])
        #expect(feedback.filtered([1, 0, 0]) == [1, 0.5, 0.25])
    }
}
