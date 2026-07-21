//
//  SettingsView.swift
//  interval
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(DictionaryStore.self) private var store
    @Environment(\.modelContext) private var context
    @State private var settings = Settings.shared
    @State private var streak = Streak.shared
    @State private var subscription = Subscription.shared
    @State private var pending = 0
    @State private var showPaywall = false
    @State private var doc: LegalDoc?

    private var level: Binding<Double> {
        Binding(get: { Double(settings.startLevel) },
                set: { settings.startLevel = Int($0.rounded()) })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                streakSection
                    .padding(.bottom, 36)

                Text("Уровень новых слов")
                    .font(.title2.weight(.semibold))
                    .padding(.bottom, 4)

                Text("Откуда брать слова, когда в пуле освобождается место.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 28)

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(Settings.name(settings.startLevel))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .frame(minWidth: 76, alignment: .leading)

                    Text(Settings.hint(settings.startLevel))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Slider(value: level, in: 1...5, step: 1)
                    .padding(.top, 4)

                HStack {
                    ForEach(1...5, id: \.self) { l in
                        Text(Settings.name(l))
                            .font(.caption2)
                            .foregroundStyle(l == settings.startLevel ? .primary : .tertiary)
                        if l < 5 { Spacer() }
                    }
                }
                .padding(.bottom, 24)

                Text("\(available) слов этого уровня и выше")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .contentTransition(.numericText())

                if pending > 0 {
                    delayNotice
                        .padding(.top, 24)
                }

                subscriptionSection
                    .padding(.top, 36)
            }
            .padding(24)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(mastered: GameStats.shared.mastered, dismissible: true)
        }
        .sheet(item: $doc) { LegalView(doc: $0) }
        .onAppear {
            streak.refresh()
            refresh()
        }
        .onChange(of: settings.startLevel) { refresh() }
    }

    private var streakSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Серия")
                .font(.title2.weight(.semibold))
                .padding(.bottom, 4)

            Text("День засчитывается за \(Streak.dailyGoal) правильных ответов. Пропустил день — серия обнуляется.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 20)

            HStack(spacing: 12) {
                stat(value: "\(streak.days)", caption: "дней подряд",
                     tint: streak.days > 0 ? .orange : .secondary,
                     icon: "flame.fill")
                stat(value: "\(streak.best)", caption: "лучший результат",
                     tint: .secondary, icon: "trophy.fill")
            }
            .padding(.bottom, 12)

            HStack(spacing: 6) {
                Image(systemName: streak.doneToday ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(streak.doneToday ? Color.green : Color.secondary)
                    .font(.footnote)
                    .contentTransition(.symbolEffect(.replace))
                Text(streak.doneToday
                     ? "Сегодня цель выполнена"
                     : "Сегодня \(streak.todayCount) из \(Streak.dailyGoal) — осталось \(streak.left)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
        }
    }

    private var subscriptionSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Подписка")
                .font(.title2.weight(.semibold))
                .padding(.bottom, 4)

            if subscription.isSubscribed {
                Text("Подписка активна — спасибо! Управлять ей можно в настройках Apple ID.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 16)
            } else {
                Text("Бесплатно доступны первые \(Subscription.freeWordLimit) выученных слов. Дальше нужна подписка.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 16)

                Button {
                    showPaywall = true
                } label: {
                    Text(subscription.priceLine.map { "Оформить подписку · \($0)" } ?? "Оформить подписку")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .padding(.bottom, 12)
            }

            HStack(spacing: 16) {
                Button("Восстановить покупки") {
                    Task { await subscription.restore() }
                }
                Button("Конфиденциальность") { doc = .privacy }
                Button("Условия") { doc = .terms }
            }
            .font(.caption)
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
    }

    private func stat(value: String, caption: String, tint: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.footnote)
                    .foregroundStyle(tint)
                Text(value)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
            }
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
    }

    /// Главное, что нужно объяснить: слайдер не выкидывает то, что уже в работе.
    private var delayNotice: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "clock.arrow.circlepath")
                .foregroundStyle(.orange)
                .font(.subheadline)

            VStack(alignment: .leading, spacing: 4) {
                Text("Эффект будет не сразу")
                    .font(.subheadline.weight(.semibold))
                Text("Сейчас в работе \(pending) \(wordForm(pending)) ниже выбранного уровня. Они останутся, пока ты их не выучишь — новые слова начнут приходить с нового уровня по мере того, как пул освобождается.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
    }

    private var available: Int {
        store.entries.count { $0.l >= settings.startLevel }
    }

    private func refresh() {
        withAnimation(.snappy) {
            pending = SRS.pendingBelow(level: settings.startLevel, context: context, store: store)
        }
    }

    private func wordForm(_ n: Int) -> String {
        let tail = n % 100
        if (11...14).contains(tail) { return "слов" }
        switch n % 10 {
        case 1: return "слово"
        case 2...4: return "слова"
        default: return "слов"
        }
    }
}
