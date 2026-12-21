import Foundation

/// Tool definitions that match AI Connect's `ToolSource.listTools` contract:
/// `name`, `description`, `inputSchema`, and optional `annotations.readOnlyHint`.
public enum MCPToolCatalog: Sendable {
    public static let listItems = "list_items"
    public static let searchItems = "search_items"
    public static let getItem = "get_item"
    public static let addItem = "add_item"
    public static let setReadStatus = "set_read_status"
    public static let addHighlight = "add_highlight"

    public static let names: [String] = [
        listItems, searchItems, getItem, addItem, setReadStatus, addHighlight
    ]

    public static var definitions: [JSONValue] {
        [
            objectSchemaTool(
                name: listItems,
                description: "List PocketShelf items. Optional filters: tag, unreadOnly, kind (article or note).",
                readOnly: true,
                properties: [
                    "tag": stringProperty("Keep items that carry this tag."),
                    "unreadOnly": boolProperty("When true, return unread items only."),
                    "kind": enumProperty("Limit to articles or notes.", values: ["article", "note"])
                ]
            ),
            objectSchemaTool(
                name: searchItems,
                description: "Search titles, summaries, notes, tags, and highlights.",
                readOnly: true,
                properties: [
                    "query": stringProperty("Words to find on the shelf.")
                ],
                required: ["query"]
            ),
            objectSchemaTool(
                name: getItem,
                description: "Read one shelf item by id, including highlights and read status.",
                readOnly: true,
                properties: [
                    "id": stringProperty("The item's UUID.")
                ],
                required: ["id"]
            ),
            objectSchemaTool(
                name: addItem,
                description: "Save a new article or note on the shelf.",
                readOnly: false,
                properties: [
                    "title": stringProperty("Title of the article or note."),
                    "kind": enumProperty("article or note. Defaults to note.", values: ["article", "note"]),
                    "source": stringProperty("Where the item came from."),
                    "summary": stringProperty("One-line summary."),
                    "body": stringProperty("Full note or article text."),
                    "url": stringProperty("Optional http(s) URL."),
                    "tags": .object([
                        "type": .string("array"),
                        "items": .object(["type": .string("string")]),
                        "description": .string("Tags to attach.")
                    ])
                ],
                required: ["title"]
            ),
            objectSchemaTool(
                name: setReadStatus,
                description: "Mark a shelf item read or unread.",
                readOnly: false,
                properties: [
                    "id": stringProperty("The item's UUID."),
                    "isRead": boolProperty("True to mark read, false to mark unread.")
                ],
                required: ["id", "isRead"]
            ),
            objectSchemaTool(
                name: addHighlight,
                description: "Add a highlight to a shelf item.",
                readOnly: false,
                properties: [
                    "id": stringProperty("The item's UUID."),
                    "text": stringProperty("The highlighted sentence.")
                ],
                required: ["id", "text"]
            )
        ]
    }

    private static func objectSchemaTool(
        name: String,
        description: String,
        readOnly: Bool,
        properties: [String: JSONValue],
        required: [String] = []
    ) -> JSONValue {
        var schema: [String: JSONValue] = [
            "type": .string("object"),
            "properties": .object(properties)
        ]
        if !required.isEmpty {
            schema["required"] = .array(required.map(JSONValue.string))
        }
        return .object([
            "name": .string(name),
            "description": .string(description),
            "inputSchema": .object(schema),
            "annotations": .object(["readOnlyHint": .bool(readOnly)])
        ])
    }

    private static func stringProperty(_ description: String) -> JSONValue {
        .object(["type": .string("string"), "description": .string(description)])
    }

    private static func boolProperty(_ description: String) -> JSONValue {
        .object(["type": .string("boolean"), "description": .string(description)])
    }

    private static func enumProperty(_ description: String, values: [String]) -> JSONValue {
        .object([
            "type": .string("string"),
            "enum": .array(values.map(JSONValue.string)),
            "description": .string(description)
        ])
    }
}
