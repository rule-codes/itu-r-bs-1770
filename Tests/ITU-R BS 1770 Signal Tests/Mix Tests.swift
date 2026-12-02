#if Signal
    import ITU_R_BS_1770_Signal
    import Numeric
    import Rational
    import Signal
    import Testing

    @Suite struct `Mix Tests` {
        @Test func `a mix over a bed is full at the share of the bed's integrated loudness as an amplitude`() throws {
            let rate = try Rate(Integer(48_000))
            let bed = try Signal<Float>(rate: rate, channels: 2, count: 96_000) { tick, _ in
                Float(0.3 * Double.math.sin(2 * Double.pi * 440 * Double(Int(bitPattern: tick)) / 48_000))
            }
            let level = try ITU.R.BS.`1770`.Programme(bed).loudness.lufs
            let mix = try Signal<Float>.Mix(depth: 4, full: 1.5, over: bed, attack: .half, release: .half)
            #expect(mix.full == Float(Double.math.pow(10, level / 20) * 1.5))
            #expect(mix.depth == 4 && mix.attack == .half && mix.release == .half)
        }

        @Test func `the voice and what lies under it, added, are the mix`() throws {
            let rate = try Rate(Integer(48_000))
            func tone(_ cycles: Double, _ level: Double, channels: Cardinal) throws -> Signal<Float> {
                try Signal<Float>(rate: rate, channels: channels, count: 96_000) { tick, _ in
                    Float(level * Double.math.sin(2 * Double.pi * cycles * Double(Int(bitPattern: tick)) / 48_000))
                }
            }
            let music = try tone(220, 0.3, channels: 2)
            let effects = try tone(1760, 0.05, channels: 2)
            let voice = try tone(440, 0.2, channels: 1)
            let mix = try Signal<Float>.Mix(depth: 9, full: 1, over: music, attack: .half, release: .half)
            let apart = try mix.apart(music: music, effects: effects, voice: voice, speech: -19, peak: -2)
            let whole = try mix.mixed(music: music, effects: effects, voice: voice, speech: -19, peak: -2, loudness: -16, ceiling: -1)
            let added = try apart.under.mixed(with: apart.voice, at: 0).normalized(to: -16, below: -1)
            #expect(added == whole)
        }
    }
#endif
