//
//  PaywallView.swift
//  interval
//

import SwiftUI

struct PaywallView: View {
    /// Сколько слов пользователь уже выучил — показываем в заголовке.
    let mastered: Int
    /// Пейвол после лимита закрыть нельзя; открытый из настроек — можно.
    let dismissible: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var subscription = Subscription.shared
    @State private var doc: LegalDoc?

    var body: some View {
        VStack(spacing: 0) {
            if dismissible {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(8)
                            .background(Color(.secondarySystemFill), in: .circle)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
            }

            ScrollView {
                VStack(spacing: 0) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.orange)
                        .padding(.top, dismissible ? 8 : 44)
                        .padding(.bottom, 20)

                    Text("Ты уже выучил \(mastered) \(wordForm(mastered))!")
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)

                    Text("Продолжай в том же духе, самое главное не останавливаться!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                        .padding(.horizontal, 8)

                    VStack(alignment: .leading, spacing: 14) {
                        benefit("infinity", "Весь словарь", "4500 слов от A1 до C1 — без ограничений.")
                        benefit("chart.line.uptrend.xyaxis", "Интервальные повторения", "Слова возвращаются ровно тогда, когда начинают забываться.")
                        benefit("bell.badge", "Напоминания", "Три коротких подхода в день, чтобы не терять серию.")
                    }
                    .padding(.top, 28)
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, 24)
            }
            .scrollBounceBehavior(.basedOnSize)

            purchaseArea
        }
        .sheet(item: $doc) { LegalView(doc: $0) }
        .task { await subscription.reload() }
        .interactiveDismissDisabled(!dismissible)
    }

    // MARK: - Части

    private func benefit(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.orange)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private var purchaseArea: some View {
        VStack(spacing: 12) {
            if subscription.isSubscribed {
                Label("Подписка активна", systemImage: "checkmark.seal.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.green)
                    .padding(.vertical, 8)

                Text("Управлять подпиской можно в настройках Apple ID.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                if let price = subscription.priceLine {
                    Text(price)
                        .font(.title3.weight(.semibold))
                } else {
                    ProgressView().padding(.vertical, 4)
                }

                Button {
                    Task { await subscription.buy() }
                } label: {
                    Group {
                        if subscription.busy {
                            ProgressView().tint(.white)
                        } else {
                            Text("Подписаться")
                                .font(.body.weight(.semibold))
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(subscription.package == nil || subscription.busy)

                if let error = subscription.errorText {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                // Обязательное раскрытие условий автопродления.
                Text(disclosure)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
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
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .background(.bar)
    }

    private var disclosure: String {
        "Подписка продлевается автоматически \(subscription.renewalPhrase), пока вы её не отмените. Оплата спишется с вашего Apple ID при подтверждении покупки. Отменить можно в настройках Apple ID не позднее чем за 24 часа до конца периода."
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
