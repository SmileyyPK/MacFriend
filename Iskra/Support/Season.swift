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
        case .winter: "Zima"
        case .spring: "Wiosna"
        case .summer: "Lato"
        case .autumn: "Jesień"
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

    static let none = SeasonalExtras()
}
