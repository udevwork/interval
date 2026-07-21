//
//  LegalView.swift
//  interval
//

import SwiftUI
import WebKit

enum LegalDoc: String, Identifiable {
    case privacy, terms

    var id: String { rawValue }

    var file: String {
        switch self {
        case .privacy: "privacy"
        case .terms: "terms"
        }
    }

    var title: String {
        switch self {
        case .privacy: "Конфиденциальность"
        case .terms: "Условия использования"
        }
    }

    /// Публичная копия для App Store Connect и для случая, если файл в бандле
    /// вдруг не найдётся.
    var webURL: URL {
        URL(string: "https://udevwork.github.io/interval/\(file).html")!
    }
}

struct LegalView: View {
    let doc: LegalDoc
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            LegalWebView(doc: doc)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(doc.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Готово") { dismiss() }
                    }
                }
        }
    }
}

/// Документы лежат в бандле, поэтому открываются мгновенно и без интернета —
/// приложение в остальном полностью офлайновое.
private struct LegalWebView: UIViewRepresentable {
    let doc: LegalDoc

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.isOpaque = false
        view.backgroundColor = .systemBackground

        // Отдаём разметку строкой, а не через loadFileURL: WebKit отказывается
        // выдавать доступ на чтение каталога бандла, и страница остаётся пустой.
        // Документы самодостаточны — стили внутри, внешних файлов нет.
        if let url = Bundle.main.url(forResource: doc.file, withExtension: "html"),
           let html = try? String(contentsOf: url, encoding: .utf8) {
            view.loadHTMLString(html, baseURL: nil)
        } else {
            view.load(URLRequest(url: doc.webURL))
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}
