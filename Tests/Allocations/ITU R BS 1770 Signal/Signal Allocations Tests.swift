#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ITU_R_BS_1770_Signal
    import Testing

    extension Allocations {
        static func square(_ level: Float) throws -> Signal<Float> {
            try Signal(rate: try Rate(48_000), channels: 2, count: 48_000) { tick, _ in
                Int(bitPattern: tick) % 48 < 24 ? level : -level
            }
        }

        @Test
        func `Signal normalized allocates per pass, not per block`() throws {
            let sound = try Self.square(0.25)
            Self.record("Signal.normalized(to:below:)", expected: 85) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try sound.normalized(to: -23, below: -1))
                } catch {}
            }
        }

        @Test
        func `Signal balanced allocates per programme, not per block`() throws {
            let sound = try Self.square(0.25)
            let other = try Self.square(0.125)
            Self.record("Signal.balanced(under:by:gate:)", expected: 49) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try sound.balanced(under: other, by: 3))
                } catch {}
            }
        }

        @Test
        func `Programme of a sound allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            Self.record("ITU.R.BS.`1770`.Programme.init(_:)", expected: 4) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try ITU.R.BS.`1770`.Programme(music))
                } catch {}
            }
        }

        @Test
        func `Mix over a bed allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            Self.record("Signal.Mix.init(depth:full:over:attack:release:)", expected: 33) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try Signal<Float>.Mix(depth: 9, full: 1, over: music, attack: .half, release: .half))
                } catch {}
            }
        }

        @Test
        func `Mix mixed under a voice allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            let mix = Signal<Float>.Mix(depth: 9)
            Self.record("Signal.Mix.mixed(_:under:by:loudness:ceiling:)", expected: 140) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try mix.mixed(music, under: music, by: 4, loudness: -23, ceiling: -1))
                } catch {}
            }
        }

        @Test
        func `Mix ducking under a voice allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            let mix = Signal<Float>.Mix(depth: 9)
            Self.record("Signal.Mix.ducking(_:under:by:)", expected: 54) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try mix.ducking(music, under: music, by: 4))
                } catch {}
            }
        }

        @Test
        func `Mix mixed with effects allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            let mix = Signal<Float>.Mix(depth: 9)
            let voice = try Signal(rate: music.rate, channels: [try music.channel(0)])
            Self.record("Signal.Mix.mixed(music:effects:voice:speech:peak:loudness:ceiling:)", expected: 169) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try mix.mixed(music: music, effects: music, voice: voice, speech: -23, peak: -2, loudness: -23, ceiling: -1))
                } catch {}
            }
        }

        @Test
        func `Mix ducking under speech allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            let mix = Signal<Float>.Mix(depth: 9)
            let voice = try Signal(rate: music.rate, channels: [try music.channel(0)])
            Self.record("Signal.Mix.ducking(music:voice:speech:peak:)", expected: 71) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try mix.ducking(music: music, voice: voice, speech: -23, peak: -2))
                } catch {}
            }
        }

        @Test
        func `Mix apart allocates per signal and pass, not per block`() throws {
            let music = try Self.square(0.25)
            let mix = Signal<Float>.Mix(depth: 9)
            let voice = try Signal(rate: music.rate, channels: [try music.channel(0)])
            Self.record("Signal.Mix.apart(music:effects:voice:speech:peak:)", expected: 83) {
                do throws(ITU.R.BS.`1770`.Error) {
                    Benchmark.consume(try mix.apart(music: music, effects: music, voice: voice, speech: -23, peak: -2))
                } catch {}
            }
        }
    }
#endif
