import Foundation

/// Realistic starter data so the shelf, filters, and MCP tools have something to work with on first launch.
public enum SampleShelf: Sendable {
    public static let items: [ShelfItem] = [
        ShelfItem(
            id: UUID(uuidString: "11111111-1111-4111-8111-111111111111") ?? UUID(),
            title: "Why in-app browsers drop custom schemes",
            kind: .article,
            source: "WebKit notes",
            summary: "WKWebView will not follow x-safari-https:// or some universal links unless the host app intercepts them.",
            body: """
            A page inside WKWebView is not Safari. When AI Connect asks a visitor to open the same page in Safari \
            through Apple's x-safari-https:// scheme, or to open the TensorPass app through \
            https://tensorpass.app/open?url=, the navigation stays inside the web view unless the native app \
            cancels it and calls UIApplication.shared.open. PocketShelf logs every intercepted route so that \
            handoff is visible even in Simulator.
            """,
            url: URL(string: "https://tensorpass.app/docs"),
            tags: ["ios", "wkwebview", "aiconnect"],
            isRead: false,
            highlights: [
                "iOS follows a universal link or the Safari scheme only from a tap that opens it in place.",
                "A web view inside another app can neither hand the page over nor take an extension."
            ],
            savedAt: Date(timeIntervalSince1970: 1_766_000_000)
        ),
        ShelfItem(
            id: UUID(uuidString: "22222222-2222-4222-8222-222222222222") ?? UUID(),
            title: "Tools without an MCP server",
            kind: .article,
            source: "AI Connect docs",
            summary: "A static page can give <aiconnect-chat> tools through the element's tools property.",
            body: """
            The AI Connect Web Components accept a tools object with listTools and callTool. PocketShelf uses that \
            contract: the embedded page lists and calls tools, and a typed WKScriptMessageHandler runs them against \
            the native reading list. The visitor's model never talks to Swift directly.
            """,
            url: URL(string: "https://tensorpass.app/docs/modules/web-components"),
            tags: ["aiconnect", "mcp", "web-components"],
            isRead: true,
            highlights: [
                "listTools() returns the definitions of your tools.",
                "callTool(name, args) returns its result as a string for the model to read."
            ],
            savedAt: Date(timeIntervalSince1970: 1_766_100_000)
        ),
        ShelfItem(
            id: UUID(uuidString: "33333333-3333-4333-8333-333333333333") ?? UUID(),
            title: "Site keys stay public",
            kind: .note,
            source: "PocketShelf",
            summary: "A TensorPass site key starts with tpk_, belongs in the page, and grants no access by itself.",
            body: """
            Create a key with npx @tensorpass/aiconnect site-key <domain>. The key works on https://<domain> and on \
            http://localhost and http://127.0.0.1 at any port. PocketShelf serves its AI Connect page from \
            127.0.0.1 so a key issued for localhost can be dropped onto the script tag.
            """,
            url: nil,
            tags: ["aiconnect", "site-key"],
            isRead: false,
            highlights: [],
            savedAt: Date(timeIntervalSince1970: 1_766_200_000)
        ),
        ShelfItem(
            id: UUID(uuidString: "44444444-4444-4444-8444-444444444444") ?? UUID(),
            title: "Piranesi, reread notes",
            kind: .note,
            source: "Reading journal",
            summary: "Halls, statues, tides. Keep the catalog voice even when the house floods.",
            body: """
            Clarke keeps the narrator precise while the world refuses to explain itself. Useful reminder for product \
            copy: describe what the system does, then what the person should do next.
            """,
            url: nil,
            tags: ["reading", "fiction"],
            isRead: true,
            highlights: ["The Beauty of the House is immeasurable; its Kindness infinite."],
            savedAt: Date(timeIntervalSince1970: 1_765_800_000)
        ),
        ShelfItem(
            id: UUID(uuidString: "55555555-5555-4555-8555-555555555555") ?? UUID(),
            title: "Safari on iPhone reaches AI Wallet through TensorPass",
            kind: .article,
            source: "TensorPass",
            summary: "On iPhone, AI Wallet comes with the TensorPass app. Safari uses the app's Safari extension.",
            body: """
            Chrome, Firefox, and Edge on iOS 17 and later hand the page to Safari with x-safari-https://, or to the \
            app browser with https://tensorpass.app/open?url=. Before iOS 17 there is no Safari scheme, so the app \
            link is the only handoff. PocketShelf's HandoffRouter classifies both formats from the current \
            walletRoute.ts implementation.
            """,
            url: URL(string: "https://apps.apple.com/app/tensorpass/id6840627315"),
            tags: ["ios", "tensorpass", "safari"],
            isRead: false,
            highlights: [
                "safariLink returns x-safari- plus the page URL when the page is http or https."
            ],
            savedAt: Date(timeIntervalSince1970: 1_766_300_000)
        ),
        ShelfItem(
            id: UUID(uuidString: "66666666-6666-4666-8666-666666666666") ?? UUID(),
            title: "Gilead, slow afternoon",
            kind: .note,
            source: "Reading journal",
            summary: "Robinson's sentences reward being read aloud. Save one highlight per sitting.",
            body: """
            A note is a shelf item with no URL. The native UI and the MCP tools treat notes and articles the same \
            way: tags, read status, and highlights.
            """,
            url: nil,
            tags: ["reading", "fiction", "calm"],
            isRead: false,
            highlights: ["It has seemed to me sometimes as though the Lord breathes on this poor gray ember of Creation and it turns to radiance."],
            savedAt: Date(timeIntervalSince1970: 1_765_900_000)
        )
    ]
}
