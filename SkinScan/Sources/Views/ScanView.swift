import AVFoundation
import PhotosUI
import SwiftUI

/// The main screen: live camera preview with a face guide, a shutter button,
/// and a "choose photo" fallback for the simulator or when the camera is
/// unavailable. Drives `ScanViewModel` and presents results in a sheet.
struct ScanView: View {
    @StateObject private var camera = CameraManager()
    // Recognition runs through OpenAI's multimodal API. The key is resolved at
    // analyze-time from the Keychain (Settings) or Info.plist.
    @StateObject private var viewModel = ScanViewModel(
        analyzer: OpenAISkinAnalyzer(apiKeyProvider: DefaultAPIKeyProvider())
    )

    @State private var photoItem: PhotosPickerItem?
    @State private var showDisclaimerInfo = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                cameraLayer
                overlay
            }
            .navigationTitle("SkinScan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showDisclaimerInfo = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("About & disclaimer")
                }
            }
            .task {
                await camera.requestAccessIfNeeded()
                camera.configureIfNeeded()
                camera.start()
            }
            .onDisappear { camera.stop() }
            .sheet(isPresented: $showDisclaimerInfo) {
                NavigationStack { DisclaimerView(mode: .info) }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: resultBinding, onDismiss: viewModel.reset) {
                if case let .result(result) = viewModel.state {
                    ResultsView(result: result)
                }
            }
            .alert("Couldn't analyze", isPresented: errorBinding) {
                Button("OK", role: .cancel) { viewModel.reset() }
            } message: {
                if case let .failed(message) = viewModel.state {
                    Text(message)
                }
            }
        }
    }

    // MARK: - Layers

    @ViewBuilder
    private var cameraLayer: some View {
        if camera.isAuthorized {
            CameraPreview(session: camera.session)
                .ignoresSafeArea()
        } else {
            unavailableCameraPlaceholder
        }
    }

    private var unavailableCameraPlaceholder: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.metering.unknown")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text(camera.isAccessDenied
                 ? "Camera access is off. You can enable it in Settings, or choose a photo below."
                 : "Camera isn't available here. Choose a photo below to analyze.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 40)
        }
    }

    private var overlay: some View {
        VStack {
            disclaimerBanner
            Spacer()
            if camera.isAuthorized {
                FaceGuideOverlay()
                    .padding(.horizontal, 40)
                Spacer()
            }
            controls
        }
        .overlay {
            if viewModel.isAnalyzing {
                analyzingOverlay
            }
        }
    }

    private var disclaimerBanner: some View {
        Text("Educational only — not medical advice.")
            .font(.footnote.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: Capsule())
            .padding(.top, 8)
    }

    private var controls: some View {
        HStack(spacing: 28) {
            PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                controlLabel(system: "photo.on.rectangle", title: "Choose")
            }

            shutterButton
                .disabled(!camera.isAuthorized || viewModel.isAnalyzing)
                .opacity(camera.isAuthorized ? 1 : 0.35)

            // Spacer column to keep the shutter visually centered.
            controlLabel(system: "photo.on.rectangle", title: "Choose")
                .opacity(0)
                .accessibilityHidden(true)
        }
        .padding(.bottom, 24)
        .onChange(of: photoItem) { newItem in
            guard let newItem else { return }
            loadAndAnalyze(newItem)
        }
    }

    private var shutterButton: some View {
        Button(action: capture) {
            ZStack {
                Circle().strokeBorder(.white, lineWidth: 4).frame(width: 78, height: 78)
                Circle().fill(.white).frame(width: 64, height: 64)
            }
        }
        .accessibilityLabel("Scan face")
    }

    private func controlLabel(system: String, title: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: system).font(.title2)
            Text(title).font(.caption)
        }
        .foregroundStyle(.white)
        .frame(width: 64)
    }

    private var analyzingOverlay: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
                Text("Analyzing…")
                    .foregroundStyle(.white)
                    .font(.headline)
            }
        }
    }

    // MARK: - Actions

    private func capture() {
        Task {
            do {
                let image = try await camera.capturePhoto()
                viewModel.analyze(image)
            } catch {
                viewModel.fail(error.localizedDescription)
            }
        }
    }

    private func loadAndAnalyze(_ item: PhotosPickerItem) {
        Task {
            guard
                let data = try? await item.loadTransferable(type: Data.self),
                let uiImage = UIImage(data: data),
                let cgImage = uiImage.cgImage
            else {
                viewModel.fail(SkinAnalysisError.imageProcessingFailed.localizedDescription)
                return
            }
            viewModel.analyze(cgImage)
            photoItem = nil
        }
    }

    // MARK: - State bindings

    private var resultBinding: Binding<Bool> {
        Binding(
            get: { if case .result = viewModel.state { return true } else { return false } },
            set: { if !$0 { viewModel.reset() } }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { if case .failed = viewModel.state { return true } else { return false } },
            set: { if !$0 { viewModel.reset() } }
        )
    }
}

/// A dashed oval that guides the user to center their face.
private struct FaceGuideOverlay: View {
    var body: some View {
        Ellipse()
            .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [10, 8]))
            .foregroundStyle(.white.opacity(0.85))
            .aspectRatio(0.78, contentMode: .fit)
            .overlay(alignment: .bottom) {
                Text("Center your face")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.bottom, -28)
            }
    }
}

#Preview {
    ScanView()
}
