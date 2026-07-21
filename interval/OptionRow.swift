//
//  OptionRow.swift
//  interval
//

import SwiftUI

enum OptionState {
    case idle      // ещё не ответили
    case correct   // правильный вариант
    case wrong     // выбранный неправильный
    case faded     // остальные после ответа

    var tint: Color {
        switch self {
        case .idle, .faded: .primary
        case .correct: .green
        case .wrong: .red
        }
    }

    var icon: String? {
        switch self {
        case .correct: "checkmark"
        case .wrong: "xmark"
        case .idle, .faded: nil
        }
    }
}

struct OptionRow: View {
    let text: String
    let state: OptionState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(text)
                    .font(.body.weight(.medium))
                    .foregroundStyle(state == .faded ? .secondary : state.tint)

                if let icon = state.icon {
                    Image(systemName: icon)
                        .font(.body.weight(.bold))
                        .foregroundStyle(state.tint)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: 14)
                    .fill(fill)
                    .stroke(stroke, lineWidth: 1.5)
            }
        }
        .buttonStyle(PressStyle())
        .opacity(state == .faded ? 0.45 : 1)
    }

    private var fill: Color {
        switch state {
        case .idle, .faded: Color(.secondarySystemBackground)
        case .correct: .green.opacity(0.14)
        case .wrong: .red.opacity(0.14)
        }
    }

    private var stroke: Color {
        switch state {
        case .idle, .faded: .clear
        case .correct: .green.opacity(0.5)
        case .wrong: .red.opacity(0.5)
        }
    }
}

/// Лёгкое нажатие вместо стандартной подсветки.
private struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}
