#if Signal
    public import ITU_R_BS_1770
    public import Signal

    extension ITU.R.BS.`1770` {
        public enum Error: Swift::Error, Hashable, Sendable {
            case signal(Signal<Float>.Error)
            case programme(ITU.R.BS.`1770`.Programme.Error)
        }
    }

    extension ITU.R.BS.`1770`.Error {
        static func lifted<Result>(_ make: () throws(Signal<Float>.Error) -> Result) throws(ITU.R.BS.`1770`.Error) -> Result {
            do throws(Signal<Float>.Error) {
                return try make()
            } catch {
                throw .signal(error)
            }
        }
    }
#endif
