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
    }
#endif
