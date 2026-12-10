import Foundation

/// Język interfejsu i dymków wybrany w Ustawieniach.
enum AppLanguage: String, CaseIterable, Identifiable {
    case automatic, polish, english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: tr("Jak w systemie", "Same as system")
        case .polish: "Polski"
        case .english: "English"
        }
    }

    /// Język po rozstrzygnięciu „jak w systemie”.
    var resolved: Lang {
        switch self {
        case .polish: .pl
        case .english: .en
        case .automatic: Lang.system
        }
    }
}

/// Język, w którym aplikacja właśnie mówi.
enum Lang {
    case pl, en

    /// Ustawiane przez `SettingsStore` przy starcie i przy każdej zmianie języka.
    nonisolated(unsafe) static var current: Lang = .system

    /// Polski, gdy jest na liście języków systemu albo region to Polska; w pozostałych przypadkach angielski.
    static var system: Lang {
        let polish = Locale.preferredLanguages.contains { $0.lowercased().hasPrefix("pl") }
            || Locale.current.region?.identifier == "PL"
        return polish ? .pl : .en
    }
}

/// Tekst w bieżącym języku: `tr("Zapisz", "Save")`.
func tr(_ pl: String, _ en: String) -> String {
    Lang.current == .en ? en : pl
}
