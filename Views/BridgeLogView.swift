import SwiftUI

struct BridgeLogView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            List {
                Section("Handoff") {
                    Text(model.handoffStatus)
                        .font(.footnote)
                    Text("WKWebView cancels x-safari-https://, TensorPass universal links, and other external URLs, then HandoffRouter opens them with UIApplication.shared.open.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Live events") {
                    if model.log.isEmpty {
                        Text("MCP tool calls and intercepted routes appear here.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(model.log) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(entry.kind.rawValue.uppercased())
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(color(for: entry.kind))
                                    Spacer()
                                    Text(entry.date, style: .time)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Text(entry.title)
                                    .font(.headline)
                                Text(entry.detail)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("Bridge & Handoff")
        }
    }

    private func color(for kind: BridgeLogEntry.Kind) -> Color {
        switch kind {
        case .tool: .blue
        case .handoff: .orange
        case .bridge: .secondary
        case .error: .red
        }
    }
}
