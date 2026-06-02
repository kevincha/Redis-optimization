# SkinScan

A SwiftUI iOS app that captures a photo of your face and surfaces **general,
educational observations** about visible skin characteristics — shine/oiliness,
redness, texture/breakouts, dryness — and then suggests **types** of skincare
products that are commonly associated with those characteristics.

> [!IMPORTANT]
> **SkinScan is not a medical device and does not provide medical advice,
> diagnosis, or treatment.** It produces general, non-medical observations from
> a photo and suggests *categories* of skincare products for educational
> purposes only. It does not detect, diagnose, or rule out any disease or
> condition. Always consult a licensed dermatologist or other qualified health
> professional for any concern about your skin.

## Features

- 📸 Front-camera capture, or pick an existing photo from your library
- 🙂 On-device face detection (Apple **Vision**) — analysis only runs when a face is found
- 🔬 A pluggable `SkinAnalyzing` pipeline with a heuristic, fully on-device analyzer
- 🧴 Product-**type** recommendations mapped from the observations (e.g. "gentle
  salicylic-acid cleanser") with the reasoning and key ingredients shown
- 🔒 Everything runs on device — no images leave the phone, no network calls
- ⚠️ First-run disclaimer the user must acknowledge

## Architecture

```
Sources/
├── App/            App entry point + root view + first-run disclaimer gate
├── Models/         Plain value types: SkinCondition, SkinFinding, AnalysisResult,
│                   ProductRecommendation, FaceRegion
├── Analysis/       SkinAnalyzing protocol, HeuristicSkinAnalyzer (Vision + pixel
│                   sampling), MockSkinAnalyzer, RecommendationEngine
├── Camera/         CameraManager (AVFoundation) + CameraPreview (UIViewRepresentable)
├── ViewModels/     ScanViewModel — orchestrates capture → analysis → result
└── Views/          ScanView, ResultsView, DisclaimerView, supporting subviews
Tests/
└── SkinScanTests/  Unit tests for the recommendation engine + analyzers
```

The analyzer is intentionally swappable. `HeuristicSkinAnalyzer` ships as a
transparent, calibration-friendly baseline. To use a trained model instead,
implement `SkinAnalyzing` with a Core ML / Vision `VNCoreMLRequest` and inject it
into `ScanViewModel` — see the comments in
`Sources/Analysis/SkinAnalyzing.swift`.

## Requirements

- Xcode 15+
- iOS 16.0+ deployment target
- [XcodeGen](https://github.com/yonsei/XcodeGen) (`brew install xcodegen`)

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

## Testing

```bash
xcodegen generate
xcodebuild test \
  -scheme SkinScan \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

## Privacy

SkinScan performs all detection and analysis on device using Apple's Vision
framework and Core Graphics. It does not upload, transmit, or persist your
photos anywhere.

## License

MIT — see [LICENSE](LICENSE).
