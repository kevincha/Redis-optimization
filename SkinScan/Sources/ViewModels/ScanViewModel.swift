import CoreGraphics
import Foundation

/// Drives the scan screen: takes a captured image, runs the injected analyzer,
/// and publishes a simple state machine the view renders from.
@MainActor
final class ScanViewModel: ObservableObject {

    enum State: Equatable {
        case idle
        case analyzing
        case result(AnalysisResult)
        case failed(String)
    }

    @Published private(set) var state: State = .idle

    private let analyzer: SkinAnalyzing

    /// Inject any `SkinAnalyzing` implementation. Defaults to the on-device
    /// heuristic analyzer; pass a `MockSkinAnalyzer` in previews/tests or a
    /// Core ML–backed analyzer in production.
    init(analyzer: SkinAnalyzing = HeuristicSkinAnalyzer()) {
        self.analyzer = analyzer
    }

    var isAnalyzing: Bool {
        if case .analyzing = state { return true }
        return false
    }

    func analyze(_ image: CGImage) {
        state = .analyzing
        Task { [analyzer] in
            do {
                let result = try await analyzer.analyze(image)
                self.state = .result(result)
            } catch {
                self.state = .failed(error.localizedDescription)
            }
        }
    }

    func fail(_ message: String) {
        state = .failed(message)
    }

    func reset() {
        state = .idle
    }
}
