//
//  OnboardingView.swift
//  interval
//

import SwiftUI

struct OnboardingView: View {
    let done: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Учить английские слова")
                        .font(.largeTitle.weight(.bold))
                        .padding(.top, 48)

                    Text("И больше ничего.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .padding(.top, 6)
                        .padding(.bottom, 40)

                    block(
                        "Почему так",
                        "В других приложениях курсы, награды, уровни, персонажи. Пока разберёшься в интерфейсе — учить уже некогда."
                    )

                    block(
                        "Как это работает",
                        "Слово и шесть переводов. Ошибся — вернётся через полторы минуты. Ответил верно — через четыре часа, потом через восемь, потом через шестнадцать. Каждый раз вдвое реже — слово приходит тогда, когда его пора освежить."
                    )

                    block(
                        "Волна",
                        "В работе всегда двадцать слов. Выучил — на его место заходит следующее. Так по всему словарю: 4500 слов от A1 до C1."
                    )

                    Text("Три напоминания в день, минута за подход.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button(action: done) {
                Text("Начать")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .padding(.horizontal, 28)
            .padding(.top, 12)
            .padding(.bottom, 16)
            .background(.bar)
        }
    }

    private func block(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 28)
    }
}
