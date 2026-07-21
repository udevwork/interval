//
//  Settings.swift
//  interval
//

import Foundation
import Observation

@Observable
final class Settings {
    static let shared = Settings()

    /// С какого уровня CEFR брать новые слова в работу: 1 = A1 … 5 = C1.
    var startLevel: Int {
        didSet { UserDefaults.standard.set(startLevel, forKey: "startLevel") }
    }

    private init() {
        let saved = UserDefaults.standard.integer(forKey: "startLevel")
        startLevel = saved == 0 ? 1 : min(max(saved, 1), 5)
    }

    static let levelNames = ["", "A1", "A2", "B1", "B2", "C1"]

    static func name(_ level: Int) -> String {
        levelNames[min(max(level, 0), 5)]
    }

    static func hint(_ level: Int) -> String {
        switch level {
        case 1: "Самые базовые слова"
        case 2: "Простая повседневная речь"
        case 3: "Уверенный разговорный уровень"
        case 4: "Сложная лексика, статьи и фильмы"
        default: "Продвинутый уровень"
        }
    }
}
