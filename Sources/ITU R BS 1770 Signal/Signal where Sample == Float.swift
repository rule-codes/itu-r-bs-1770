#if Signal
    public import ITU_R_BS_1770
    import Numeric
    import Rational
    public import Signal

    extension Signal where Sample == Float {
        public func normalized(to loudness: ITU.R.BS.`1770`.Loudness, below ceiling: Decibel) throws(ITU.R.BS.`1770`.Error) -> Self {
            let hertz = rate.frequency.approximation(as: Double.self)
            guard let ahead = UInt(exactly: (hertz * 0.005).rounded()) else { throw .programme(.rate(hertz)) }
            let level = try ITU.R.BS.`1770`.Programme(self).loudness
            guard level.isFinite else { return self }
            let limit = ceiling.amplitude
            var gain = Double.math.pow(10, (loudness - level) / 20)
            var result = self
            for _ in 0..<4 {
                let scaled = scaled(by: Float(gain))
                let peaks = try ITU.R.BS.`1770`.Programme(scaled).peaks
                var detector: [Float] = []
                for channel in peaks {
                    detector =
                        detector.isEmpty
                        ? channel.map { Float(Swift.max(0, $0)) }
                        : Swift.zip(detector, channel).map { Swift.max($0, Float($1)) }
                }
                result = try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in
                    try scaled.limited(below: limit, peaks: detector, ahead: Cardinal(ahead), release: 0.08)
                }
                let measured = try ITU.R.BS.`1770`.Programme(result)
                let reached = measured.loudness
                if (reached - loudness).magnitude <= 0.1 && measured.peak <= Double(ceiling.value) { break }
                guard reached.isFinite else { break }
                gain *= Double.math.pow(10, (loudness - reached) / 20)
            }
            let over = try ITU.R.BS.`1770`.Programme(result).peak - Double(ceiling.value)
            return over > 0 ? result.scaled(by: Float(Double.math.pow(10, -(over + 0.01) / 20))) : result
        }
    }
#endif
