import ISO_9899

extension ITU.R.BS.`1770` {
    public struct Programme: Sendable, Hashable {
        public let channels: [[Float]]
        public let rate: Double
        public let weights: [Double]
        let block: Int
        let step: Int

        public init(channels: [[Float]], rate: Double, weights: [Double]? = nil) throws(Error) {
            guard channels.allSatisfy({ $0.count == channels.first?.count }) else {
                throw .lengths(channels.map({ $0.count }))
            }
            if let weights, weights.count != channels.count {
                throw .weights(channels: channels.count, weights: weights.count)
            }
            guard
                let block = Int(exactly: (rate * 0.4).rounded()),
                let step = Int(exactly: (rate * 0.1).rounded()),
                block > 0, step > 0
            else {
                throw .rate(rate)
            }
            self.channels = channels
            self.rate = rate
            self.weights = weights ?? [Double](repeating: 1, count: channels.count)
            self.block = block
            self.step = step
        }
    }
}

extension ITU.R.BS.`1770`.Programme {
    public var loudness: ITU.R.BS.`1770`.Loudness {
        let blocks = powers
        let audible = blocks.filter { Self.level($0) > .gate }
        guard !audible.isEmpty else { return .silence }
        let relative = Self.level(audible.reduce(0, +) / Double(audible.count)).shifted(by: -10)
        let gated = audible.filter { Self.level($0) > relative }
        return Self.level(gated.reduce(0, +) / Double(gated.count))
    }

    public var momentary: [ITU.R.BS.`1770`.Loudness] {
        powers.map(Self.level)
    }

    var powers: [Double] {
        let shelf = ITU.R.BS.`1770`.Biquad.shelf(at: rate)
        let pass = ITU.R.BS.`1770`.Biquad.highPass(at: rate)
        var powers: [Double] = []
        for (channel, weight) in zip(channels, weights) {
            var sum = 0.0
            var sums = [0.0]
            sums.reserveCapacity(channel.count)
            for sample in pass.filtered(shelf.filtered(channel.map(Double.init))) {
                sum += sample * sample
                sums.append(sum)
            }
            let own = energies(sums).map { weight * $0 / Double(block) }
            powers = powers.isEmpty ? own : zip(powers, own).map { $0 + $1 }
        }
        return powers
    }

    func energies(_ sums: [Double]) -> [Double] {
        var energies: [Double] = []
        var starts = sums[...]
        var ends = sums.dropFirst(block)
        while let start = starts.first, let end = ends.first {
            energies.append(end - start)
            starts = starts.dropFirst(step)
            ends = ends.dropFirst(step)
        }
        return energies
    }

    static func level(_ power: Double) -> ITU.R.BS.`1770`.Loudness {
        power > 0 ? ITU.R.BS.`1770`.Loudness(-0.691 + 10 * ISO.`9899`.Math.log10(power)) : .silence
    }

    public var peak: Double {
        let highest = channels.reduce(0.0) { max($0, Self.peaks(of: $1).max() ?? 0) }
        return highest > 0 ? 20 * ISO.`9899`.Math.log10(highest) : -.infinity
    }

    public var peaks: [[Double]] {
        channels.map(Self.peaks(of:))
    }

    static let kernel: [SIMD4<Double>] = (-15...16).map { tap in
        SIMD4(Self.weight(tap, phase: 0.25), Self.weight(tap, phase: 0.5), Self.weight(tap, phase: 0.75), 0)
    }

    static func weight(_ tap: Int, phase: Double) -> Double {
        let t = Double(tap) - phase
        let window = 0.5 + 0.5 * ISO.`9899`.Math.cos(Double.pi * t / 16)
        return ISO.`9899`.Math.sin(Double.pi * t) / (Double.pi * t) * window
    }

    static func peaks(of channel: [Float]) -> [Double] {
        let kernel = kernel
        var padded: [Double] = []
        let (capacity, overflow) = channel.count.addingReportingOverflow(15)
        if !overflow { padded.reserveCapacity(capacity) }
        for _ in 0..<15 { padded.append(0) }
        padded.append(contentsOf: channel.lazy.map(Double.init))
        var window = padded[...]
        return channel.map { sample in
            var sums = SIMD4<Double>.zero
            for (near, weights) in zip(window, kernel) {
                sums += near * weights
            }
            window = window.dropFirst()
            return max(Double(sample).magnitude, sums.x.magnitude, sums.y.magnitude, sums.z.magnitude)
        }
    }
}
