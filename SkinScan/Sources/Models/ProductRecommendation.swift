import Foundation

/// A suggested *type* of skincare product (never a specific brand or a
/// prescription) mapped from one or more observations.
struct ProductRecommendation: Identifiable, Equatable {
    let id: UUID
    /// The product category, e.g. "Gentle salicylic-acid cleanser".
    let category: String
    /// Why this category was suggested, in plain language.
    let reason: String
    /// Key ingredients commonly found in this category, for the user to look for.
    let keyIngredients: [String]

    init(id: UUID = UUID(),
         category: String,
         reason: String,
         keyIngredients: [String]) {
        self.id = id
        self.category = category
        self.reason = reason
        self.keyIngredients = keyIngredients
    }
}
