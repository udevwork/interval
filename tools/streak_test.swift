import Foundation

// Копия логики из interval/Streak.swift без UserDefaults, чтобы проверить
// поведение на границах суток.
final class StreakLogic {
    static let dailyGoal = 20

    var todayCount = 0
    var days = 0
    var best = 0
    var lastDone: Date?
    var countedDay: Date?

    var doneToday: Bool { todayCount >= Self.dailyGoal }

    func refresh(now: Date) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)

        if countedDay == nil || !cal.isDate(countedDay!, inSameDayAs: today) {
            todayCount = 0
            countedDay = today
        }

        if let last = lastDone.map({ cal.startOfDay(for: $0) }) {
            let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
            if last < yesterday { days = 0 }
        } else {
            days = 0
        }
    }

    @discardableResult
    func recordCorrect(now: Date) -> Bool {
        refresh(now: now)
        guard !doneToday else { return false }
        todayCount += 1
        let justFinished = doneToday
        if justFinished { completeDay(now: now) }
        return justFinished
    }

    private func completeDay(now: Date) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
        if let last = lastDone.map({ cal.startOfDay(for: $0) }), cal.isDate(last, inSameDayAs: yesterday) {
            days += 1
        } else {
            days = 1
        }
        lastDone = today
        best = max(best, days)
    }
}

// --- проверки ---

let cal = Calendar.current
let day0 = cal.startOfDay(for: Date(timeIntervalSince1970: 1_700_000_000))
func day(_ n: Int, hour: Int = 12) -> Date {
    cal.date(byAdding: .hour, value: hour, to: cal.date(byAdding: .day, value: n, to: day0)!)!
}

var failures = 0
func check(_ what: String, _ got: Int, _ want: Int) {
    let ok = got == want
    if !ok { failures += 1 }
    print("  \(ok ? "OK  " : "FAIL") \(what): \(got) (ждём \(want))")
}

func play(_ s: StreakLogic, day n: Int, answers: Int) {
    for _ in 0..<answers { s.recordCorrect(now: day(n)) }
}

print("Три дня подряд:")
let a = StreakLogic()
play(a, day: 0, answers: 20); check("день 1", a.days, 1)
play(a, day: 1, answers: 20); check("день 2", a.days, 2)
play(a, day: 2, answers: 20); check("день 3", a.days, 3)

print("\nПропуск дня обнуляет:")
let b = StreakLogic()
play(b, day: 0, answers: 20)
play(b, day: 1, answers: 20); check("перед пропуском", b.days, 2)
play(b, day: 3, answers: 20); check("после пропуска", b.days, 1)
check("лучший результат сохранился", b.best, 2)

print("\nНеполный день не засчитывается:")
let c = StreakLogic()
play(c, day: 0, answers: 20)
play(c, day: 1, answers: 19); check("19 ответов", c.days, 1)
c.recordCorrect(now: day(1)); check("20-й ответ", c.days, 2)

print("\nЛишние ответы не накручивают:")
let d = StreakLogic()
play(d, day: 0, answers: 50); check("50 ответов за день", d.days, 1)
check("счётчик не выше цели", d.todayCount, 20)

print("\nСмена суток во время сессии:")
let e = StreakLogic()
play(e, day: 0, answers: 20)
e.refresh(now: day(1, hour: 1))
check("счётчик за новый день", e.todayCount, 0)
check("серия ещё жива", e.days, 1)

print("\nСерия сгорает без ответов:")
let f = StreakLogic()
play(f, day: 0, answers: 20)
f.refresh(now: day(2))
check("через два дня", f.days, 0)

print(failures == 0 ? "\nВсе проверки пройдены" : "\nПровалено проверок: \(failures)")
exit(failures == 0 ? 0 : 1)
