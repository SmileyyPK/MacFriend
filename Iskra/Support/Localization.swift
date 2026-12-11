import Foundation

/// Język interfejsu i dymków wybrany w Ustawieniach.
/// Angielski jest językiem domyślnym (także dla starszych ustawień „jak w systemie”);
/// polski włącza się ręcznie w Ustawieniach. Języka systemu nie wykrywamy.
enum AppLanguage: String, CaseIterable, Identifiable {
    case english, polish

    static let `default`: AppLanguage = .english

    var id: String { rawValue }

    /// Nazwa języka zawsze w nim samym, żeby każdy znalazł swój.
    var title: String {
        switch self {
        case .english: "English"
        case .polish: "Polski"
        }
    }

    var resolved: Lang {
        switch self {
        case .english: .en
        case .polish: .pl
        }
    }

    /// Wartość zapisana w ustawieniach; brak, nieznana albo stara „automatic” → angielski.
    init(stored: String?) {
        self = AppLanguage(rawValue: stored ?? "") ?? .default
    }
}

/// Język, w którym aplikacja właśnie mówi.
enum Lang {
    case pl, en

    /// Ustawiane przez `SettingsStore` przy starcie i przy każdej zmianie języka.
    nonisolated(unsafe) static var current: Lang = .en
}

/// Tekst w bieżącym języku: `tr("Zapisz", "Save")` – polski, potem angielski.
func tr(_ pl: String, _ en: String) -> String {
    Lang.current == .en ? en : pl
}
