//
//  QuizView.swift
//  interval
//

import SwiftUI
import SwiftData

struct QuizView: View {
    @Environment(DictionaryStore.self) private var store
    @Environment(\.modelContext) private var context
    @State private var notifications = NotificationManager.shared
    @State private var streak = Streak.shared

    @State private var current: WordProgress?
    @State private var options: [String] = []
    @State private var correct = ""
    @State private var picked: String?
    @State private var stats = (learning: 0, mastered: 0)
    @State private var dayJustDone = false

    private var answered: Bool { picked != nil }
    private var wasWrong: Bool { answered && picked != correct }
    private var currentEntry: Entry? { current.flatMap { store.entry(for: $0.word) } }

    var body: some View {
        VStack(spacing: 0) {
            header

            Spacer(minLength: 12)

            VStack(spacing: 8) {
                Text(current?.word ?? "")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                if let entry = currentEntry {
                    if let ipa = entry.i {
                        Text(ipa)
                            .font(.callout)
                            .foregroundStyle(.tertiary)
                    }
                    // После ошибки показываем все переводы слова — так лучше запоминается.
                    if wasWrong {
                        Text(entry.t.joined(separator: " · "))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 12)

            VStack(spacing: 10) {
                ForEach(options, id: \.self) { option in
                    OptionRow(text: option, state: state(for: option)) {
                        answer(option)
                    }
                    .phaseAnimator([0.0, -7, 7, -4, 4, 0.0], trigger: shakeTrigger(for: option)) { view, offset in
                        view.offset(x: offset)
                    } animation: { _ in .snappy(duration: 0.06) }
                }
            }
            .padding(.horizontal, 20)
            .allowsHitTesting(!answered)   // не .disabled — иначе гаснут цвета

            footer
        }
        .sensoryFeedback(trigger: picked) { _, new in
            guard let new else { return nil }
            return new == correct ? .success : .error
        }
        .overlay(alignment: .top) {
            if dayJustDone { dayDoneBanner }
        }
        .onAppear {
            notifications.refreshStatus()
            streak.refresh()
            if current == nil { nextQuestion() }
        }
    }

    // MARK: - Части экрана

    private var header: some View {
        VStack(spacing: 7) {
            HStack(spacing: 10) {
                if !notifications.authorized {
                    Button("Напоминания", systemImage: "bell") {
                        notifications.requestPermission()
                    }
                    .font(.footnote)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }

                if streak.days > 0 {
                    Label("\(streak.days)", systemImage: "flame.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.orange)
                        .contentTransition(.numericText())
                        .symbolEffect(.bounce, value: streak.days)
                }

                Spacer()

                Text(streak.doneToday ? "цель дня" : "\(streak.todayCount)/\(Streak.dailyGoal)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(streak.doneToday ? .green : .secondary)
                    .contentTransition(.numericText())

                Label("\(stats.mastered)", systemImage: "checkmark.seal.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.green.opacity(0.8))
                    .contentTransition(.numericText())
            }

            // Тонкая полоса дневного прогресса — занимает всего пару точек.
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.secondarySystemFill))
                    Capsule()
                        .fill(streak.doneToday ? Color.green : Color.orange)
                        .frame(width: geo.size.width * progressFraction)
                }
            }
            .frame(height: 3)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .animation(.snappy, value: streak.todayCount)
    }

    private var progressFraction: Double {
        min(1, Double(streak.todayCount) / Double(Streak.dailyGoal))
    }

    private var dayDoneBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "flame.fill")
                .foregroundStyle(.orange)
                .symbolEffect(.bounce, options: .repeat(2))
            Text(streak.days == 1
                 ? "День засчитан!"
                 : "День засчитан — \(streak.days) \(dayForm(streak.days)) подряд")
                .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: .capsule)
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
        .padding(.top, 56)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func dayForm(_ n: Int) -> String {
        let tail = n % 100
        if (11...14).contains(tail) { return "дней" }
        switch n % 10 {
        case 1: return "день"
        case 2...4: return "дня"
        default: return "дней"
        }
    }

    private var footer: some View {
        Text("\(stats.learning) в работе")
            .font(.footnote)
            .foregroundStyle(.tertiary)
            .contentTransition(.numericText())
            .padding(.vertical, 16)
    }

    // MARK: - Логика

    private func state(for option: String) -> OptionState {
        guard answered else { return .idle }
        if option == correct { return .correct }
        if option == picked { return .wrong }
        return .faded
    }

    /// Тряска только у неправильно выбранного варианта.
    private func shakeTrigger(for option: String) -> Bool {
        wasWrong && option == picked
    }

    private func answer(_ option: String) {
        guard let current, picked == nil else { return }
        let isCorrect = option == correct
        SRS.record(current, correct: isCorrect)
        try? context.save()

        if isCorrect {
            withAnimation(.snappy) { dayJustDone = streak.recordCorrect() }
        }

        withAnimation(.snappy(duration: 0.25)) { picked = option }

        DispatchQueue.main.asyncAfter(deadline: .now() + (isCorrect ? 0.6 : 2.2)) {
            nextQuestion()
        }
    }

    private func nextQuestion() {
        guard let progress = SRS.nextWord(context: context, store: store, excluding: current?.word),
              let entry = store.entry(for: progress.word) else { return }
        try? context.save()

        // Спрашиваем основное значение — оно стоит первым.
        let answer = entry.t[0]
        let distractors = store.distractors(for: entry, count: 5)

        withAnimation(.snappy) {
            current = progress
            correct = answer
            options = ([answer] + distractors).shuffled()
            picked = nil
            dayJustDone = false
            stats = SRS.stats(context: context)
        }
    }
}
