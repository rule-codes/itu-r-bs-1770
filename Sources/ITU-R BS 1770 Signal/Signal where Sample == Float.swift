#if Signal
    public import ITU_R_BS_1770
    import Numeric
    import Rational
    public import Signal

    extension Signal where Sample == Float {
        public func normalized(to loudness: ITU.R.BS.`1770`.Loudness, below ceiling: Decibel) throws(ITU.R.BS.`1770`.Error) -> Self {
            let level = try ITU.R.BS.`1770`.Programme(self).loudness
            guard level.isFinite else { return self }
            let limit = ceiling.amplitude
            let hertz = rate.frequency.approximation(as: Double.self)
            let ahead = Cardinal(UInt((hertz * 0.005).rounded()))
            let release: Rational
            do throws(Rational.Error) {
                release = try Rational(numerator: 2, denominator: 25)
            } catch {
                return self
            }
            var gain = Double.math.pow(10, (loudness - level) / 20)
            var result = self
            for _ in 0..<4 {
                let scaled = scaled(by: Float(gain))
                let peaks = try ITU.R.BS.`1770`.Programme(scaled).peaks
                let detector = (0..<Int(bitPattern: scaled.count)).map { tick in
                    Float(peaks.reduce(0) { Swift.max($0, $1[tick]) })
                }
                do throws(Signal<Float>.Error) {
                    result = try scaled.limited(below: limit, peaks: detector, ahead: ahead, release: release)
                } catch {
                    throw .signal(error)
                }
                let measured = try ITU.R.BS.`1770`.Programme(result)
                let reached = measured.loudness
                if Swift.abs(reached - loudness) <= 0.1 && measured.peak <= Double(ceiling.value) { break }
                guard reached.isFinite else { break }
                gain *= Double.math.pow(10, (loudness - reached) / 20)
            }
            let over = try ITU.R.BS.`1770`.Programme(result).peak - Double(ceiling.value)
            return over > 0 ? result.scaled(by: Float(Double.math.pow(10, -(over + 0.01) / 20))) : result
        }
    }
#endif
