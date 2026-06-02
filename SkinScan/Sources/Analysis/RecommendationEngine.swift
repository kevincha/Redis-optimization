import Foundation

/// Maps observations to suggested product *types*.
///
/// This is a pure, deterministic function so it's easy to unit-test and to
/// reason about. It never recommends a specific brand or anything requiring a
/// prescription — only general ingredient/product categories.
enum RecommendationEngine {

    static func recommendations(for findings: [SkinFinding]) -> [ProductRecommendation] {
        let conditions = Set(findings.map(\.condition))
        var recommendations: [ProductRecommendation] = []

        // A gentle cleanser and daily sunscreen are good for essentially everyone,
        // so they anchor every routine.
        recommendations.append(
            ProductRecommendation(
                category: "Gentle, non-stripping cleanser",
                reason: "A mild cleanser is the foundation of any routine and suits all skin types.",
                keyIngredients: ["Glycerin", "Ceramides", "Mild surfactants"]
            )
        )

        if conditions.contains(.acne) {
            recommendations.append(
                ProductRecommendation(
                    category: "Salicylic-acid (BHA) treatment",
                    reason: "Some uneven texture was visible; BHA exfoliates inside pores to smooth texture over time.",
                    keyIngredients: ["Salicylic acid (0.5–2%)", "Niacinamide"]
                )
            )
        }

        if conditions.contains(.oiliness) {
            recommendations.append(
                ProductRecommendation(
                    category: "Lightweight, oil-free moisturizer",
                    reason: "The skin looked shiny; a gel or oil-free lotion hydrates without adding heaviness.",
                    keyIngredients: ["Niacinamide", "Hyaluronic acid", "Zinc PCA"]
                )
            )
        }

        if conditions.contains(.dryness) {
            recommendations.append(
                ProductRecommendation(
                    category: "Rich barrier-repair moisturizer",
                    reason: "The skin looked a little dull/dry; richer creams help hold moisture in.",
                    keyIngredients: ["Ceramides", "Squalane", "Shea butter"]
                )
            )
        }

        if conditions.contains(.redness) {
            recommendations.append(
                ProductRecommendation(
                    category: "Soothing, fragrance-free serum",
                    reason: "Some visible redness was noted; calming ingredients can reduce the look of irritation.",
                    keyIngredients: ["Centella asiatica", "Niacinamide", "Allantoin"]
                )
            )
        }

        if conditions.contains(.darkSpots) {
            recommendations.append(
                ProductRecommendation(
                    category: "Brightening vitamin-C serum",
                    reason: "Tone looked slightly uneven; antioxidants can help even the look of skin over time.",
                    keyIngredients: ["Vitamin C", "Niacinamide", "Alpha arbutin"]
                )
            )
        }

        // Sunscreen closes out every routine.
        recommendations.append(
            ProductRecommendation(
                category: "Broad-spectrum SPF 30+ sunscreen",
                reason: "Daily sun protection supports every other step and helps prevent uneven tone.",
                keyIngredients: ["Zinc oxide", "Titanium dioxide", "Broad-spectrum UV filters"]
            )
        )

        return recommendations
    }
}
