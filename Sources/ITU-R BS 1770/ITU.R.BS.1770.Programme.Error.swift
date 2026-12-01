extension ITU.R.BS.`1770`.Programme {
    /// Why a programme can't be made from the given channels and weights.
    public enum Error: Swift::Error, Sendable, Hashable {
        /// The channels hold different numbers of samples; the payload lists each channel's count.
        case lengths([Int])
        /// The weights don't match the channels one to one.
        case weights(channels: Int, weights: Int)
    }
}
