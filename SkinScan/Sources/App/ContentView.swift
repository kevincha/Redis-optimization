import SwiftUI

/// Root view. Gates the app behind a one-time disclaimer the user must accept.
struct ContentView: View {
    @AppStorage("hasAcceptedDisclaimer") private var hasAcceptedDisclaimer = false

    var body: some View {
        if hasAcceptedDisclaimer {
            ScanView()
        } else {
            DisclaimerView(mode: .firstRun) {
                hasAcceptedDisclaimer = true
            }
        }
    }
}

#Preview("First run") {
    ContentView()
}
