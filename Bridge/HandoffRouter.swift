import Foundation

#if canImport(UIKit)
import UIKit
#endif

/// Classifies navigations that leave the embedded AI Connect page.
///
/// Formats come from `packages/core/src/walletRoute.ts` in tensorpass/aiconnect:
/// - Safari handoff: `x-safari-https://…` or `x-safari-http://…` (`safariLink`)
/// - TensorPass app browser: `https://tensorpass.app/open?url=` (`walletAppLink`)
/// - Wallet install pages: `https://tensorpass.app/wallet`
public struct HandoffRouter: Sendable {
    public struct Policy: Equatable, Sendable {
        /// Origins the WKWebView is allowed to keep loading, such as `http://127.0.0.1:54321`.
        public var allowedOrigins: Set<String>

        public init(allowedOrigins: Set<String> = []) {
            self.allowedOrigins = allowedOrigins
        }

        public static func localhost(port: UInt16) -> Policy {
            Policy(allowedOrigins: [
                "http://127.0.0.1:\(port)",
                "http://localhost:\(port)"
            ])
        }
    }

    public enum Classification: Equatable, Sendable {
        /// Stay inside WKWebView.
        case allowInWebView
        /// Apple's Safari handoff scheme from AI Connect `safariLink`.
        case safariHandoff(original: URL, safariURL: URL)
        /// TensorPass universal link `https://tensorpass.app/open?url=`.
        case tensorPassUniversalLink(URL)
        /// Other TensorPass pages the connect window opens, such as `/wallet`.
        case tensorPassPage(URL)
        /// http(s) that is not the embedded origin.
        case externalWeb(URL)
        /// App Store, mail, and other non-web schemes the system should open.
        case externalScheme(URL)
        case malformed(String)
    }

    public enum Outcome: Equatable, Sendable {
        case allowed
        case opened(url: URL, classification: Classification)
        case failed(url: URL?, message: String, classification: Classification)
        case cancelled(classification: Classification)
    }

    public var policy: Policy

    public init(policy: Policy = Policy()) {
        self.policy = policy
    }

    public func classify(_ url: URL?) -> Classification {
        guard let url else {
            return .malformed("The navigation had no URL.")
        }
        return classify(urlString: url.absoluteString, parsed: url)
    }

    public func classify(urlString: String) -> Classification {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .malformed("The URL was empty.")
        }
        guard let parsed = URL(string: trimmed) else {
            return .malformed("The URL could not be parsed.")
        }
        return classify(urlString: trimmed, parsed: parsed)
    }

    public func shouldAllowInWebView(_ url: URL?) -> Bool {
        if case .allowInWebView = classify(url) {
            return true
        }
        return false
    }

    /// Rewrites `x-safari-https://host/path` to `https://host/path`, matching `safariLink` in reverse.
    public static func safariPageURL(fromSafariHandoff raw: String) -> URL? {
        let prefixes = ["x-safari-https://", "x-safari-http://"]
        guard let prefix = prefixes.first(where: { raw.hasPrefix($0) }) else {
            return nil
        }
        let page = String(raw.dropFirst("x-safari-".count))
        guard page.hasPrefix("https://") || page.hasPrefix("http://") else {
            return nil
        }
        guard let url = URL(string: page), let host = url.host, !host.isEmpty else {
            return nil
        }
        _ = prefix
        return url
    }

    public static func isTensorPassUniversalLink(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased(), host == "tensorpass.app" || host == "www.tensorpass.app" else {
            return false
        }
        let path = url.path.lowercased()
        return path == "/open" || path == "/open/"
    }

    public static func isTensorPassHost(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        return host == "tensorpass.app" || host.hasSuffix(".tensorpass.app")
    }

    private func classify(urlString: String, parsed: URL) -> Classification {
        let scheme = parsed.scheme?.lowercased() ?? ""

        if scheme.isEmpty {
            return .malformed("The URL has no scheme.")
        }

        if scheme == "about" || scheme == "blob" || scheme == "data" {
            return .allowInWebView
        }

        if scheme == "file" {
            return .allowInWebView
        }

        if urlString.hasPrefix("x-safari-") || scheme.hasPrefix("x-safari-") {
            guard let safariURL = Self.safariPageURL(fromSafariHandoff: urlString) else {
                return .malformed("The Safari handoff URL is not a valid x-safari-http(s) address.")
            }
            return .safariHandoff(original: parsed, safariURL: safariURL)
        }

        if scheme == "http" || scheme == "https" {
            if isAllowedOrigin(parsed) {
                return .allowInWebView
            }
            if Self.isTensorPassUniversalLink(parsed) {
                return .tensorPassUniversalLink(parsed)
            }
            if Self.isTensorPassHost(parsed) {
                return .tensorPassPage(parsed)
            }
            return .externalWeb(parsed)
        }

        if scheme == "javascript" {
            return .malformed("JavaScript URLs are not opened.")
        }

        if parsed.absoluteString == scheme + ":" || parsed.host == nil && scheme != "mailto" && scheme != "tel" && scheme != "sms" {
            if ["itms-apps", "itms", "mailto", "tel", "sms"].contains(scheme) {
                return .externalScheme(parsed)
            }
        }

        let systemSchemes: Set<String> = [
            "itms-apps", "itms", "mailto", "tel", "sms", "maps"
        ]
        if systemSchemes.contains(scheme) {
            return .externalScheme(parsed)
        }

        return .externalScheme(parsed)
    }

    private func isAllowedOrigin(_ url: URL) -> Bool {
        guard let scheme = url.scheme, let host = url.host else { return false }
        let port = url.port ?? (scheme == "https" ? 443 : 80)
        let origin = "\(scheme)://\(host):\(port)"
        let originWithoutDefaultPort: String
        if (scheme == "http" && port == 80) || (scheme == "https" && port == 443) {
            originWithoutDefaultPort = "\(scheme)://\(host)"
        } else {
            originWithoutDefaultPort = origin
        }
        if policy.allowedOrigins.contains(origin) || policy.allowedOrigins.contains(originWithoutDefaultPort) {
            return true
        }
        // Also accept host-only matches written without a port when the server used the default.
        return policy.allowedOrigins.contains { allowed in
            guard let allowedURL = URL(string: allowed) else { return false }
            let allowedPort = allowedURL.port ?? ((allowedURL.scheme == "https") ? 443 : 80)
            return allowedURL.scheme == scheme && allowedURL.host == host && allowedPort == port
        }
    }
}

#if canImport(UIKit)
extension HandoffRouter {
    /// Opens a classified handoff with UIApplication, falling back from the Safari scheme to the https page.
    @MainActor
    public func open(_ classification: Classification) async -> Outcome {
        switch classification {
        case .allowInWebView:
            return .allowed
        case .malformed(let message):
            return .failed(url: nil, message: message, classification: classification)
        case .safariHandoff(let original, let safariURL):
            if await openInSystem(original) {
                return .opened(url: original, classification: classification)
            }
            if await openInSystem(safariURL) {
                return .opened(url: safariURL, classification: classification)
            }
            return .failed(
                url: original,
                message: "Safari did not open \(original.absoluteString). On Simulator the x-safari scheme is often unavailable; the rewritten page is \(safariURL.absoluteString).",
                classification: classification
            )
        case .tensorPassUniversalLink(let url), .tensorPassPage(let url), .externalWeb(let url), .externalScheme(let url):
            if await openInSystem(url) {
                return .opened(url: url, classification: classification)
            }
            return .failed(
                url: url,
                message: "iOS could not open \(url.absoluteString).",
                classification: classification
            )
        }
    }

    @MainActor
    private func openInSystem(_ url: URL) async -> Bool {
        await withCheckedContinuation { continuation in
            UIApplication.shared.open(url, options: [:]) { success in
                continuation.resume(returning: success)
            }
        }
    }
}
#endif
