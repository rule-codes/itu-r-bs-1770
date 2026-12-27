#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ITU_R_BS_1770
    import Testing

    extension Allocations {
        static let stereo: [[Float]] = [[0, 0], [0, 0]]

        @Test
        func `Programme without weights builds its array of weights`() {
            Self.record("ITU.R.BS.`1770`.Programme.init(channels:rate:weights:)", expected: 1) {
                do throws(ITU.R.BS.`1770`.Programme.Error) {
                    Benchmark.consume(try ITU.R.BS.`1770`.Programme(channels: Self.stereo, rate: 48_000))
                } catch {}
            }
        }

        static let second: [Float] = (0..<48_000).map { $0 % 48 < 24 ? 0.25 : -0.25 }

        @Test
        func `Programme loudness allocates per channel and pass, not per block`() throws {
            let programme = try ITU.R.BS.`1770`.Programme(channels: [Self.second, Self.second], rate: 48_000)
            Self.record("ITU.R.BS.`1770`.Programme.loudness", expected: 23) {
                Benchmark.consume(programme.loudness)
            }
        }

        @Test
        func `Programme momentary allocates per channel and pass, not per block`() throws {
            let programme = try ITU.R.BS.`1770`.Programme(channels: [Self.second, Self.second], rate: 48_000)
            Self.record("ITU.R.BS.`1770`.Programme.momentary", expected: 18) {
                Benchmark.consume(programme.momentary)
            }
        }

        @Test
        func `Programme peaks allocates two arrays a channel and the array that holds them`() throws {
            let programme = try ITU.R.BS.`1770`.Programme(channels: [Self.second, Self.second], rate: 48_000)
            Self.record("ITU.R.BS.`1770`.Programme.peaks", expected: 5) {
                Benchmark.consume(programme.peaks)
            }
        }

        @Test
        func `Programme peak allocates two arrays a channel`() throws {
            let programme = try ITU.R.BS.`1770`.Programme(channels: [Self.second, Self.second], rate: 48_000)
            Self.record("ITU.R.BS.`1770`.Programme.peak", expected: 4) {
                Benchmark.consume(programme.peak)
            }
        }
    }
#endif
