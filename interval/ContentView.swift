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

    /// Бесплатно — пока не выучено freeWordLimit слов. Дальше только по подписке.
    private var locked: Bool {
        !subscription.isSubscribed && stats.mastered >= Subscription.freeWordLimit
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
        .fullScreenCover(isPresented: .constant(locked)) {
            PaywallView(mastered: stats.mastered, dismissible: false)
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
