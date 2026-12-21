import Foundation
import Testing
@testable import PocketShelfCore

@Suite("Bridge payload and MCP dispatch")
struct BridgeDispatcherTests {
    @Test("request decoding reads a dictionary body")
    func decodeRequest() throws {
        let body: [String: Any] = [
            "id": "req-1",
            "type": "callTool",
            "name": "search_items",
            "arguments": ["query": "ios"]
        ]
        let request = try BridgeRequest.decode(from: body)
        #expect(request.id == "req-1")
        #expect(request.type == .callTool)
        #expect(request.name == "search_items")
        #expect(request.arguments["query"]?.stringValue == "ios")
    }

    @Test("response encoding round-trips through JSON")
    func encodeResponse() throws {
        let response = BridgeResponse.success(id: "req-1", result: .string("{\"ok\":true}"))
        let object = try response.jsonObject()
        #expect(object["id"] as? String == "req-1")
        #expect(object["ok"] as? Bool == true)
        #expect(object["result"] as? String == "{\"ok\":true}")
    }

    @Test("listTools returns the PocketShelf MCP catalog")
    func listTools() {
        let request = BridgeRequest(id: "list", type: .listTools)
        let result = BridgeDispatcher.handle(request, store: ShelfStore())
        #expect(result.response.ok)
        guard case .array(let tools) = result.response.result else {
            Issue.record("Expected a tool array")
            return
        }
        #expect(tools.count == MCPToolCatalog.names.count)
    }

    @Test("search_items finds sample articles")
    func searchItems() throws {
        let request = BridgeRequest(
            id: "search",
            type: .callTool,
            name: MCPToolCatalog.searchItems,
            arguments: ["query": .string("WKWebView")]
        )
        let result = BridgeDispatcher.handle(request, store: ShelfStore())
        #expect(result.response.ok)
        let payload = try decodeToolResult(result.response)
        let items = payload["items"] as? [[String: Any]]
        #expect((items?.count ?? 0) >= 1)
    }

    @Test("add_item, set_read_status, and add_highlight mutate the store")
    func mutateShelf() throws {
        var store = ShelfStore(items: [])
        let added = BridgeDispatcher.handle(
            BridgeRequest(
                id: "add",
                type: .callTool,
                name: MCPToolCatalog.addItem,
                arguments: [
                    "title": .string("Bridge note"),
                    "kind": .string("note"),
                    "tags": .array([.string("Demo")])
                ]
            ),
            store: store
        )
        #expect(added.response.ok)
        store = added.store
        #expect(store.items.count == 1)
        let id = store.items[0].id.uuidString

        let toggled = BridgeDispatcher.handle(
            BridgeRequest(
                id: "read",
                type: .callTool,
                name: MCPToolCatalog.setReadStatus,
                arguments: ["id": .string(id), "isRead": .bool(true)]
            ),
            store: store
        )
        #expect(toggled.response.ok)
        store = toggled.store
        #expect(store.items[0].isRead)

        let highlighted = BridgeDispatcher.handle(
            BridgeRequest(
                id: "hl",
                type: .callTool,
                name: MCPToolCatalog.addHighlight,
                arguments: ["id": .string(id), "text": .string("Native tools ran.")]
            ),
            store: store
        )
        #expect(highlighted.response.ok)
        #expect(highlighted.store.items[0].highlights == ["Native tools ran."])
    }

    @Test("unknown tools fail without mutating the store")
    func unknownTool() {
        let store = ShelfStore()
        let result = BridgeDispatcher.handle(
            BridgeRequest(id: "bad", type: .callTool, name: "refund_order", arguments: [:]),
            store: store
        )
        #expect(result.response.ok == false)
        #expect(result.store == store)
        #expect(result.response.error?.contains("Unknown tool") == true)
    }

    @Test("invalid bodies throw")
    func invalidBody() {
        #expect(throws: BridgeCodecError.self) {
            _ = try BridgeRequest.decode(from: 12)
        }
    }

    private func decodeToolResult(_ response: BridgeResponse) throws -> [String: Any] {
        guard case .string(let raw) = response.result, let data = raw.data(using: .utf8) else {
            throw BridgeCodecError.encodingFailed
        }
        let object = try JSONSerialization.jsonObject(with: data)
        guard let dictionary = object as? [String: Any] else {
            throw BridgeCodecError.encodingFailed
        }
        return dictionary
    }
}
