import Foundation

/// Pora roku wyznaczana z daty (półkula północna, miesiące meteorologiczne).
enum Season: String, CaseIterable, Identifiable, Codable {
    case winter, spring, summer, autumn

    var id: String { rawValue }

    static func of(_ date: Date, calendar: Calendar = .current) -> Season {
        switch calendar.component(.month, from: date) {
        case 12, 1, 2: return .winter
        case 3, 4, 5: return .spring
        case 6, 7, 8: return .summer
        default: return .autumn
        }
    }

    var title: String {
        switch self {
        case .winter: tr("Zima", "Winter")
        case .spring: tr("Wiosna", "Spring")
        case .summer: tr("Lato", "Summer")
        case .autumn: tr("Jesień", "Autumn")
        }
    }
}

/// Dodatki sezonowe nakładane na smoczka niezależnie od edytora wyglądu.
struct SeasonalExtras: Equatable {
    /// Zima: szalik i czapka z pomponem (oraz czasem płatki śniegu).
    var winterOutfit = false
    /// Wiosna: kwiatek przy różku.
    var flower = false
    /// Lato: okularki przeciwsłoneczne.
    var sunglasses = false
    /// Jesień: listek na głowie.
    var leaf = false
    /// Od północy do rana: szlafmyca w paski (piżamka).
    var nightcap = false
    /// Urodziny użytkownika: czapeczka imprezowa.
    var partyHat = false

    /// Dodatki sezonowe razem z dodatkami od zdarzeń (piżamka, urodziny).
    func merged(_ other: SeasonalExtras) -> SeasonalExtras {
        var e = self
        e.nightcap = e.nightcap || other.nightcap
        e.partyHat = e.partyHat || other.partyHat
        return e
    }

    static let none = SeasonalExtras()
}
