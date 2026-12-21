import Foundation
import Testing
@testable import PocketShelfCore

@Suite("HandoffRouter")
struct HandoffRouterTests {
    let router = HandoffRouter(policy: .localhost(port: 54321))

    @Test("x-safari-https handoff is classified and rewritten")
    func safariHTTPS() {
        let raw = "x-safari-https://shop.example/books?q=sea&lang=fr#top"
        let classification = router.classify(urlString: raw)
        guard case .safariHandoff(let original, let safariURL) = classification else {
            Issue.record("Expected safari handoff, got \(classification)")
            return
        }
        #expect(original.absoluteString == raw)
        #expect(safariURL.absoluteString == "https://shop.example/books?q=sea&lang=fr#top")
    }

    @Test("x-safari-http localhost handoff matches safariLink for a plain http page")
    func safariHTTPLocalhost() {
        let raw = "x-safari-http://127.0.0.1:54321/"
        let classification = router.classify(urlString: raw)
        guard case .safariHandoff(_, let safariURL) = classification else {
            Issue.record("Expected safari handoff, got \(classification)")
            return
        }
        #expect(safariURL.absoluteString == "http://127.0.0.1:54321/")
    }

    @Test("TensorPass universal link is classified")
    func universalLink() {
        let page = "https://shop.example/books?q=sea"
        let raw = "https://tensorpass.app/open?url=\(page.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? page)"
        let classification = router.classify(urlString: raw)
        guard case .tensorPassUniversalLink(let url) = classification else {
            Issue.record("Expected universal link, got \(classification)")
            return
        }
        #expect(url.host == "tensorpass.app")
        #expect(url.path == "/open")
    }

    @Test("TensorPass wallet page is an external TensorPass page")
    func walletPage() {
        let classification = router.classify(urlString: "https://tensorpass.app/wallet?browser=safari")
        guard case .tensorPassPage = classification else {
            Issue.record("Expected TensorPass page, got \(classification)")
            return
        }
    }

    @Test("local AI Connect origin stays in the web view")
    func internalOrigin() {
        #expect(router.shouldAllowInWebView(URL(string: "http://127.0.0.1:54321/index.html")))
        #expect(router.shouldAllowInWebView(URL(string: "http://localhost:54321/src/app.js")))
        #expect(router.shouldAllowInWebView(URL(string: "about:blank")))
    }

    @Test("external https leaves the web view")
    func externalWeb() {
        let classification = router.classify(urlString: "https://openrouter.ai/")
        guard case .externalWeb(let url) = classification else {
            Issue.record("Expected external web, got \(classification)")
            return
        }
        #expect(url.host == "openrouter.ai")
    }

    @Test("malformed URLs are rejected")
    func malformed() {
        #expect(router.classify(nil) == .malformed("The navigation had no URL."))
        #expect(router.classify(urlString: "   ") == .malformed("The URL was empty."))
        guard case .malformed = router.classify(urlString: "x-safari-https://") else {
            Issue.record("Expected malformed safari handoff")
            return
        }
        guard case .malformed = router.classify(urlString: "x-safari-ftp://shop.example/") else {
            Issue.record("Expected malformed non-http safari handoff")
            return
        }
        guard case .malformed = router.classify(urlString: "javascript:alert(1)") else {
            Issue.record("Expected javascript URLs to be rejected")
            return
        }
    }

    @Test("file URLs stay in the web view")
    func fileURL() {
        #expect(router.shouldAllowInWebView(URL(string: "file:///index.html")))
    }
}
