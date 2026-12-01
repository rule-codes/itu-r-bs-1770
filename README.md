# itu-r-bs-1770

Use this package when you need the integrated or momentary loudness of a piece of audio in LUFS, or its true peak in dBTP, as ITU-R BS.1770 defines them. Start from `ITU.R.BS.`1770`.Programme`, with one sample array per channel. Use `ITU.R.BS.`1770`.Biquad` only if you want the K-weighting filters on their own. `ITU-R BS 1770 Signal`, behind the package's `Signal` trait, which brings swift-signal into the graph, measures a `Signal<Float>` of swift-signal and sets its loudness: `ITU.R.BS.`1770`.Programme(_:)`, `normalized(to:below:)`, `balanced(under:by:gate:)`, and the steps of a `Signal.Mix` that need a loudness. It holds no target loudness of its own: every loudness and ceiling is the caller's.

## Laws

- Samples are linear, with full scale at 1.0.
- The K-weighting is derived for any sample rate. At 48 kHz it reproduces the coefficients the recommendation tabulates.
- Loudness is measured over 400 ms blocks that overlap by 75 %. A partial block at the end is not measured. Blocks below -70 LUFS are dropped, then blocks more than 10 LU below the loudness of the rest are dropped.
- Silence, and a programme shorter than one block, measure negative infinity.
- `momentary` is the loudness of each 400 ms block, a block every 100 ms from the start, without gating: one value per block the integrated loudness weighs.
- Every channel weighs 1.0 unless you pass weights. Surround channels need 1.41 from the caller.
- `ITU.R.BS.`1770`.Programme.init(channels:rate:weights:)` throws unless every channel has the same length and, when you pass weights, there is exactly one per channel.
- True peak is the highest absolute value over all channels after four times oversampling. It is never below the highest sample, and silence measures negative infinity.
- `peaks` gives the true peak at each sample of each channel, linear: the highest of the sample and the three oversampled points between it and the next. It is never below the sample.
- `peak` and `peaks` cost one pass over each channel: 96 multiply-adds per sample and two arrays per channel, with no allocation per sample, so a test can afford them in a debug build. `peak` is the largest of `peaks`.
- `loudness`, `momentary`, `peak` and `peaks` are computed again on every access. Nothing is cached.
- `ITU.R.BS.`1770`.Biquad.filtered(_:)` starts from zero history on every call.
- `ITU.R.BS.`1770`.Programme(_:)` of a `Signal<Float>` measures each of its channels at weight 1, at its rate. The glue's operations fail with `ITU.R.BS.`1770`.Error`: `.programme` for the measurement's refusal, `.signal` for the signal's.
- `normalized(to:below:)` brings a sound to a loudness in LUFS and holds it at or under a ceiling in dBTP: one gain takes it to the target, then a look-ahead limiter 5 ms ahead, rounded to the nearest tick, releasing within 80 ms, holds it under the ceiling, its detector the largest true peak across the channels at each tick. The result is measured, the gain corrected by how far it missed, and the limiter run again, up to four passes in all, until it is within 0.1 LU of the target and at or under the ceiling; after the fourth pass a result still over the ceiling is scaled to 0.01 dB under it. A sound with no measurable loudness, silence or shorter than one block, is returned unchanged.
- `balanced(under:by:gate:)` scales a sound by one gain so its loudest momentary loudness stands the given number of LU under the median momentary loudness of the other sound; only the other's blocks louder than the gate, the absolute gate unless given, count, and of an even number of blocks the median is the upper of the middle two. A sound with no audible block, or another with none over the gate, is returned unchanged.
- `Signal.Mix(depth:full:over:attack:release:)` is full at `full` times the bed's integrated loudness as an amplitude, 10^(LUFS / 20). `mixed(_:under:by:loudness:ceiling:)` balances the music the given LU under the voice, ducks it under the voice, lays the voice over it and normalizes the whole; `ducking(_:under:by:)` gives the balanced bed before and after it is ducked. `mixed(music:effects:voice:speech:peak:loudness:ceiling:)` first brings the voice's first channel to `speech` at or under `peak`, then is swift-signal's `mixed(_:with:under:)`, normalized; `ducking(music:voice:speech:peak:)` gives its bed before and after.
