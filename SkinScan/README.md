# SkinScan

A SwiftUI iOS app that captures a photo of your face and surfaces **general,
educational observations** about visible skin characteristics — shine/oiliness,
redness, texture/breakouts, dryness — and then suggests **types** of skincare
products that are commonly associated with those characteristics.

Recognition is powered by **OpenAI's multimodal (vision) API**: the photo is
sent to an OpenAI model that returns a structured description of visible
characteristics, which the app maps to product-type suggestions.

> [!IMPORTANT]
> **SkinScan is not a medical device and does not provide medical advice,
> diagnosis, or treatment.** It produces general, non-medical observations from
> a photo and suggests *categories* of skincare products for educational
> purposes only. It does not detect, diagnose, or rule out any disease or
> condition. Always consult a licensed dermatologist or other qualified health
> professional for any concern about your skin.

## Features

- 📸 Front-camera capture, or pick an existing photo from your library
- 🤖 Recognition via **OpenAI's multimodal (vision) API**, returning structured,
  non-medical observations
- 🔬 A pluggable `SkinAnalyzing` pipeline — swap the OpenAI backend for an
  on-device `HeuristicSkinAnalyzer` (Apple Vision) or any Core ML model
- 🧴 Product-**type** recommendations mapped from the observations (e.g. "gentle
  salicylic-acid cleanser") by a deterministic engine, so the suggestion text
  stays free of medical/prescription language
- 🔑 API key entered in-app (stored in the **Keychain**) or baked in at build time
- ⚠️ First-run disclaimer the user must acknowledge, including that photos are
  sent to OpenAI

## Architecture

```
Sources/
├── App/            App entry point + root view + first-run disclaimer gate
├── Models/         Plain value types: SkinCondition, SkinFinding, AnalysisResult,
│                   ProductRecommendation, FaceRegion
├── Analysis/       SkinAnalyzing protocol, RecommendationEngine,
│                   HeuristicSkinAnalyzer (on-device), MockSkinAnalyzer, and
│                   OpenAI/ (OpenAIClient + OpenAISkinAnalyzer — the default)
├── Configuration/  KeychainStore + APIKeyProvider (key resolution)
├── Camera/         CameraManager (AVFoundation) + CameraPreview (UIViewRepresentable)
├── ViewModels/     ScanViewModel — orchestrates capture → analysis → result
└── Views/          ScanView, ResultsView, DisclaimerView, SettingsView, subviews
Tests/
└── SkinScanTests/  Unit tests for the recommendation engine, API parsing, and analyzers
```

The recognition backend is intentionally swappable behind `SkinAnalyzing`:

- **`OpenAISkinAnalyzer`** (default) — sends the photo to OpenAI's vision model
  and parses a strict JSON response. The product suggestions are then derived by
  the deterministic `RecommendationEngine`, not the LLM, so they never drift into
  medical/prescription language.
- **`HeuristicSkinAnalyzer`** — a fully on-device fallback using Apple Vision.
- To use your own Core ML model, implement `SkinAnalyzing` and pass it to
  `ScanViewModel(analyzer:)` in `ScanView`.

## Requirements

- Xcode 15+
- iOS 16.0+ deployment target
- [XcodeGen](https://github.com/yonsei/XcodeGen) (`brew install xcodegen`)
- An [OpenAI API key](https://platform.openai.com/api-keys) with access to a
  vision-capable model (default: `gpt-4o-mini`)

## Getting started

```bash
# 1. Generate the Xcode project from project.yml
xcodegen generate

# 2. Open it
open SkinScan.xcodeproj

# 3. Select the SkinScan scheme and run on a device (camera) or the simulator
#    (use "Choose photo" — the simulator has no camera).
```

The `.xcodeproj` and the generated `Resources/Info.plist` are intentionally
**git-ignored**; `project.yml` is the single source of truth. Re-run
`xcodegen generate` after pulling changes.

### Provide your OpenAI API key

Pick one of:

1. **In the app (recommended for development).** Run the app, tap the ⚙️ gear,
   and paste your key. It's stored in the device **Keychain** and used only when
   you scan. No rebuild needed.
2. **At build time.** Copy `Config/Secrets.example.xcconfig` to
   `Config/Secrets.xcconfig` (git-ignored), add your key, wire it up via
   `configFiles` in `project.yml` (instructions are in the example file), and
   re-run `xcodegen generate`. The key flows into Info.plist via the
   `OPENAI_API_KEY` entry.

The model is configurable — change the `model:` argument where
`OpenAISkinAnalyzer` is constructed in `ScanView`, or when you build the
analyzer yourself.

> A key embedded in an app binary can be extracted. For anything beyond personal
> use, proxy requests through your own backend and point `OpenAIClient.baseURL`
> at it instead of shipping a key.

## Testing

```bash
xcodegen generate
xcodebuild test \
  -scheme SkinScan \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

## Privacy

With the default OpenAI backend, **your photo is sent to OpenAI's API** over a
secure (HTTPS) connection to be analyzed; handling of that data is governed by
OpenAI's policies. The app itself does not store or transmit your photo anywhere
else, and the resized JPEG it sends is kept small. Only scan yourself or someone
who has clearly consented.

If you need fully on-device processing with no network calls, switch
`ScanView` to use `HeuristicSkinAnalyzer`, which runs entirely on device via
Apple Vision.

## License

MIT — see [LICENSE](LICENSE).
