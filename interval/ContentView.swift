//
//  ContentView.swift
//  interval
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @State private var store = DictionaryStore()
    @State private var notifications = NotificationManager.shared
    @State private var subscription = Subscription.shared
    @State private var stats = GameStats.shared
    @State private var tab = "search"
    @AppStorage("onboarded") private var onboarded = false

    /// Бесплатно — пока не выучено freeWordLimit слов. Дальше только по подписке.
    private var locked: Bool {
        !subscription.isSubscribed && stats.mastered >= Subscription.freeWordLimit
    }

    /// Оба экрана показываются поверх всего, поэтому идут через один
    /// fullScreenCover: два одновременно SwiftUI показать не может.
    private enum Cover: Int, Identifiable {
        case onboarding, paywall
        var id: Int { rawValue }
    }

    private var cover: Cover? {
        if !onboarded { return .onboarding }
        return locked ? .paywall : nil
    }

    var body: some View {
        TabView(selection: $tab) {
            Tab("Поиск", systemImage: "magnifyingglass", value: "search") {
                SearchView()
            }
            Tab("Игра", systemImage: "square.stack.3d.up", value: "quiz") {
                QuizView()
            }
            Tab("Настройки", systemImage: "slider.horizontal.3", value: "settings") {
                SettingsView()
            }
        }
        .environment(store)
        .fullScreenCover(item: .constant(cover)) { which in
            switch which {
            case .onboarding:
                OnboardingView { onboarded = true }
            case .paywall:
                PaywallView(mastered: stats.mastered, dismissible: false)
            }
        }
        .onChange(of: notifications.quizRequested) {
            if notifications.quizRequested {
                tab = "quiz"
                notifications.quizRequested = false
            }
        }
        .onAppear { stats.refresh(context: context) }
    }
}

#Preview {
    ContentView()
}
