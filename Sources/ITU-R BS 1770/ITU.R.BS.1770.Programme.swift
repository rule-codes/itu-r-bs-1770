import ISO_9899

extension ITU.R.BS.`1770` {
    /// An audio programme: one sample array per channel, all of one length, at `rate` samples per second.
    public struct Programme: Sendable, Hashable {
        public let channels: [[Float]]
        public let rate: Double
        /// The channel weights G, 1.0 for left, right and centre and 1.41 for the surrounds.
        public let weights: [Double]

        /// Throws ``Error/lengths(_:)`` unless every channel has the same length, and
        /// ``Error/weights(channels:weights:)`` unless there is one weight per channel.
        public init(channels: [[Float]], rate: Double, weights: [Double]? = nil) throws(Error) {
            guard Set(channels.map(\.count)).count <= 1 else {
                throw .lengths(channels.map(\.count))
            }
            if let weights, weights.count != channels.count {
                throw .weights(channels: channels.count, weights: weights.count)
            }
            self.channels = channels
            self.rate = rate
            self.weights = weights ?? channels.map { _ in 1 }
        }
    }
}

extension ITU.R.BS.`1770`.Programme {
    /// Integrated loudness in LUFS, BS.1770-4 annex 1 and 2.
    ///
    /// K-weighting, mean square over 400 ms blocks overlapping by 75 %, then an absolute gate at
    /// −70 LUFS and a relative gate 10 LU below the loudness of the blocks the absolute gate kept.
    /// Silence measures −∞.
    public var loudness: ITU.R.BS.`1770`.Loudness {
        let blocks = powers
        let audible = blocks.filter { Self.level($0) > .gate }
        guard !audible.isEmpty else { return .silence }
        let relative = Self.level(audible.reduce(0, +) / Double(audible.count)).shifted(by: -10)
        let gated = audible.filter { Self.level($0) > relative }
        return Self.level(gated.reduce(0, +) / Double(gated.count))
    }

    /// Momentary loudness in LUFS, BS.1770-4 annex 1 without gating: the loudness of each 400 ms block, a block
    /// every 100 ms from the start, as the integrated loudness weighs them. A block of silence measures −∞, and a
    /// programme shorter than one block has none.
    public var momentary: [ITU.R.BS.`1770`.Loudness] {
        powers.map(Self.level)
    }

    /// The K-weighted mean square of each 400 ms block, a block every 100 ms, summed over the channels by weight.
    var powers: [Double] {
        let shelf = ITU.R.BS.`1770`.Biquad.shelf(at: rate)
        let pass = ITU.R.BS.`1770`.Biquad.highPass(at: rate)
        let sums = channels.map { channel in
            pass.filtered(shelf.filtered(channel.map(Double.init))).reduce(into: [0.0]) { $0.append(($0.last ?? 0) + $1 * $1) }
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

    /// True peak in dBTP, BS.1770-4 annex 2: the highest absolute value after four-times oversampling, the largest of
    /// `peaks`.
    ///
    /// The oversampling interpolates with a 32-tap Hann-windowed sinc per phase, which
    /// reads a full-scale sine at a quarter of the sample rate within 0.1 dB of its crest.
    public var peak: Double {
        let highest = channels.reduce(0.0) { max($0, Self.peaks(of: $1).max() ?? 0) }
        return highest > 0 ? 20 * ISO.`9899`.Math.log10(highest) : -.infinity
    }

    /// The true peak at each sample of each channel, as a linear magnitude, BS.1770-4 annex 2: the highest of the
    /// sample's own magnitude and the three points four-times oversampling puts between it and the next sample,
    /// with the interpolation `peak` uses.
    public var peaks: [[Double]] {
        channels.map(Self.peaks(of:))
    }

    static let taps = 16

    /// The interpolation's three phases, a quarter, a half and three quarters of a sample on, each `2 * taps` weights
    /// for the samples from `taps - 1` before to `taps` after.
    static let kernel: [[Double]] = (1...3).map { phase in
        (-taps + 1...taps).map { k -> Double in
            let t = Double(k) - Double(phase) / 4
            let window = 0.5 + 0.5 * ISO.`9899`.Math.cos(Double.pi * t / Double(taps))
            return (t == 0 ? 1 : ISO.`9899`.Math.sin(Double.pi * t) / (Double.pi * t)) * window
        }
    }

    /// The true peak at every sample of one channel, in one pass: the channel padded once with the zeros the
    /// interpolation reads beyond its ends, then 96 multiply-adds per sample in a
    /// `while` loop over plain indices, so that a debug build, which specializes nothing, pays no iterator, `zip` or
    /// closure per tap. It gives exactly ``peak(at:of:)`` at every sample.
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

    /// The true peak at one sample, as plainly as the recommendation puts it: the sample's magnitude and each phase's
    /// weighted sum over the samples around it that exist. The reference ``peaks(of:)`` is held equal to.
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
