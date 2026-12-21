import SwiftUI

struct ItemDetailView: View {
    @Environment(AppModel.self) private var model
    let itemID: UUID
    @State private var highlightDraft = ""
    @State private var highlightError: String?

    var body: some View {
        if let item = model.store.item(id: itemID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(item.kind.rawValue.uppercased())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(item.title)
                        .font(.largeTitle.weight(.semibold))
                    Text(item.source)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(item.summary)
                        .font(.body)
                    if let url = item.url {
                        Link(url.absoluteString, destination: url)
                            .font(.footnote)
                    }
                    HStack {
                        ForEach(item.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.brown.opacity(0.12), in: Capsule())
                        }
                    }
                    Divider()
                    Text(item.body)
                        .font(.body)
                    Divider()
                    Text("Highlights")
                        .font(.headline)
                    if item.highlights.isEmpty {
                        Text("No highlights yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(item.highlights, id: \.self) { highlight in
                            Text("“\(highlight)”")
                                .italic()
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.yellow.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    HStack {
                        TextField("Add a highlight", text: $highlightDraft)
                            .textFieldStyle(.roundedBorder)
                        Button("Save") {
                            saveHighlight()
                        }
                        .disabled(highlightDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if let highlightError {
                        Text(highlightError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
                .padding(20)
            }
            .navigationTitle(item.isRead ? "Read" : "Unread")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(item.isRead ? "Mark unread" : "Mark read") {
                        model.toggleRead(item)
                    }
                }
            }
        } else {
            ContentUnavailableView("Item removed", systemImage: "questionmark.folder")
        }
    }

    private func saveHighlight() {
        guard let item = model.store.item(id: itemID) else { return }
        do {
            try model.addHighlight(to: item, text: highlightDraft)
            highlightDraft = ""
            highlightError = nil
        } catch {
            highlightError = error.localizedDescription
        }
    }
}
