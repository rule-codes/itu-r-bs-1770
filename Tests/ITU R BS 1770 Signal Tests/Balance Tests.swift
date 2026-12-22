#if Signal
    import ITU_R_BS_1770_Signal
    import Numeric
    import Signal
    import Testing

    @Suite struct `Balance Tests` {
        static func sine(_ frequency: Double, level: Double, seconds: Double = 3) throws -> Signal<Float> {
            try Signal(rate: try Rate(Integer(48_000)), channels: 2, count: Cardinal(UInt(seconds * 48_000))) { tick, _ in
                Float(level * Double.math.sin(2 * Double.pi * frequency * Double(Int(bitPattern: tick)) / 48_000))
            }
        }

        @Test(arguments: [Signal<Float>.Decibel(0), 3, 10])
        func `A balanced sound's loudest moment stands the difference under the other's median moment`(difference: Signal<Float>.Decibel) throws {
            let music = try Self.sine(220, level: 0.3)
            let effects = try Self.sine(1_000, level: 0.05)
            let balanced = try effects.balanced(under: music, by: difference)
            let moments = try ITU.R.BS.`1770`.Programme(music).momentary.sorted()
            let loudest = try ITU.R.BS.`1770`.Programme(balanced).momentary.max() ?? .silence
            #expect(abs(loudest - moments[moments.count / 2].shifted(by: -Double(difference.value))) < 0.01, "\(loudest)")
        }

        @Test
        func `Blocks at or under the gate do not count toward the median`() throws {
            let quiet = try Self.sine(220, level: 0.003, seconds: 6)
            let loud = try Self.sine(220, level: 0.3, seconds: 2)
            let music = try quiet.mixed(with: loud)
            let effects = try Self.sine(1_000, level: 0.05)
            let gated = try effects.balanced(under: music, by: 0, gate: -40)
            let ungated = try effects.balanced(under: music, by: 0)
            let level = try ITU.R.BS.`1770`.Programme(loud).momentary.max() ?? 0
            #expect(abs((try ITU.R.BS.`1770`.Programme(gated).momentary.max() ?? 0) - level) < 0.5)
            #expect((try ITU.R.BS.`1770`.Programme(ungated).momentary.max() ?? 0) < level.shifted(by: -20))
        }

        @Test
        func `Silence, a sound shorter than one block, or a sound balanced under silence, is returned unchanged`() throws {
            let silence = try Signal<Float>(rate: try Rate(Integer(48_000)), channels: 2, count: 48_000, repeating: 0)
            let tone = try Self.sine(440, level: 0.2, seconds: 1)
            #expect(try silence.balanced(under: tone, by: 3) == silence)
            #expect(try tone.balanced(under: silence, by: 3) == tone)
            let short = try tone.cropped(from: .zero, count: 1_000)
            #expect(try short.balanced(under: tone, by: 3) == short)
        }
    }
#endif
