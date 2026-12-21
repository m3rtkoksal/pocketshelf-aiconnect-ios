import Foundation

public struct BridgeLogEntry: Identifiable, Hashable, Sendable {
    public enum Kind: String, Sendable, Codable {
        case tool
        case handoff
        case bridge
        case error
    }

    public var id: UUID
    public var date: Date
    public var kind: Kind
    public var title: String
    public var detail: String

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        kind: Kind,
        title: String,
        detail: String
    ) {
        self.id = id
        self.date = date
        self.kind = kind
        self.title = title
        self.detail = detail
    }
}
