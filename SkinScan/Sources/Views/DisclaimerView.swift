import SwiftUI

/// The medical/educational disclaimer. Shown full-screen on first run (the user
/// must accept) and also reachable as an informational sheet later.
struct DisclaimerView: View {
    enum Mode {
        case firstRun
        case info
    }

    let mode: Mode
    var onAccept: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Label("Before you start", systemImage: "hand.raised.fill")
                    .font(.title2.bold())
                    .padding(.top, mode == .firstRun ? 32 : 8)

                Text("SkinScan is an educational tool, not a medical device.")
                    .font(.headline)

                disclaimerPoint(
                    icon: "stethoscope",
                    text: "It does **not** provide medical advice, diagnosis, or treatment, and it cannot detect or rule out any disease or condition."
                )
                disclaimerPoint(
                    icon: "eye",
                    text: "It only describes **general, visible characteristics** in a photo — like shine, redness, or texture — and suggests **types** of skincare products to explore."
                )
                disclaimerPoint(
                    icon: "cross.case",
                    text: "Please see a licensed dermatologist or other qualified professional about any concern, new or changing spot, or persistent symptom."
                )
                disclaimerPoint(
                    icon: "network",
                    text: "To analyze your skin, your photo is **sent to OpenAI's API** over a secure connection and processed there. Only scan yourself, or someone who has clearly agreed."
                )

                if mode == .firstRun {
                    Button(action: { onAccept?() }) {
                        Text("I understand — continue")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding(.top, 8)
                }
            }
            .padding()
        }
        .toolbar {
            if mode == .info {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func disclaimerPoint(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            Text(.init(text))
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview("First run") {
    DisclaimerView(mode: .firstRun) {}
}

#Preview("Info") {
    NavigationStack {
        DisclaimerView(mode: .info)
    }
}
