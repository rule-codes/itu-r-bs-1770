extension ITU.R.BS.`1770` {

    public struct Loudness: Hashable, Sendable, Comparable {
        public let lufs: Double

        public init(_ lufs: Double) {
            self.lufs = lufs
        }
    }
}

extension ITU.R.BS.`1770`.Loudness {

    public static let silence = Self(-.infinity)

    public static let gate = Self(-70)

    public var isFinite: Bool { lufs.isFinite }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.lufs < rhs.lufs
    }

    public static func - (lhs: Self, rhs: Self) -> Double {
        lhs.lufs - rhs.lufs
    }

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
