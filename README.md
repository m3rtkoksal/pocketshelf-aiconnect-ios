# PocketShelf

PocketShelf is a native SwiftUI reading list with an AI Connect bridge. It is a portfolio demo for integrating TensorPass's open-source [AI Connect SDK](https://github.com/tensorpass/aiconnect) into an iOS app.

The shelf is fully native: articles and notes, tags, read status, and highlights. The **AI Connect** tab embeds the real `<aiconnect-chat>` Web Component in `WKWebView`. The page exposes the shelf as MCP tools through the element's `tools` property (`listTools` / `callTool`). A typed `WKScriptMessageHandler` runs those tools against native state. **HandoffRouter** intercepts the iOS handoff URLs AI Connect actually emits, because `WKWebView` will not follow them on its own.

## Architecture

```mermaid
flowchart LR
  SwiftUI["SwiftUI shelf\n@Observable AppModel"]
  Bridge["WKScriptMessageHandlerWithReply\npocketShelf"]
  Web["WKWebView\nAI Connect Web Components"]
  Tools["element.tools\nlistTools / callTool"]
  Router["HandoffRouter\ndecidePolicyFor"]
  Safari["Safari / TensorPass\nUIApplication.open"]

  SwiftUI <--> Bridge
  Bridge <--> Tools
  Tools --> Web
  Web --> Router
  Router -->|allow localhost| Web
  Router -->|x-safari-https, tensorpass.app/open| Safari
```

1. The app serves `Web/` from `http://127.0.0.1:<port>/` so AI Connect sees a real localhost origin. Site keys work on `127.0.0.1`.
2. `<aiconnect-chat variant="inline">` loads `@tensorpass/aiconnect-elements` 0.1.26 from the checked-in vendor bundle.
3. The page sets `chat.tools` to an object with `listTools` and `callTool`, the contract documented for pages without an MCP server.
4. Those methods post `{ id, type, name, arguments }` to `webkit.messageHandlers.pocketShelf` and wait for a reply.
5. Native code lists, searches, adds, and updates shelf items, then writes the call to the Bridge Log.
6. When the connect window offers **Open in Safari** or **Open in AI Wallet**, `HandoffRouter` classifies the URL and opens it outside the web view.

## AI Connect APIs used

These match `tensorpass/aiconnect` 0.1.26, not invented wrappers:

| Surface | Source | PocketShelf use |
| --- | --- | --- |
| `<aiconnect-chat>` | `@tensorpass/aiconnect-elements` | Embedded chat, `variant="inline"` |
| `tools` property | Web Components `ToolSource` | Native shelf tools |
| `safariLink` | `packages/core/src/walletRoute.ts` | `x-safari-https://…` and `x-safari-http://…` |
| `walletAppLink` | same file | `https://tensorpass.app/open?url=` |
| Wallet install page | `visitorBrowser.ts` | `https://tensorpass.app/wallet` |

`walletRoute.ts` notes that a web view inside another app can neither hand the page over nor take an extension. On iPhone, Chrome and other non-Safari browsers hand the page to Safari through Apple's `x-safari-https://` scheme on iOS 17+, or to the TensorPass app through the universal link above. `WKWebView` drops those navigations unless the host app cancels them and calls `UIApplication.shared.open`.

Handoff links stay in the same tab (`newTab: false` in `walletStep.ts`) because iOS follows a universal link or the Safari scheme only from a tap that opens in place. PocketShelf therefore intercepts `decidePolicyFor navigationAction` rather than waiting for a failed load.

## iOS design choices

- **Swift 6 / iOS 17.** `@MainActor` UI, `Sendable` models, `@Observable` app state, no force unwraps.
- **Typed JS bridge.** `WKScriptMessageHandlerWithReply` returns `{ id, ok, result, error }`. Tool results are JSON strings, which is what `callTool` gives the model.
- **Local origin.** A loopback HTTP server keeps `safariLink` valid (`file://` pages get `safariUrl: null`).
- **Handoff fallback.** If `x-safari-https://…` cannot be opened, the router tries the rewritten `https://…` page and writes the outcome to the status banner and Bridge Log. Simulator often cannot open the `x-safari` scheme; the log still shows the intercept.
- **Honest wallet limits.** A real TensorPass / AI Wallet session needs a device with the TensorPass app, or a desktop browser with the AI Wallet extension. Simulator can exercise the native shelf, the JS bridge, MCP dispatch, and handoff interception.

## Run in Xcode

Requirements: macOS with Xcode 16 or later, iOS 17 Simulator.

1. Open `PocketShelf.xcodeproj`.
2. Choose an iPhone Simulator.
3. Press Run.

The `Web/vendor/aiconnect-elements.js` bundle is already in the repo, so the first Xcode build does not need npm.

Optional site key, after you create one:

```bash
npx @tensorpass/aiconnect site-key 127.0.0.1
```

Put `data-site-key="tpk_..."` on the script tag in `Web/index.html`. Without a key, AI Connect logs its documented missing-key warning. Free answers stay off in this demo (`free-answers="false"`) because the tools read the user's shelf.

To refresh the vendor bundle:

```bash
cd Web
npm install
npm run vendor
npm test
```

To regenerate the Xcode project from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
```

`scripts/generate_xcodeproj.py` writes the checked-in `.xcodeproj` if XcodeGen is not installed.

## Tests

Web unit tests cover the AI Connect handoff URL formats, the `tools` contract, and the native bridge payload:

```bash
cd Web && npm install && npm test
```

SwiftPM tests cover `HandoffRouter` classification and MCP dispatch. They compile on macOS or Linux:

```bash
swift test
```

Xcode can also run the `PocketShelfTests` target on Simulator.

## Real-device testing with TensorPass

Simulator is enough to review the native shelf, the bridge log, and handoff interception. A full AI Connect answer on iPhone needs:

1. The [TensorPass app](https://apps.apple.com/app/tensorpass/id6840627315) installed, with an AI account connected in AI Wallet.
2. The PocketShelf page opened where that wallet can run: Safari, using the TensorPass Safari extension, or the TensorPass app's own browser.
3. Optional: a site key for `127.0.0.1` if you want free answers or Sign in with TensorPass.

Inside PocketShelf's `WKWebView`, AI Connect behaves like a web view inside another app: the wallet is not injected, and handoff links must be opened by the native router. After a successful handoff, continue the conversation in Safari or TensorPass. That split is the iOS integration problem this demo is built to show.

## Layout

```
App/                 SwiftUI entry and observable model
Models/              Shelf items, sample data, store
Bridge/              HandoffRouter, JS bridge, local server, MCP dispatch
Views/               Shelf, item detail, AI Connect, Bridge Log
Web/                 AI Connect page, tools, vendor bundle, web tests
Tests/               SwiftPM / Xcode unit tests
PocketShelf.xcodeproj
project.yml
```
