import SwiftUI

/// Lets the user paste an OpenAI API key (stored in the Keychain) and review
/// the privacy disclaimer.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var keyInput = ""
    @State private var hasSavedKey = false

    private let keychain = KeychainStore(service: DefaultAPIKeyProvider.keychainService)
    private let account = DefaultAPIKeyProvider.keychainAccount

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("sk-…", text: $keyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("OpenAI API key")
                } footer: {
                    Text("Stored in this device's Keychain and sent only to OpenAI when you scan. For a shipping app, proxy requests through your own backend instead of putting a key in the app.")
                }

                Section {
                    Button("Save key", action: save)
                        .disabled(trimmedInput.isEmpty)
                    if hasSavedKey {
                        Button("Remove saved key", role: .destructive, action: clear)
                    }
                } footer: {
                    if hasSavedKey {
                        Label("A key is saved on this device.", systemImage: "checkmark.seal")
                            .foregroundStyle(.green)
                    } else {
                        Label("No key saved yet.", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }

                Section {
                    NavigationLink("Disclaimer & privacy") {
                        DisclaimerView(mode: .info)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { refreshSavedState() }
        }
    }

    private var trimmedInput: String {
        keyInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func save() {
        keychain.set(trimmedInput, for: account)
        keyInput = ""
        refreshSavedState()
        dismiss()
    }

    private func clear() {
        keychain.set(nil, for: account)
        refreshSavedState()
    }

    private func refreshSavedState() {
        hasSavedKey = !(keychain.string(for: account) ?? "").isEmpty
    }
}

#Preview {
    SettingsView()
}
