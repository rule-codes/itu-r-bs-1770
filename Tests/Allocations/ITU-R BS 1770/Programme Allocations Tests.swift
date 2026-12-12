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
    }
#endif
