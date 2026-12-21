import SwiftUI
import WebKit

struct AIConnectWebView: UIViewRepresentable {
    @Environment(AppModel.self) private var model

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.userContentController.addScriptMessageHandler(
            context.coordinator.bridge,
            contentWorld: .page,
            name: ScriptMessageBridge.handlerName
        )
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        context.coordinator.webView = webView
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.model = model
        context.coordinator.bridge.model = model
        guard let url = model.localPageURL else { return }
        if webView.url == nil {
            webView.load(URLRequest(url: url))
        }
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var model: AppModel
        let bridge: ScriptMessageBridge
        weak var webView: WKWebView?

        init(model: AppModel) {
            self.model = model
            self.bridge = ScriptMessageBridge(model: model)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            let classification = model.router.classify(navigationAction.request.url)
            switch classification {
            case .allowInWebView:
                decisionHandler(.allow)
            case .malformed:
                decisionHandler(.cancel)
                Task { @MainActor in
                    let outcome = await model.router.open(classification)
                    model.recordHandoff(outcome)
                }
            default:
                decisionHandler(.cancel)
                Task { @MainActor in
                    let outcome = await model.router.open(classification)
                    model.recordHandoff(outcome)
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            model.isWebReady = true
            model.webStatus = "AI Connect page loaded from \(webView.url?.absoluteString ?? "the local server")."
            model.appendLog(kind: .bridge, title: "Web view loaded", detail: webView.url?.absoluteString ?? "")
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            model.webStatus = error.localizedDescription
            model.appendLog(kind: .error, title: "Web view failed", detail: error.localizedDescription)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            model.webStatus = error.localizedDescription
            model.appendLog(kind: .error, title: "Web view failed", detail: error.localizedDescription)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            let classification = model.router.classify(navigationAction.request.url)
            if case .allowInWebView = classification, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            } else {
                Task { @MainActor in
                    let outcome = await model.router.open(classification)
                    model.recordHandoff(outcome)
                }
            }
            return nil
        }
    }
}
