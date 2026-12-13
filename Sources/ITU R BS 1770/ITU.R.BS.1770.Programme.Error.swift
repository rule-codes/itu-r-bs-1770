extension ITU.R.BS.`1770`.Programme {
    public enum Error: Swift::Error, Sendable, Hashable {
        case lengths([Int])
        case weights(channels: Int, weights: Int)
    }
}
