#if Signal
    public import ITU_R_BS_1770
    internal import Numeric
    public import Signal

    extension Signal where Sample == Float {
        public func balanced(
            under other: Self,
            by difference: Decibel,
            gate: ITU.R.BS.`1770`.Loudness = .gate
        ) throws(ITU.R.BS.`1770`.Error) -> Self {
            let moments = try ITU.R.BS.`1770`.Programme(other).momentary.filter { $0 > gate }.sorted()
            let loudest = try ITU.R.BS.`1770`.Programme(self).momentary.max() ?? .silence
            guard !moments.isEmpty, loudest.isFinite else { return self }
            let shift = (moments[moments.count / 2] - loudest) - Double(difference.value)
            return scaled(by: Float(Double.math.pow(10, shift / 20)))
        }
    }
#endif
