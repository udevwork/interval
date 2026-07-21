//
//  SearchView.swift
//  interval
//

import SwiftUI

struct SearchView: View {
    @Environment(DictionaryStore.self) private var store
    @State private var query = ""
    @State private var shelf: Shelf = .favorites
    @FocusState private var focused: Bool

    private var browsing: Bool { query.isEmpty }

    private var results: [Entry] {
        browsing ? store.entries(on: shelf) : store.search(query)
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("слово или перевод", text: $query)
                .font(.title2.weight(.medium))
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .focused($focused)
                .padding(.horizontal, 24)
                .padding(.vertical, 16)

            if browsing { shelfPicker }

            Divider()

            List {
                if results.isEmpty {
                    Text(shelf == .favorites
                         ? "Отметь слово звёздочкой — оно будет попадаться в игре чаще."
                         : "Здесь пока пусто.")
                        .foregroundStyle(.secondary)
                        .listRowSeparator(.hidden)
                        .padding(.top, 24)
                }
                ForEach(results) { entry in
                    WordRow(entry: entry)
                }
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.immediately)
            .animation(.snappy, value: results)
        }
    }

    /// Полки: избранное, уровни A1…C1 и темы.
    private var shelfPicker: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(store.shelves, id: \.self) { item in
                    let selected = item == shelf
                    Button {
                        withAnimation(.snappy) { shelf = item }
                    } label: {
                        Text(item.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(selected ? Color(.systemBackground) : .primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(selected ? Color.primary : Color(.secondarySystemFill),
                                        in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .scrollIndicators(.hidden)
    }
}

struct WordRow: View {
    @Environment(DictionaryStore.self) private var store
    let entry: Entry

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(entry.w)
                        .font(.body.weight(.semibold))
                    if let ipa = entry.i {
                        Text(ipa)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    Text(entry.levelName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color(.secondarySystemFill), in: .capsule)
                }
                Text(entry.t.joined(separator: ", "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                withAnimation(.bouncy) { store.toggleFavorite(entry) }
            } label: {
                Image(systemName: store.isFavorite(entry) ? "star.fill" : "star")
                    .foregroundStyle(store.isFavorite(entry) ? .yellow : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}
