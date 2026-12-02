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

        /// The voice and what lies under it as `mixed(music:effects:voice:speech:peak:loudness:ceiling:)` adds them,
        /// before the whole is brought to its loudness: the voice at `speech` in the middle, and the music giving way
        /// under it with the effects beside it. The two added are that mix before it is levelled, so one set against
        /// the other says how far the voice lies over what could cover it.
        public func apart(
            music: Signal<Float>,
            effects: Signal<Float>,
            voice: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness,
            peak: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> (voice: Signal<Float>, under: Signal<Float>) {
            let level = try Self.level(voice, speech: speech, peak: peak)
            return try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in
                let count = level.count
                let under = try ducking(music, under: level).ducked
                    .mixed(with: try effects.fitted(to: count), at: 0)
                    .cropped(from: 0, count: count)
                return (try level.panned(0), under)
            }
        }

        static func level(
            _ voice: Signal<Float>,
            speech: ITU.R.BS.`1770`.Loudness,
            peak: Signal<Float>.Decibel
        ) throws(ITU.R.BS.`1770`.Error) -> Signal<Float> {
            let said = try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in try Signal<Float>(rate: voice.rate, channels: [voice.channel(0)]) }
            return try said.normalized(to: speech, below: peak)
        }
    }
#endif
