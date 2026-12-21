import SwiftUI

struct ShelfListView: View {
    @Environment(AppModel.self) private var model
    @State private var isAdding = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            List {
                Section {
                    filterBar
                    tagBar
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)

                if model.visibleItems.isEmpty {
                    ContentUnavailableView(
                        "Nothing on this shelf",
                        systemImage: "tray",
                        description: Text("Add an article or note, or clear the current filter.")
                    )
                } else {
                    ForEach(model.visibleItems) { item in
                        NavigationLink(value: item.id) {
                            ShelfRow(item: item) {
                                model.toggleRead(item)
                            }
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("PocketShelf")
            .searchable(text: $model.query, prompt: "Search titles, tags, highlights")
            .navigationDestination(for: UUID.self) { id in
                if let item = model.store.item(id: id) {
                    ItemDetailView(itemID: item.id)
                } else {
                    ContentUnavailableView("Item removed", systemImage: "questionmark.folder")
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isAdding = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add item")
                }
            }
            .sheet(isPresented: $isAdding) {
                AddItemView()
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ShelfFilter.allCases) { filter in
                    Button(filter.title) {
                        model.filter = filter
                    }
                    .buttonStyle(ChipButtonStyle(selected: model.filter == filter))
                }
            }
        }
    }

    private var tagBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button("Any tag") { model.selectedTag = nil }
                    .buttonStyle(ChipButtonStyle(selected: model.selectedTag == nil))
                ForEach(model.store.allTags, id: \.self) { tag in
                    Button(tag) {
                        model.selectedTag = model.selectedTag == tag ? nil : tag
                    }
                    .buttonStyle(ChipButtonStyle(selected: model.selectedTag == tag))
                }
            }
        }
    }
}

private struct ShelfRow: View {
    let item: ShelfItem
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.isRead ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isRead ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isRead ? "Mark unread" : "Mark read")

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.title)
                        .font(.headline)
                        .strikethrough(item.isRead, color: .secondary)
                    Spacer()
                    Text(item.kind.rawValue.uppercased())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Text(item.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    ForEach(item.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.brown.opacity(0.12), in: Capsule())
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct ChipButtonStyle: ButtonStyle {
    var selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(selected ? Color.brown.opacity(0.22) : Color.secondary.opacity(0.12), in: Capsule())
            .foregroundStyle(selected ? Color.brown : Color.primary)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
