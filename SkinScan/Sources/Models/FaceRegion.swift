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

    /// Stable key used when talking to the analysis API.
    var apiKey: String {
        switch self {
        case .overall: return "overall"
        case .tZone: return "t_zone"
        case .cheeks: return "cheeks"
        case .forehead: return "forehead"
        case .chin: return "chin"
        }
    }

    /// Map a key returned by the API (tolerant of common variants) to a case.
    init?(apiKey: String) {
        switch apiKey.lowercased().replacingOccurrences(of: "-", with: "_") {
        case "overall", "face", "all", "whole_face":
            self = .overall
        case "t_zone", "tzone":
            self = .tZone
        case "cheeks", "cheek":
            self = .cheeks
        case "forehead":
            self = .forehead
        case "chin", "jaw", "jawline":
            self = .chin
        default:
            return nil
        }
    }
}
