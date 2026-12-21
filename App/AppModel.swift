import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    var store: ShelfStore
    var filter: ShelfFilter = .all
    var selectedTag: String?
    var query: String = ""
    var log: [BridgeLogEntry] = []
    var handoffStatus: String = "No handoff yet."
    var webStatus: String = "Starting the local AI Connect page…"
    var localPageURL: URL?
    var isWebReady = false

    init(store: ShelfStore = ShelfStore()) {
        self.store = store
    }

    var visibleItems: [ShelfItem] {
        store.filtered(by: filter, tag: selectedTag, query: query)
    }

    var router: HandoffRouter {
        if let url = localPageURL, let port = url.port, let portValue = UInt16(exactly: port) {
            return HandoffRouter(policy: .localhost(port: portValue))
        }
        return HandoffRouter()
    }

    func addItem(
        title: String,
        kind: ShelfItem.Kind,
        source: String,
        summary: String,
        body: String,
        url: URL?,
        tags: [String]
    ) throws {
        _ = try store.add(
            title: title,
            kind: kind,
            source: source,
            summary: summary,
            body: body,
            url: url,
            tags: tags
        )
        appendLog(kind: .bridge, title: "Native add", detail: title)
    }

    func toggleRead(_ item: ShelfItem) {
        do {
            let updated = try store.toggleRead(id: item.id)
            appendLog(
                kind: .bridge,
                title: "Native toggle",
                detail: "\(updated.title) is \(updated.isRead ? "read" : "unread")."
            )
        } catch {
            appendLog(kind: .error, title: "Toggle failed", detail: error.localizedDescription)
        }
    }

    func addHighlight(to item: ShelfItem, text: String) throws {
        _ = try store.addHighlight(id: item.id, text: text)
    }

    func handleBridge(_ request: BridgeRequest) -> BridgeResponse {
        let result = BridgeDispatcher.handle(request, store: store)
        store = result.store
        let kind: BridgeLogEntry.Kind = result.response.ok ? (request.type == .callTool || request.type == .listTools ? .tool : .bridge) : .error
        appendLog(kind: kind, title: result.logTitle, detail: result.logDetail)
        return result.response
    }

    func recordHandoff(_ outcome: HandoffRouter.Outcome) {
        switch outcome {
        case .allowed:
            break
        case .opened(let url, let classification):
            handoffStatus = "Opened \(url.absoluteString)"
            appendLog(kind: .handoff, title: label(for: classification), detail: url.absoluteString)
        case .failed(let url, let message, let classification):
            handoffStatus = message
            appendLog(kind: .error, title: label(for: classification), detail: message + (url.map { " (\($0.absoluteString))" } ?? ""))
        case .cancelled(let classification):
            appendLog(kind: .handoff, title: label(for: classification), detail: "Navigation stayed in the app.")
        }
    }

    func appendLog(kind: BridgeLogEntry.Kind, title: String, detail: String) {
        log.insert(BridgeLogEntry(kind: kind, title: title, detail: detail), at: 0)
        if log.count > 200 {
            log = Array(log.prefix(200))
        }
    }

    private func label(for classification: HandoffRouter.Classification) -> String {
        switch classification {
        case .allowInWebView: "Allowed in web view"
        case .safariHandoff: "Safari handoff (x-safari-)"
        case .tensorPassUniversalLink: "TensorPass universal link"
        case .tensorPassPage: "TensorPass page"
        case .externalWeb: "External web URL"
        case .externalScheme: "External scheme"
        case .malformed: "Malformed URL"
        }
    }
}
