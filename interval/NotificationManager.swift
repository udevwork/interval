//
//  NotificationManager.swift
//  interval
//

import Foundation
import UserNotifications
import Observation

@Observable
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    var authorized = false
    var quizRequested = false

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        refreshStatus()
    }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            Task { @MainActor in
                self.authorized = settings.authorizationStatus == .authorized
                if self.authorized { self.schedule() }
            }
        }
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            Task { @MainActor in
                self.authorized = granted
                if granted { self.schedule() }
            }
        }
    }

    /// Три повторяющихся пуша в день.
    private func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        for hour in [10, 15, 20] {
            let content = UNMutableNotificationContent()
            content.title = "Пора повторить слова"
            content.body = "Небольшая тренировка — одна минута."
            content.sound = .default

            var components = DateComponents()
            components.hour = hour
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            center.add(UNNotificationRequest(identifier: "interval-\(hour)", content: content, trigger: trigger))
        }
    }

    // Тап по пушу — открываем игру.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        await MainActor.run { quizRequested = true }
    }

    // Показываем баннер даже когда приложение открыто.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
