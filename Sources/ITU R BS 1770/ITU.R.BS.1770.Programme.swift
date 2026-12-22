import ISO_9899

extension ITU.R.BS.`1770` {
    public struct Programme: Sendable, Hashable {
        public let channels: [[Float]]
        public let rate: Double
        public let weights: [Double]

        public init(channels: [[Float]], rate: Double, weights: [Double]? = nil) throws(Error) {
            guard channels.allSatisfy({ $0.count == channels.first?.count }) else {
                throw .lengths(channels.map(\.count))
            }
            if let weights, weights.count != channels.count {
                throw .weights(channels: channels.count, weights: weights.count)
            }
            self.channels = channels
            self.rate = rate
            self.weights = weights ?? [Double](repeating: 1, count: channels.count)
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
        let sums = channels.map { channel in
            var sum = 0.0
            return pass.filtered(shelf.filtered(channel.map(Double.init))).reduce(into: [0.0]) {
                sum += $1 * $1
                $0.append(sum)
            }
        }
        let block = Int((rate * 0.4).rounded())
        let step = Int((rate * 0.1).rounded())
        let count = channels.first?.count ?? 0
        guard count >= block else { return [] }
        return stride(from: 0, through: count - block, by: step).map { start in
            zip(sums, weights).reduce(0.0) { $0 + $1.1 * ($1.0[start + block] - $1.0[start]) / Double(block) }
        }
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

    static let taps = 16

    static let kernel: [[Double]] = (1...3).map { phase in
        (-taps + 1...taps).map { k -> Double in
            let t = Double(k) - Double(phase) / 4
            let window = 0.5 + 0.5 * ISO.`9899`.Math.cos(Double.pi * t / Double(taps))
            return (t == 0 ? 1 : ISO.`9899`.Math.sin(Double.pi * t) / (Double.pi * t)) * window
        }
    }

    static func peaks(of channel: [Float]) -> [Double] {
        let span = 2 * taps
        let (first, second, third) = (kernel[0], kernel[1], kernel[2])
        var padded = [Double](repeating: 0, count: channel.count + span)
        for index in channel.indices {
            padded[index + taps - 1] = Double(channel[index])
        }
        var peaks = [Double](repeating: 0, count: channel.count)
        for index in channel.indices {
            var (quarter, half, threeQuarters) = (0.0, 0.0, 0.0)
            var tap = 0
            while tap < span {
                let sample = padded[index + tap]
                quarter += sample * first[tap]
                half += sample * second[tap]
                threeQuarters += sample * third[tap]
                tap += 1
            }
            peaks[index] = max(abs(padded[index + taps - 1]), abs(quarter), abs(half), abs(threeQuarters))
        }
        return peaks
    }

    static func peak(at index: Int, of channel: [Float]) -> Double {
        var highest = Double(abs(channel[index]))
        for phase in kernel {
            var sum = 0.0
            for (offset, weight) in zip(-taps + 1...taps, phase) {
                let source = index + offset
                if channel.indices.contains(source) { sum += Double(channel[source]) * weight }
            }
            highest = max(highest, abs(sum))
        }
        return highest
    }
}
