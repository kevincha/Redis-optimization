import Foundation

/// A coarse region of the face that an observation can be associated with.
///
/// These are deliberately broad. The heuristic analyzer samples symmetric
/// regions, so observations are reported at the granularity of "cheeks",
/// "T-zone", or the whole face rather than precise coordinates.
enum FaceRegion: String, CaseIterable, Identifiable, Equatable {
    case overall = "Overall"
    case tZone = "T-zone"
    case cheeks = "Cheeks"
    case forehead = "Forehead"
    case chin = "Chin"

    var id: String { rawValue }
}
