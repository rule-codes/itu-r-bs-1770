import ISO_9899

extension ITU.R.BS.`1770` {
    /// A second-order filter: `b0`, `b1`, `b2` are the feed-forward and `a1`, `a2` the feedback coefficients, `a0` = 1.
    public struct Biquad: Sendable, Hashable {
        public let b0: Double
        public let b1: Double
        public let b2: Double
        public let a1: Double
        public let a2: Double

        public init(b0: Double, b1: Double, b2: Double, a1: Double, a2: Double) {
            self.b0 = b0
            self.b1 = b1
            self.b2 = b2
            self.a1 = a1
            self.a2 = a2
        }
    }
}

extension ITU.R.BS.`1770`.Biquad {
    /// The K-weighting's first stage, a high shelf that models the head, at `rate` samples per second.
    ///
    /// BS.1770 tabulates the coefficients for 48 kHz only. These are the analogue prototype behind
    /// that table, warped by the bilinear transform, so they reproduce the table at 48 kHz and hold
    /// at every other rate.
    public static func shelf(at rate: Double) -> Self {
        let k = ISO.`9899`.Math.tan(Double.pi * 1681.974450955533 / rate)
        let q = 0.7071752369554196
        let high = ISO.`9899`.Math.pow(10, 3.999843853973347 / 20)
        let band = ISO.`9899`.Math.pow(high, 0.4996667741545416)
        let a0 = 1 + k / q + k * k
        return Self(
            b0: (high + band * k / q + k * k) / a0,
            b1: 2 * (k * k - high) / a0,
            b2: (high - band * k / q + k * k) / a0,
            a1: 2 * (k * k - 1) / a0,
            a2: (1 - k / q + k * k) / a0
        )
    }

    /// The K-weighting's second stage, the revised low-frequency B-curve high pass.
    public static func highPass(at rate: Double) -> Self {
        let k = ISO.`9899`.Math.tan(Double.pi * 38.13547087602444 / rate)
        let q = 0.5003270373238773
        let a0 = 1 + k / q + k * k
        return Self(b0: 1, b1: -2, b2: 1, a1: 2 * (k * k - 1) / a0, a2: (1 - k / q + k * k) / a0)
    }

    public func filtered(_ input: [Double]) -> [Double] {
        var (x1, x2, y1, y2) = (0.0, 0.0, 0.0, 0.0)
        return input.map { x in
            let y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            (x2, x1, y2, y1) = (x1, x, y1, y)
            return y
        }
    }
}
