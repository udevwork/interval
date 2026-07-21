//
//  ContentView.swift
//  interval
//

import SwiftUI

struct ContentView: View {
    @State private var store = DictionaryStore()
    @State private var notifications = NotificationManager.shared
    @State private var tab = "search"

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
        .onChange(of: notifications.quizRequested) {
            if notifications.quizRequested {
                tab = "quiz"
                notifications.quizRequested = false
            }
        }
    }
}

#Preview {
    ContentView()
}
