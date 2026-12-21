import Foundation

/// A saved article or note on the PocketShelf reading list.
public struct ShelfItem: Identifiable, Hashable, Sendable, Codable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        case article
        case note
    }

    public var id: UUID
    public var title: String
    public var kind: Kind
    public var source: String
    public var summary: String
    public var body: String
    public var url: URL?
    public var tags: [String]
    public var isRead: Bool
    public var highlights: [String]
    public var savedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        kind: Kind,
        source: String,
        summary: String,
        body: String,
        url: URL? = nil,
        tags: [String],
        isRead: Bool,
        highlights: [String] = [],
        savedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.source = source
        self.summary = summary
        self.body = body
        self.url = url
        self.tags = tags
        self.isRead = isRead
        self.highlights = highlights
        self.savedAt = savedAt
    }
}

public enum ShelfFilter: String, Sendable, CaseIterable, Identifiable {
    case all
    case unread
    case read
    case articles
    case notes

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all: "All"
        case .unread: "Unread"
        case .read: "Read"
        case .articles: "Articles"
        case .notes: "Notes"
        }
    }
}
