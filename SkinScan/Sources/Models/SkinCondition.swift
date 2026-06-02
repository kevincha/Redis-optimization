import Foundation

/// A broad, *educational* category of visible skin characteristic.
///
/// These are general categories anyone might describe in plain language — they
/// are **not** medical diagnoses. The app never claims a user "has" a medical
/// condition; it only notes characteristics that appear visible in a photo.
enum SkinCondition: String, CaseIterable, Identifiable, Equatable {
    case acne = "Texture & breakouts"
    case oiliness = "Oiliness & shine"
    case dryness = "Dryness & dullness"
    case redness = "Redness & irritation"
    case darkSpots = "Uneven tone & dark spots"
    case clear = "Balanced & clear"

    var id: String { rawValue }

    /// SF Symbol used to represent the category in the UI.
    var systemImage: String {
        switch self {
        case .acne: return "circle.grid.cross"
        case .oiliness: return "drop.fill"
        case .dryness: return "wind"
        case .redness: return "flame"
        case .darkSpots: return "circle.lefthalf.filled"
        case .clear: return "checkmark.seal"
        }
    }

    /// Plain-language, non-medical notes commonly *associated* with the
    /// category. Phrased as general observations, never as a diagnosis.
    var observations: [String] {
        switch self {
        case .acne:
            return [
                "Some areas show uneven texture or what looks like small bumps.",
                "Texture like this is very common and often relates to clogged pores."
            ]
        case .oiliness:
            return [
                "The skin looks shiny, which often relates to extra surface oil.",
                "Oil tends to be most noticeable across the T-zone."
            ]
        case .dryness:
            return [
                "The skin looks a little flat or dull in places.",
                "Dullness is often associated with dryness or dehydration."
            ]
        case .redness:
            return [
                "Some areas look pinker or redder than the surrounding skin.",
                "Visible redness can simply mean the skin is warm, sensitive, or recently active."
            ]
        case .darkSpots:
            return [
                "Skin tone looks slightly uneven in places.",
                "Uneven tone is common and often relates to past marks or sun exposure."
            ]
        case .clear:
            return [
                "Skin tone and texture look fairly even in this photo.",
                "A simple, consistent routine is usually all that's needed to maintain this."
            ]
        }
    }
}
