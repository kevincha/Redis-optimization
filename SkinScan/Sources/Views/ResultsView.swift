import SwiftUI

/// Presents the observations and product-type suggestions from a scan.
struct ResultsView: View {
    let result: AnalysisResult

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    headline
                    findingsSection
                    recommendationsSection
                    footerDisclaimer
                }
                .padding()
            }
            .navigationTitle("Your scan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Sections

    private var headline: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let headline = result.headlineFinding {
                Text("Most noticeable: \(headline.condition.rawValue)")
                    .font(.title3.bold())
            } else {
                Text("Here's what we noticed")
                    .font(.title3.bold())
            }
            Text("General observations from your photo — not a diagnosis.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var findingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("What we noticed", systemImage: "eye")
            ForEach(result.findings) { finding in
                FindingCard(finding: finding)
            }
        }
    }

    private var recommendationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Product types to explore", systemImage: "bag")
            ForEach(result.recommendations) { recommendation in
                RecommendationCard(recommendation: recommendation)
            }
        }
    }

    private var footerDisclaimer: some View {
        Text("SkinScan is educational and does not provide medical advice or diagnosis. For any concern, or a new or changing spot, please consult a licensed dermatologist.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func sectionHeader(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
    }
}

/// One observation, with a confidence bar and its plain-language notes.
private struct FindingCard: View {
    let finding: SkinFinding

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(finding.condition.rawValue, systemImage: finding.condition.systemImage)
                    .font(.headline)
                Spacer()
                Text(finding.region.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                ProgressView(value: finding.confidence)
                    .tint(.accentColor)
                Text(finding.confidenceLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            ForEach(finding.condition.observations, id: \.self) { note in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 5))
                        .padding(.top, 6)
                        .foregroundStyle(.secondary)
                    Text(note)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

/// One suggested product category with its rationale and key ingredients.
private struct RecommendationCard: View {
    let recommendation: ProductRecommendation

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(recommendation.category)
                .font(.headline)
            Text(recommendation.reason)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !recommendation.keyIngredients.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(recommendation.keyIngredients, id: \.self) { ingredient in
                        Text(ingredient)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.accentColor.opacity(0.15), in: Capsule())
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    ResultsView(result: .sample)
}
