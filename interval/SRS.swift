//
//  SRS.swift
//  interval
//
//  Интервальное повторение: пул активных слов + лестница интервалов.
//

import Foundation
import SwiftData
import Observation

@Model
final class WordProgress {
    @Attribute(.unique) var word: String
    var streak: Int
    var correctCount: Int
    var wrongCount: Int
    var dueAt: Date
    var addedAt: Date
    var mastered: Bool

    init(word: String, dueAt: Date = .now) {
        self.word = word
        self.streak = 0
        self.correctCount = 0
        self.wrongCount = 0
        self.dueAt = dueAt
        self.addedAt = .now
        self.mastered = false
    }
}

/// Счётчики прогресса в одном месте: их читает и экран игры, и проверка лимита
/// бесплатных слов в ContentView. Обновляются после каждого ответа, поэтому
/// опрашивать базу по таймеру не нужно.
@Observable
final class GameStats {
    static let shared = GameStats()

    private(set) var learning = 0
    private(set) var mastered = 0

    private init() {}

    func refresh(context: ModelContext) {
        let counts = SRS.stats(context: context)
        learning = counts.learning
        mastered = counts.mastered
    }
}

enum SRS {
    /// Сколько слов одновременно в работе.
    static let poolSize = 20

    static let retryInterval: TimeInterval = 90            // после ошибки
    static let baseInterval: TimeInterval = 4 * 3600       // первый интервал
    static let masteredInterval: TimeInterval = 30 * 86400 // выученные всплывают раз в месяц

    // MARK: - Выборка

    /// Следующее слово: сначала пополняем пул, потом берём самое «просроченное».
    static func nextWord(context: ModelContext, store: DictionaryStore, excluding: String?) -> WordProgress? {
        fillPool(context: context, store: store)

        var descriptor = FetchDescriptor<WordProgress>(
            predicate: #Predicate { !$0.mastered },
            sortBy: [SortDescriptor(\.dueAt)]
        )
        var active = (try? context.fetch(descriptor)) ?? []

        // Выученные тоже иногда всплывают — когда подошёл их срок.
        descriptor = FetchDescriptor<WordProgress>(
            predicate: #Predicate { $0.mastered },
            sortBy: [SortDescriptor(\.dueAt)]
        )
        let now = Date.now
        if let review = (try? context.fetch(descriptor))?.first, review.dueAt <= now {
            active.insert(review, at: 0)
        }

        if active.count > 1, let excluding {
            active.removeAll { $0.word == excluding }
        }
        guard !active.isEmpty else { return nil }

        let due = active.filter { $0.dueAt <= now }
        // Лёгкая случайность среди ближайших, чтобы порядок не был предсказуемым.
        return (due.isEmpty ? active : due).prefix(3).randomElement()
    }

    /// Держим в работе poolSize слов: избранные — вне очереди, остальное — по уровню.
    private static func fillPool(context: ModelContext, store: DictionaryStore) {
        var all = (try? context.fetch(FetchDescriptor<WordProgress>())) ?? []

        // После обновления словаря часть слов может исчезнуть — иначе игра
        // упрётся в прогресс, для которого нет карточки.
        let stale = all.filter { store.entry(for: $0.word) == nil }
        if !stale.isEmpty {
            stale.forEach(context.delete)
            all.removeAll { store.entry(for: $0.word) == nil }
        }

        var tracked = Set(all.map(\.word))
        var activeCount = all.count { !$0.mastered }

        // Избранные добавляем всегда, даже если пул полон.
        for word in store.favorites where !tracked.contains(word) {
            context.insert(WordProgress(word: word))
            tracked.insert(word)
            activeCount += 1
        }

        guard activeCount < poolSize else { return }

        for entry in candidates(from: Settings.shared.startLevel, store: store)
        where !tracked.contains(entry.w) {
            context.insert(WordProgress(word: entry.w))
            activeCount += 1
            if activeCount >= poolSize { break }
        }
    }

    /// Порядок, в котором слова заходят в работу при выбранном уровне.
    ///
    /// Сначала выбранный уровень, дальше вверх до C1 — обычный ход обучения.
    /// Когда верхние уровни кончились, спускаемся вниз по одному, а не падаем
    /// сразу в A1: выучив всё C1, логичнее получить B2, чем «cat» и «dog».
    /// Внутри каждого уровня сохраняется порядок словаря — по частотности.
    static func candidates(from level: Int, store: DictionaryStore) -> [Entry] {
        let above = store.entries.filter { $0.l >= level }
        let below = stride(from: level - 1, through: 1, by: -1)
            .flatMap { lower in store.entries.filter { $0.l == lower } }
        return above + below
    }

    // MARK: - Обновление после ответа

    static func record(_ progress: WordProgress, correct: Bool) {
        if correct {
            progress.streak += 1
            progress.correctCount += 1
            // Ни одной ошибки за всё время — слово знакомое, выучивается быстрее.
            let masteredAfter = progress.wrongCount == 0 ? 3 : 6
            if progress.streak >= masteredAfter {
                progress.mastered = true
                progress.dueAt = .now + masteredInterval
            } else {
                let interval = baseInterval * pow(2, Double(progress.streak - 1))
                progress.dueAt = .now + min(interval, masteredInterval)
            }
        } else {
            progress.streak = 0
            progress.wrongCount += 1
            progress.mastered = false
            progress.dueAt = .now + retryInterval
        }
    }

    // MARK: - Статистика

    /// Сколько слов уже в работе ниже выбранного уровня. Именно из-за них
    /// сдвиг слайдера не даёт мгновенного эффекта — их нужно сперва выучить.
    static func pendingBelow(level: Int, context: ModelContext, store: DictionaryStore) -> Int {
        let active = (try? context.fetch(
            FetchDescriptor<WordProgress>(predicate: #Predicate { !$0.mastered }))) ?? []
        return active.count { (store.entry(for: $0.word)?.l ?? level) < level }
    }

    static func stats(context: ModelContext) -> (learning: Int, mastered: Int) {
        let learning = (try? context.fetchCount(
            FetchDescriptor<WordProgress>(predicate: #Predicate { !$0.mastered }))) ?? 0
        let mastered = (try? context.fetchCount(
            FetchDescriptor<WordProgress>(predicate: #Predicate { $0.mastered }))) ?? 0
        return (learning, mastered)
    }
}
