#if Signal
    public import ITU_R_BS_1770
    public import Signal

    extension ITU.R.BS.`1770`.Programme {
        public init(_ sound: Signal<Float>) throws(ITU.R.BS.`1770`.Error) {
            let channels = (0..<Int(bitPattern: sound.channels)).map { sound.channel(Ordinal(UInt($0))) }
            do throws(ITU.R.BS.`1770`.Programme.Error) {
                try self.init(channels: channels, rate: sound.rate.frequency.approximation(as: Double.self))
            } catch {
                throw .programme(error)
            }
        }
    }
#endif
