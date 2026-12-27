extension ITU.R.BS.`1770`.Programme {
    public enum Error: Swift::Error, Hashable {
        case lengths([Int])
        case weights(channels: Int, weights: Int)
        case rate(Double)
    }
}
