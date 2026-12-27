#if Signal
    public import ITU_R_BS_1770
    public import Signal

    extension ITU.R.BS.`1770`.Programme {
        public init(_ sound: Signal<Float>) throws(ITU.R.BS.`1770`.Error) {
            let channels = try ITU.R.BS.`1770`.Error.lifted { () throws(Signal<Float>.Error) in
                try (0..<Int(bitPattern: sound.channels)).map { (channel: Int) throws(Signal<Float>.Error) in
                    try sound.channel(Ordinal(UInt(channel)))
                }
            }
            do throws(ITU.R.BS.`1770`.Programme.Error) {
                try self.init(channels: channels, rate: sound.rate.frequency.approximation(as: Double.self))
            } catch {
                throw .programme(error)
            }
        }
    }
#endif
