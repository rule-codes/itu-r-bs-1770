#if Signal
    import ITU_R_BS_1770_Signal
    import Numeric
    import Signal
    import Testing

    @Suite struct `Loudness Tests` {
        static func mix(level: Float = 0.3) throws -> Signal<Float> {
            let hertz = 48_000.0
            return try Signal(rate: try Rate(Integer(48_000)), channels: 2, count: 144_000) { tick, channel in
                let t = Double(Int(bitPattern: tick)) / hertz
                let side = Double(Int(bitPattern: channel))
                let swell = 0.6 + 0.4 * Double.math.sin(2 * Double.pi * 0.5 * t)
                let tones =
                    Double.math.sin(2 * Double.pi * 220 * t + side)
                    + 0.6 * Double.math.sin(2 * Double.pi * 330 * t)
                    + 0.4 * Double.math.sin(2 * Double.pi * (1_250 + 10 * side) * t)
                return Float(swell * tones) * level
            }
        }

        @Test(arguments: [(ITU.R.BS.`1770`.Loudness(-14.0), Signal<Float>.Decibel(-1.0)), (-23.0, -1.0), (-9.0, -1.5)])
        func `a sound brought to a loudness measures within 0.1 LU of it and its true peak at or under the ceiling`(target: (loudness: ITU.R.BS.`1770`.Loudness, ceiling: Signal<Float>.Decibel)) throws
        {
            let loud = try Self.mix().normalized(to: target.loudness, below: target.ceiling)
            let measured = try ITU.R.BS.`1770`.Programme(loud)
            #expect(abs(measured.loudness - target.loudness) <= 0.1, "\(measured.loudness) LUFS")
            #expect(measured.peak <= Double(target.ceiling.value), "\(measured.peak) dBTP")
            #expect(loud.rate == (try Self.mix()).rate && loud.channels == 2 && loud.count == 144_000)
        }

        @Test func `a sound the limiter holds back in the first pass is brought to its loudness by a later one`() throws {
            let sound = try Self.mix().cropped(from: .zero, count: 48_000)
            let measured = try ITU.R.BS.`1770`.Programme(try sound.normalized(to: -6, below: -1))
            #expect(abs(measured.loudness - -6) <= 0.1, "\(measured.loudness) LUFS")
            #expect(measured.peak <= -1, "\(measured.peak) dBTP")
        }

        @Test func `a sound under a ceiling of no amplitude is silence`() throws {
            let sound = try Self.mix().cropped(from: .zero, count: 24_000)
            let held = try sound.normalized(to: -14, below: Signal<Float>.Decibel(-.infinity))
            #expect(held.samples.allSatisfy { $0 == 0 })
            #expect(held.count == 24_000)
        }

        @Test func `a sound of one channel is brought to its loudness too`() throws {
            let mono = try Signal(rate: try Rate(Integer(48_000)), channels: [try Self.mix().channel(0)])
            let measured = try ITU.R.BS.`1770`.Programme(try mono.normalized(to: -16, below: -1))
            #expect(abs(measured.loudness - -16) <= 0.1 && measured.peak <= -1)
        }

        @Test func `silence and a sound shorter than one block are returned unchanged`() throws {
            let rate = try Rate(Integer(48_000))
            let silence = try Signal<Float>(rate: rate, channels: 2, count: 48_000, repeating: 0)
            #expect(try silence.normalized(to: -14, below: -1) == silence)
            let short = try Self.mix().cropped(from: .zero, count: 1_000)
            #expect(try short.normalized(to: -14, below: -1) == short)
        }

        @Test(arguments: [Integer(4), Integer(1) << 100])
        func `a sound at a rate without blocks is refused`(frequency: Integer) throws {
            let sound = try Signal<Float>(rate: try Rate(frequency), channels: 1, count: 8, repeating: 0.5)
            let hertz = sound.rate.frequency.approximation(as: Double.self)
            #expect(throws: ITU.R.BS.`1770`.Error.programme(.rate(hertz))) { try sound.normalized(to: -14, below: -1) }
            #expect(throws: ITU.R.BS.`1770`.Error.programme(.rate(hertz))) { try ITU.R.BS.`1770`.Programme(sound) }
        }

        @Test func `a programme of a sound has its channels at its rate`() throws {
            let sound = try Self.mix()
            let programme = try ITU.R.BS.`1770`.Programme(sound)
            #expect(try programme.rate == 48_000 && programme.channels == [sound.channel(0), sound.channel(1)])
        }

        @Test func `a sound the passes cannot settle is still held at or under the ceiling`() throws {
            let hertz = 48_000.0
            let spiky = try Signal(rate: try Rate(Integer(48_000)), channels: 2, count: 144_000) { tick, channel in
                let index = Int(bitPattern: tick)
                let t = Double(index) / hertz
                let bed = 0.05 * Double.math.sin(2 * Double.pi * 180 * t + Double(Int(bitPattern: channel)))
                return Float(index % 887 == 0 ? 1 : bed)
            }
            let measured = try ITU.R.BS.`1770`.Programme(try spiky.normalized(to: -6, below: -1))
            #expect(measured.peak <= -1, "\(measured.peak) dBTP")
        }
    }
#endif
