#if Signal
    public import ITU_R_BS_1770
    internal import Numeric
    public import Rational
    public import Signal

    extension Signal.Mix where Sample == Float {
        public init(
            depth: Signal<Float>.Decibel,
            full: Signal<Float>.Gain,
            over bed: Signal<Float>,
            attack: Rational,
            release: Rational
        ) throws(ITU.R.BS.`1770`.Error) {
            let level = try ITU.R.BS.`1770`.Programme(bed).loudness.lufs
            self.init(depth: depth, full: Float(Double.math.pow(10, level / 20) * Double(full.value)), attack: attack, release: release)
        }

        public func mixed(
            _ music: Signal<Float>,
            under voice: Signal<Float>,
            by difference: Signal<Float>.Decibel,
            loudness: ITU.R.BS.`1770`.Loudness,
            ceiling: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> Signal<Float> {
            let bed = try ducking(music, under: voice, by: difference).ducked
            let whole = try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in try bed.mixed(with: voice, at: 0) }
            return try whole.normalized(to: loudness, below: ceiling)
        }

        public func ducking(
            _ music: Signal<Float>,
            under voice: Signal<Float>,
            by difference: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> (open: Signal<Float>, ducked: Signal<Float>) {
            let bed = try music.balanced(under: voice, by: difference)
            return (bed, try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in try ducked(bed, under: voice) })
        }

        public func mixed(
            music: Signal<Float>,
            effects: Signal<Float>,
            voice: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness,
            peak: Signal<Float>.Decibel,
            loudness: ITU.R.BS.`1770`.Loudness,
            ceiling: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> Signal<Float> {
            let level = try Self.level(voice, speech: speech, peak: peak)
            let whole = try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in try mixed(music, with: effects, under: level) }
            return try whole.normalized(to: loudness, below: ceiling)
        }

        public func ducking(
            music: Signal<Float>,
            voice: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness,
            peak: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> (open: Signal<Float>, ducked: Signal<Float>) {
            let level = try Self.level(voice, speech: speech, peak: peak)
            return try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in try ducking(music, under: level) }
        }

        public func apart(
            music: Signal<Float>,
            effects: Signal<Float>,
            voice: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness,
            peak: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> (voice: Signal<Float>, under: Signal<Float>) {
            let level = try Self.level(voice, speech: speech, peak: peak)
            return try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in
                try (level.panned(0), under(music, with: effects, key: level))
            }
        }

        static var lowest: Float { 80 }

        static func level(
            _ voice: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness,
            peak: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> Signal<Float> {
            let said = try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in try Signal<Float>(rate: voice.rate, channels: [voice.channel(0)]) }
            let lowest = Self.lowest
            return try said.filtered(.high, damping: Float(2).squareRoot(), cutoff: { _ in lowest }).normalized(to: speech, below: peak)
        }
    }
#endif
