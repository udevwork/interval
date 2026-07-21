//
//  intervalApp.swift
//  interval
//
//  Created by Denis Kotelnikov on 21.07.2026.
//

import SwiftUI
import SwiftData

@main
struct intervalApp: App {
    init() {
        _ = NotificationManager.shared
        Subscription.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: WordProgress.self)
    }
}
