import Foundation

public struct BridgeDispatchResult: Equatable, Sendable {
    public var store: ShelfStore
    public var response: BridgeResponse
    public var logTitle: String
    public var logDetail: String

    public init(store: ShelfStore, response: BridgeResponse, logTitle: String, logDetail: String) {
        self.store = store
        self.response = response
        self.logTitle = logTitle
        self.logDetail = logDetail
    }
}

/// Runs AI Connect `tools.listTools` / `tools.callTool` against the native shelf.
public enum BridgeDispatcher: Sendable {
    public static func handle(_ request: BridgeRequest, store: ShelfStore) -> BridgeDispatchResult {
        switch request.type {
        case .ready:
            return BridgeDispatchResult(
                store: store,
                response: .success(id: request.id, result: .object(["ready": .bool(true)])),
                logTitle: "Bridge ready",
                logDetail: "The AI Connect page finished loading."
            )
        case .log:
            let message = request.message ?? ""
            return BridgeDispatchResult(
                store: store,
                response: .success(id: request.id, result: .object(["logged": .bool(true)])),
                logTitle: "Web log",
                logDetail: message
            )
        case .listTools:
            do {
                let result = JSONValue.array(MCPToolCatalog.definitions)
                return BridgeDispatchResult(
                    store: store,
                    response: .success(id: request.id, result: result),
                    logTitle: "listTools",
                    logDetail: MCPToolCatalog.names.joined(separator: ", ")
                )
            }
        case .callTool:
            return callTool(request, store: store)
        }
    }

    private static func callTool(_ request: BridgeRequest, store: ShelfStore) -> BridgeDispatchResult {
        guard let name = request.name, !name.isEmpty else {
            return failure(request, store: store, message: "callTool needs a tool name.")
        }
        var next = store
        do {
            let payload = try run(name: name, arguments: request.arguments, store: &next)
            let encoded = try jsonString(payload)
            return BridgeDispatchResult(
                store: next,
                response: .success(id: request.id, result: .string(encoded)),
                logTitle: name,
                logDetail: encoded
            )
        } catch {
            return failure(request, store: store, message: error.localizedDescription, tool: name)
        }
    }

    private static func run(name: String, arguments: [String: JSONValue], store: inout ShelfStore) throws -> JSONValue {
        switch name {
        case MCPToolCatalog.listItems:
            let tag = arguments["tag"]?.stringValue
            let unreadOnly = arguments["unreadOnly"]?.boolValue ?? false
            let kind = arguments["kind"]?.stringValue
            let filter: ShelfFilter = unreadOnly ? .unread : .all
            var items = store.filtered(by: filter, tag: tag, query: "")
            if let kind, let parsed = ShelfItem.Kind(rawValue: kind) {
                items = items.filter { $0.kind == parsed }
            } else if let kind, !kind.isEmpty {
                throw ShelfStoreError.invalidKind(kind)
            }
            return .object(["items": try JSONValue.encode(items.map(ShelfItemDTO.init))])
        case MCPToolCatalog.searchItems:
            let query = try requiredString(arguments, "query")
            let items = store.search(query: query)
            return .object(["items": try JSONValue.encode(items.map(ShelfItemDTO.init))])
        case MCPToolCatalog.getItem:
            let id = try requiredUUID(arguments, "id")
            guard let item = store.item(id: id) else { throw ShelfStoreError.unknownItem(id) }
            return try JSONValue.encode(ShelfItemDTO(item))
        case MCPToolCatalog.addItem:
            let title = try requiredString(arguments, "title")
            let kindRaw = arguments["kind"]?.stringValue ?? "note"
            guard let kind = ShelfItem.Kind(rawValue: kindRaw) else {
                throw ShelfStoreError.invalidKind(kindRaw)
            }
            let url = arguments["url"]?.stringValue.flatMap(URL.init(string:))
            let tags = arguments["tags"]?.stringArray ?? []
            let item = try store.add(
                title: title,
                kind: kind,
                source: arguments["source"]?.stringValue ?? "AI Connect",
                summary: arguments["summary"]?.stringValue ?? "",
                body: arguments["body"]?.stringValue ?? "",
                url: url,
                tags: tags
            )
            return try JSONValue.encode(ShelfItemDTO(item))
        case MCPToolCatalog.setReadStatus:
            let id = try requiredUUID(arguments, "id")
            guard let isRead = arguments["isRead"]?.boolValue else {
                throw BridgeToolError.missingArgument("isRead")
            }
            let item = try store.setRead(id: id, isRead: isRead)
            return try JSONValue.encode(ShelfItemDTO(item))
        case MCPToolCatalog.addHighlight:
            let id = try requiredUUID(arguments, "id")
            let text = try requiredString(arguments, "text")
            let item = try store.addHighlight(id: id, text: text)
            return try JSONValue.encode(ShelfItemDTO(item))
        default:
            throw BridgeToolError.unknownTool(name)
        }
    }

    private static func requiredString(_ arguments: [String: JSONValue], _ key: String) throws -> String {
        guard let value = arguments[key]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            throw BridgeToolError.missingArgument(key)
        }
        return value
    }

    private static func requiredUUID(_ arguments: [String: JSONValue], _ key: String) throws -> UUID {
        let raw = try requiredString(arguments, key)
        guard let id = UUID(uuidString: raw) else {
            throw BridgeToolError.invalidUUID(raw)
        }
        return id
    }

    private static func jsonString(_ value: JSONValue) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        guard let string = String(data: data, encoding: .utf8) else {
            throw BridgeCodecError.encodingFailed
        }
        return string
    }

    private static func failure(
        _ request: BridgeRequest,
        store: ShelfStore,
        message: String,
        tool: String? = nil
    ) -> BridgeDispatchResult {
        BridgeDispatchResult(
            store: store,
            response: .failure(id: request.id, error: message),
            logTitle: tool ?? "callTool",
            logDetail: message
        )
    }
}

public enum BridgeToolError: Error, Equatable, Sendable, LocalizedError {
    case missingArgument(String)
    case invalidUUID(String)
    case unknownTool(String)

    public var errorDescription: String? {
        switch self {
        case .missingArgument(let name): "Missing argument \(name)."
        case .invalidUUID(let value): "\(value) is not a UUID."
        case .unknownTool(let name): "Unknown tool \(name)."
        }
    }
}

/// Stable JSON shape returned to the model through `callTool`.
public struct ShelfItemDTO: Equatable, Sendable, Codable {
    public var id: String
    public var title: String
    public var kind: String
    public var source: String
    public var summary: String
    public var body: String
    public var url: String?
    public var tags: [String]
    public var isRead: Bool
    public var highlights: [String]
    public var savedAt: Date

    public init(_ item: ShelfItem) {
        id = item.id.uuidString
        title = item.title
        kind = item.kind.rawValue
        source = item.source
        summary = item.summary
        body = item.body
        url = item.url?.absoluteString
        tags = item.tags
        isRead = item.isRead
        highlights = item.highlights
        savedAt = item.savedAt
    }
}

extension ShelfStoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .emptyTitle: "A shelf item needs a title."
        case .unknownItem(let id): "No shelf item has id \(id.uuidString)."
        case .emptyHighlight: "A highlight needs text."
        case .invalidKind(let kind): "kind must be article or note, not \(kind)."
        }
    }
}
