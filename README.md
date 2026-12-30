# itu-r-bs-1770

An independent implementation of ITU R BS 1770. Not affiliated with, endorsed by or certified by the ITU.

Use this package when you need the integrated or momentary loudness of a piece of audio in LUFS, or its true peak in dBTP, as ITU-R BS.1770 defines them.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/itu-r-bs-1770", branch: "main")`
- `.product(name: "ITU R BS 1770", package: "itu-r-bs-1770")`
- `.product(name: "ITU R BS 1770 Signal", package: "itu-r-bs-1770")`, which needs `traits: ["Signal"]` on the `.package` line

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `ITU R BS 1770` (library)
- `ITU R BS 1770 Signal` (library)

## Traits

- `Signal`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### ITU_R_BS_1770

- `ITU.R.BS.1770` (enum)
- `ITU.R.BS.1770.Biquad` (struct)
- `ITU.R.BS.1770.Loudness` (struct)
- `ITU.R.BS.1770.Programme` (struct)
- `ITU.R.BS.1770.Programme.Error` (enum)

### ITU_R_BS_1770_Signal

- `ITU.R.BS.1770.Error` (enum)
