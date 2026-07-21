//
//  Streak.swift
//  interval
//
//  Дневные серии: 20 правильных ответов — день засчитан.
//

import Foundation
import Observation

@Observable
final class Streak {
    static let shared = Streak()

    /// Сколько правильных ответов нужно, чтобы день засчитался.
    static let dailyGoal = 20

    private(set) var todayCount = 0
    private(set) var days = 0        // сколько дней подряд
    private(set) var best = 0

    /// Последний день, в который цель была выполнена.
    private var lastDone: Date?
    /// День, за который ведётся todayCount.
    private var countedDay: Date?

    var doneToday: Bool { todayCount >= Self.dailyGoal }
    var left: Int { max(0, Self.dailyGoal - todayCount) }

    private let store = UserDefaults.standard

    private init() {
        todayCount = store.integer(forKey: "streak.today")
        days = store.integer(forKey: "streak.days")
        best = store.integer(forKey: "streak.best")
        lastDone = store.object(forKey: "streak.lastDone") as? Date
        countedDay = store.object(forKey: "streak.countedDay") as? Date
        refresh()
    }

    /// Пересчёт при открытии экрана и перед каждым ответом: сутки могли
    /// смениться прямо во время сессии.
    /// `now` вынесен в параметр, чтобы логику смены дат можно было проверить.
    func refresh(now: Date = .now) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)

        // Счётчик за день обнуляется со сменой суток.
        if countedDay == nil || !cal.isDate(countedDay!, inSameDayAs: today) {
            todayCount = 0
            countedDay = today
        }

        // Серия жива, только если цель выполнялась сегодня или вчера.
        // Пропущенный день обнаруживается сам, без фоновых задач.
        if let last = lastDone.map({ cal.startOfDay(for: $0) }) {
            let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
            if last < yesterday { days = 0 }
        } else {
            days = 0
        }
        save()
    }

    /// Правильный ответ. Возвращает true, если этим ответом закрыт день.
    @discardableResult
    func recordCorrect(now: Date = .now) -> Bool {
        refresh(now: now)
        guard !doneToday else { return false }

        todayCount += 1
        let justFinished = doneToday
        if justFinished { completeDay(now: now) }
        save()
        return justFinished
    }

    private func completeDay(now: Date) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!

        if let last = lastDone.map({ cal.startOfDay(for: $0) }), cal.isDate(last, inSameDayAs: yesterday) {
            days += 1
        } else {
            days = 1   // либо первый день, либо серия была прервана
        }
        lastDone = today
        best = max(best, days)
    }

    private func save() {
        store.set(todayCount, forKey: "streak.today")
        store.set(days, forKey: "streak.days")
        store.set(best, forKey: "streak.best")
        store.set(lastDone, forKey: "streak.lastDone")
        store.set(countedDay, forKey: "streak.countedDay")
    }
}
