import Foundation
import WebKit

/// Typed reply bridge: the AI Connect page posts `{ id, type, name, arguments }` and receives a `BridgeResponse`.
@MainActor
final class ScriptMessageBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let handlerName = "pocketShelf"

    var model: AppModel

    init(model: AppModel) {
        self.model = model
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping (Any?, String?) -> Void
    ) {
        guard message.name == Self.handlerName else {
            replyHandler(nil, "Unknown message handler.")
            return
        }
        do {
            let request = try BridgeRequest.decode(from: message.body)
            let response = model.handleBridge(request)
            replyHandler(try response.jsonObject(), nil)
        } catch {
            model.appendLog(kind: .error, title: "Bridge decode failed", detail: error.localizedDescription)
            replyHandler(nil, error.localizedDescription)
        }
    }
}
