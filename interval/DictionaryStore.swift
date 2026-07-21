//
//  DictionaryStore.swift
//  interval
//

import Foundation
import Observation

struct Entry: Codable, Identifiable, Hashable {
    let w: String          // слово
    let t: [String]        // переводы, первый — основной
    let l: Int             // уровень CEFR: 1 = A1 … 5 = C1
    let i: String?         // транскрипция IPA
    let c: String?         // тема, если её удалось определить

    var id: String { w }

    var levelName: String {
        ["", "A1", "A2", "B1", "B2", "C1"][min(max(l, 0), 5)]
    }
}

/// Чем листать словарь, когда строка поиска пуста.
enum Shelf: Hashable {
    case favorites
    case level(Int)
    case theme(String)

    var title: String {
        switch self {
        case .favorites: "Избранное"
        case .level(let l): ["", "A1", "A2", "B1", "B2", "C1"][min(max(l, 0), 5)]
        case .theme(let name): name
        }
    }
}

@Observable
final class DictionaryStore {
    /// Слова отсортированы по уровню CEFR, внутри уровня — по частотности речи.
    let entries: [Entry]
    private let byWord: [String: Entry]
    private let indexOf: [String: Int]

    var favorites: [String] {
        didSet { UserDefaults.standard.set(favorites, forKey: "favorites") }
    }

    init() {
        let url = Bundle.main.url(forResource: "dictionary", withExtension: "json")!
        let data = try! Data(contentsOf: url)
        entries = try! JSONDecoder().decode([Entry].self, from: data)
        byWord = Dictionary(uniqueKeysWithValues: entries.map { ($0.w, $0) })
        indexOf = Dictionary(uniqueKeysWithValues: entries.enumerated().map { ($1.w, $0) })
        favorites = UserDefaults.standard.stringArray(forKey: "favorites") ?? []
    }

    func entry(for word: String) -> Entry? { byWord[word] }

    /// Полки для листания: избранное, уровни CEFR, потом темы по убыванию размера.
    var shelves: [Shelf] {
        var result: [Shelf] = [.favorites]
        result += Set(entries.map(\.l)).sorted().map { Shelf.level($0) }

        var sizes: [String: Int] = [:]
        for e in entries {
            if let theme = e.c { sizes[theme, default: 0] += 1 }
        }
        result += sizes.sorted { ($0.value, $1.key) > ($1.value, $0.key) }
                       .map { Shelf.theme($0.key) }
        return result
    }

    func entries(on shelf: Shelf) -> [Entry] {
        switch shelf {
        case .favorites: favoriteEntries
        case .level(let l): entries.filter { $0.l == l }
        case .theme(let name): entries.filter { $0.c == name }
        }
    }

    /// Ложные варианты для викторины. Берём слова из той же части списка —
    /// они близки по уровню и частотности, поэтому правдоподобны и не выдают
    /// правильный ответ своей редкостью.
    func distractors(for entry: Entry, count: Int) -> [String] {
        guard let idx = indexOf[entry.w] else { return [] }
        let window = 400
        let lower = max(0, idx - window)
        let upper = min(entries.count - 1, idx + window)

        var picked: [String] = []
        var seen = Set(entry.t)
        var attempts = 0
        while picked.count < count && attempts < 500 {
            attempts += 1
            let candidate = entries[Int.random(in: lower...upper)]
            guard candidate.w != entry.w, let t = candidate.t.first, !seen.contains(t) else { continue }
            seen.insert(t)
            picked.append(t)
        }
        return picked
    }

    var favoriteEntries: [Entry] { favorites.compactMap { byWord[$0] } }

    func isFavorite(_ entry: Entry) -> Bool { favorites.contains(entry.w) }

    func toggleFavorite(_ entry: Entry) {
        if let i = favorites.firstIndex(of: entry.w) {
            favorites.remove(at: i)
        } else {
            favorites.insert(entry.w, at: 0)
        }
    }

    func search(_ query: String) -> [Entry] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }

        let isCyrillic = q.unicodeScalars.contains { CharacterSet(charactersIn: "а"..."я").contains($0) }

        var prefix: [Entry] = []
        var contains: [Entry] = []
        for e in entries {
            if isCyrillic {
                if e.t.contains(where: { $0.hasPrefix(q) }) { prefix.append(e) }
                else if e.t.contains(where: { $0.contains(q) }) { contains.append(e) }
            } else {
                if e.w.hasPrefix(q) { prefix.append(e) }
                else if e.w.contains(q) { contains.append(e) }
            }
            if prefix.count >= 50 { break }
        }
        return Array((prefix + contains).prefix(50))
    }
}
