extension ITU.R.BS.`1770` {

    /// Programme loudness in LUFS (Loudness Units relative to Full Scale) per ITU-R BS.1770.
    public struct Loudness: Hashable, Sendable, Comparable {
        public let lufs: Double

        public init(_ lufs: Double) {
            self.lufs = lufs
        }
    }
}

extension ITU.R.BS.`1770`.Loudness {

    /// Silence, measured as −∞ LUFS.
    public static let silence = Self(-.infinity)

    /// The BS.1770 absolute gate threshold (−70 LUFS).
    public static let gate = Self(-70)

    /// Whether the loudness is a finite LUFS value rather than silence.
    public var isFinite: Bool { lufs.isFinite }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.lufs < rhs.lufs
    }

    public static func - (lhs: Self, rhs: Self) -> Double {
        lhs.lufs - rhs.lufs
    }

    /// Returns this loudness shifted by `delta` LU.
    public func shifted(by delta: Double) -> Self {
        Self(lufs + delta)
    }
}

extension ITU.R.BS.`1770`.Loudness: ExpressibleByFloatLiteral {
    public init(floatLiteral value: Double) {
        self.init(value)
    }
}

extension ITU.R.BS.`1770`.Loudness: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int) {
        self.init(Double(value))
    }
}
