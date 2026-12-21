import SwiftUI

struct AIConnectView: View {
    @Environment(AppModel.self) private var model
    @State private var server: LocalWebServer?
    @State private var startError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                statusBanner
                if model.localPageURL != nil {
                    AIConnectWebView()
                } else if let startError {
                    ContentUnavailableView(
                        "AI Connect page unavailable",
                        systemImage: "wifi.exclamationmark",
                        description: Text(startError)
                    )
                } else {
                    ProgressView("Starting local AI Connect page")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("AI Connect")
            .navigationBarTitleDisplayMode(.inline)
            .task { await startServerIfNeeded() }
        }
    }

    private var statusBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(model.webStatus)
                .font(.footnote)
            Text(model.handoffStatus)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func startServerIfNeeded() async {
        guard model.localPageURL == nil else { return }
        guard let root = WebRoot.bundled() else {
            startError = LocalWebServer.ServerError.missingWebRoot.localizedDescription
            model.webStatus = startError ?? "Missing Web folder."
            return
        }
        let server = LocalWebServer()
        self.server = server
        do {
            let url = try await server.start(root: root)
            model.localPageURL = url
            model.webStatus = "Serving AI Connect at \(url.absoluteString)"
            model.appendLog(kind: .bridge, title: "Local server", detail: url.absoluteString)
        } catch {
            startError = error.localizedDescription
            model.webStatus = error.localizedDescription
            model.appendLog(kind: .error, title: "Local server", detail: error.localizedDescription)
        }
    }
}
