import SwiftUI

struct AddItemView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var kind: ShelfItem.Kind = .article
    @State private var source = ""
    @State private var summary = ""
    @State private var bodyText = ""
    @State private var urlText = ""
    @State private var tagsText = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                Picker("Kind", selection: $kind) {
                    Text("Article").tag(ShelfItem.Kind.article)
                    Text("Note").tag(ShelfItem.Kind.note)
                }
                TextField("Source", text: $source)
                TextField("Summary", text: $summary)
                TextField("URL", text: $urlText)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                TextField("Tags, comma separated", text: $tagsText)
                TextField("Body", text: $bodyText, axis: .vertical)
                    .lineLimit(4...10)
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
            }
            .navigationTitle("Add to shelf")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmedURL = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = trimmedURL.isEmpty ? nil : URL(string: trimmedURL)
        if !trimmedURL.isEmpty, url == nil {
            errorMessage = "The URL could not be parsed."
            return
        }
        let tags = tagsText.split(separator: ",").map { String($0) }
        do {
            try model.addItem(
                title: title,
                kind: kind,
                source: source,
                summary: summary,
                body: bodyText,
                url: url,
                tags: tags
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
