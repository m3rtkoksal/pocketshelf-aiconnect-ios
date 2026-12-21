import Foundation
import Testing
@testable import PocketShelfCore

@Suite("ShelfStore")
struct ShelfStoreTests {
    @Test("filters unread articles and tags")
    func filters() {
        let store = ShelfStore()
        let unread = store.filtered(by: .unread, tag: nil, query: "")
        #expect(unread.allSatisfy { !$0.isRead })
        let tagged = store.filtered(by: .all, tag: "fiction", query: "")
        #expect(tagged.allSatisfy { $0.tags.contains("fiction") })
        let searched = store.filtered(by: .all, tag: nil, query: "Piranesi")
        #expect(searched.contains { $0.title.contains("Piranesi") })
    }

    @Test("add rejects an empty title")
    func emptyTitle() {
        var store = ShelfStore(items: [])
        #expect(throws: ShelfStoreError.emptyTitle) {
            _ = try store.add(
                title: "  ",
                kind: .note,
                source: "",
                summary: "",
                body: "",
                url: nil,
                tags: []
            )
        }
    }
}
