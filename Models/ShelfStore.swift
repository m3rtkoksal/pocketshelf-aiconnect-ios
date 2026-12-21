import Foundation

public enum ShelfStoreError: Error, Equatable, Sendable {
    case emptyTitle
    case unknownItem(UUID)
    case emptyHighlight
    case invalidKind(String)
}

/// In-memory reading list used by the native UI and by MCP tool dispatch.
public struct ShelfStore: Equatable, Sendable {
    public private(set) var items: [ShelfItem]

    public init(items: [ShelfItem] = SampleShelf.items) {
        self.items = items
    }

    public var allTags: [String] {
        Array(Set(items.flatMap(\.tags))).sorted()
    }

    public func item(id: UUID) -> ShelfItem? {
        items.first { $0.id == id }
    }

    public func filtered(by filter: ShelfFilter, tag: String?, query: String) -> [ShelfItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return items.filter { item in
            let matchesFilter: Bool = switch filter {
            case .all: true
            case .unread: !item.isRead
            case .read: item.isRead
            case .articles: item.kind == .article
            case .notes: item.kind == .note
            }
            let matchesTag = tag.map { item.tags.contains($0) } ?? true
            let matchesQuery: Bool
            if trimmed.isEmpty {
                matchesQuery = true
            } else {
                let haystack = ([item.title, item.summary, item.source, item.body] + item.tags + item.highlights)
                    .joined(separator: " ")
                    .localizedCaseInsensitiveContains(trimmed)
                matchesQuery = haystack
            }
            return matchesFilter && matchesTag && matchesQuery
        }
        .sorted { $0.savedAt > $1.savedAt }
    }

    public mutating func add(
        title: String,
        kind: ShelfItem.Kind,
        source: String,
        summary: String,
        body: String,
        url: URL?,
        tags: [String],
        isRead: Bool = false
    ) throws -> ShelfItem {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { throw ShelfStoreError.emptyTitle }
        let item = ShelfItem(
            title: trimmedTitle,
            kind: kind,
            source: source.trimmingCharacters(in: .whitespacesAndNewlines).ifEmpty("PocketShelf"),
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            body: body.trimmingCharacters(in: .whitespacesAndNewlines),
            url: url,
            tags: Self.normalizedTags(tags),
            isRead: isRead
        )
        items.insert(item, at: 0)
        return item
    }

    public mutating func setRead(id: UUID, isRead: Bool) throws -> ShelfItem {
        guard let index = items.firstIndex(where: { $0.id == id }) else {
            throw ShelfStoreError.unknownItem(id)
        }
        items[index].isRead = isRead
        return items[index]
    }

    public mutating func toggleRead(id: UUID) throws -> ShelfItem {
        guard let current = item(id: id) else { throw ShelfStoreError.unknownItem(id) }
        return try setRead(id: id, isRead: !current.isRead)
    }

    public mutating func addHighlight(id: UUID, text: String) throws -> ShelfItem {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ShelfStoreError.emptyHighlight }
        guard let index = items.firstIndex(where: { $0.id == id }) else {
            throw ShelfStoreError.unknownItem(id)
        }
        if !items[index].highlights.contains(trimmed) {
            items[index].highlights.append(trimmed)
        }
        return items[index]
    }

    public func search(query: String) -> [ShelfItem] {
        filtered(by: .all, tag: nil, query: query)
    }

    private static func normalizedTags(_ tags: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for tag in tags {
            let value = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !value.isEmpty, seen.insert(value).inserted else { continue }
            result.append(value)
        }
        return result
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        isEmpty ? fallback : self
    }
}
