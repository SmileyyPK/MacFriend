import SwiftUI
import AppKit

// MARK: - Kolor

/// Kolor zapisywany w JSON jako składowe sRGB (0…1).
struct RGBA: Codable, Hashable, Sendable {
    var r: Double
    var g: Double
    var b: Double
    var a: Double = 1

    init(r: Double, g: Double, b: Double, a: Double = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    init(hex: UInt32) {
        r = Double((hex >> 16) & 0xFF) / 255
        g = Double((hex >> 8) & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
        a = 1
    }

    init(hue: Double, saturation: Double, brightness: Double) {
        var h = hue.truncatingRemainder(dividingBy: 1)
        if h < 0 { h += 1 }
        let ns = NSColor(hue: h, saturation: saturation, brightness: brightness, alpha: 1)
            .usingColorSpace(.sRGB) ?? .gray
        self.init(r: Double(ns.redComponent), g: Double(ns.greenComponent), b: Double(ns.blueComponent))
    }

    init(_ color: Color) {
        let ns = NSColor(color).usingColorSpace(.sRGB) ?? .black
        self.init(r: Double(ns.redComponent), g: Double(ns.greenComponent),
                  b: Double(ns.blueComponent), a: Double(ns.alphaComponent))
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }

    /// Rozjaśnia (wartości dodatnie) albo przyciemnia (ujemne).
    func shaded(_ amount: Double) -> RGBA {
        amount >= 0 ? mixed(with: .white, amount) : mixed(with: .black, -amount)
    }

    func mixed(with other: RGBA, _ t: Double) -> RGBA {
        RGBA(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t, a: a)
    }

    func clamped() -> RGBA {
        func c(_ x: Double) -> Double { x.isFinite ? min(max(x, 0), 1) : 0.5 }
        return RGBA(r: c(r), g: c(g), b: c(b), a: c(a))
    }

    static let white = RGBA(r: 1, g: 1, b: 1)
    static let black = RGBA(r: 0, g: 0, b: 0)
}

// MARK: - Warianty części

enum HornStyle: String, Codable, CaseIterable, Identifiable {
    case none, short, curled, unicorn
    var id: String { rawValue }
    var title: String {
        switch self {
        case .none: tr("Brak", "None")
        case .short: tr("Krótkie", "Short")
        case .curled: tr("Zakręcone", "Curled")
        case .unicorn: tr("Jednorożec", "Unicorn")
        }
    }
}

enum TailTip: String, Codable, CaseIterable, Identifiable {
    case flame, heart, ball, arrow
    var id: String { rawValue }
    var title: String {
        switch self {
        case .flame: tr("Płomyk", "Flame")
        case .heart: tr("Serduszko", "Heart")
        case .ball: tr("Kulka", "Ball")
        case .arrow: tr("Grot", "Arrow")
        }
    }
}

// MARK: - Wygląd

/// Pełny opis wyglądu smoczka. Jedna struktura, zapisywana jako JSON
/// w `~/Library/Application Support/Iskra/` i wymieniana przez eksport/import.
/// Domyślne wartości = smoczek „Spark”.
struct DragonAppearance: Codable, Equatable {
    var name: String = "Spark"

    // Kolory
    var bodyColor = RGBA(hex: 0xF4A259)
    var bellyColor = RGBA(hex: 0xFCE8C8)
    var wingColor = RGBA(hex: 0xF9B58C)
    var hornColor = RGBA(hex: 0xFFF4DC)
    var eyeColor = RGBA(hex: 0x3A2316)
    var flameColor = RGBA(hex: 0xFF7A2F)

    // Kształt (mnożniki; 1 = wartość domyślna)
    var size: Double = 1
    var plumpness: Double = 1
    var headSize: Double = 1
    var eyeSize: Double = 1
    var wingSize: Double = 1
    var tailLength: Double = 1

    // Różki i ogon
    var hornStyle: HornStyle = .short
    var hornLength: Double = 1
    var tailTip: TailTip = .flame

    // Detale
    var blush = true
    var freckles = true
    var bellyStripes = true
    var fangs = false

    // Dodatki
    var scarf = false
    var scarfColor = RGBA(hex: 0x4F8FD9)
    var hat = false
    var hatColor = RGBA(hex: 0x6DBF7A)
    var bow = false
    var bowColor = RGBA(hex: 0xFF7FB0)
    var glasses = false
    var glassesColor = RGBA(hex: 0x3B3B46)
    var crown = false
    var crownColor = RGBA(hex: 0xF5C542)

    // Dozwolone zakresy suwaków (używane też do „oczyszczania” importowanych plików).
    static let sizeRange: ClosedRange<Double> = 0.7...1.3
    static let plumpnessRange: ClosedRange<Double> = 0.8...1.3
    static let headSizeRange: ClosedRange<Double> = 0.85...1.2
    static let eyeSizeRange: ClosedRange<Double> = 0.7...1.4
    static let wingSizeRange: ClosedRange<Double> = 0.6...1.5
    static let tailLengthRange: ClosedRange<Double> = 0.6...1.5
    static let hornLengthRange: ClosedRange<Double> = 0.6...1.6

    /// Zwraca kopię z wartościami w bezpiecznych zakresach (np. po imporcie z pliku).
    func sanitized() -> DragonAppearance {
        func clamp(_ x: Double, _ range: ClosedRange<Double>) -> Double {
            x.isFinite ? min(max(x, range.lowerBound), range.upperBound) : 1
        }
        var a = self
        a.name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        if a.name.isEmpty { a.name = "Dragon" }
        a.size = clamp(size, Self.sizeRange)
        a.plumpness = clamp(plumpness, Self.plumpnessRange)
        a.headSize = clamp(headSize, Self.headSizeRange)
        a.eyeSize = clamp(eyeSize, Self.eyeSizeRange)
        a.wingSize = clamp(wingSize, Self.wingSizeRange)
        a.tailLength = clamp(tailLength, Self.tailLengthRange)
        a.hornLength = clamp(hornLength, Self.hornLengthRange)
        a.bodyColor = bodyColor.clamped(); a.bellyColor = bellyColor.clamped()
        a.wingColor = wingColor.clamped(); a.hornColor = hornColor.clamped()
        a.eyeColor = eyeColor.clamped(); a.flameColor = flameColor.clamped()
        a.scarfColor = scarfColor.clamped(); a.hatColor = hatColor.clamped()
        a.bowColor = bowColor.clamped(); a.glassesColor = glassesColor.clamped()
        a.crownColor = crownColor.clamped()
        return a
    }
}

// MARK: - Odporny odczyt

extension DragonAppearance {
    /// Brakujące pola (np. w pliku ze starszej wersji) dostają wartości domyślne.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            ((try? c.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
        }
        var a = DragonAppearance()
        a.name = v(.name, a.name)
        a.bodyColor = v(.bodyColor, a.bodyColor)
        a.bellyColor = v(.bellyColor, a.bellyColor)
        a.wingColor = v(.wingColor, a.wingColor)
        a.hornColor = v(.hornColor, a.hornColor)
        a.eyeColor = v(.eyeColor, a.eyeColor)
        a.flameColor = v(.flameColor, a.flameColor)
        a.size = v(.size, a.size)
        a.plumpness = v(.plumpness, a.plumpness)
        a.headSize = v(.headSize, a.headSize)
        a.eyeSize = v(.eyeSize, a.eyeSize)
        a.wingSize = v(.wingSize, a.wingSize)
        a.tailLength = v(.tailLength, a.tailLength)
        a.hornStyle = v(.hornStyle, a.hornStyle)
        a.hornLength = v(.hornLength, a.hornLength)
        a.tailTip = v(.tailTip, a.tailTip)
        a.blush = v(.blush, a.blush)
        a.freckles = v(.freckles, a.freckles)
        a.bellyStripes = v(.bellyStripes, a.bellyStripes)
        a.fangs = v(.fangs, a.fangs)
        a.scarf = v(.scarf, a.scarf)
        a.scarfColor = v(.scarfColor, a.scarfColor)
        a.hat = v(.hat, a.hat)
        a.hatColor = v(.hatColor, a.hatColor)
        a.bow = v(.bow, a.bow)
        a.bowColor = v(.bowColor, a.bowColor)
        a.glasses = v(.glasses, a.glasses)
        a.glassesColor = v(.glassesColor, a.glassesColor)
        a.crown = v(.crown, a.crown)
        a.crownColor = v(.crownColor, a.crownColor)
        self = a
    }
}

// MARK: - Presety

extension DragonAppearance {
    /// Iskra — bursztynowy smoczek-niemowlak (domyślny).
    static let spark = DragonAppearance()

    /// Mint — miętowy, z okrągłymi różkami i błękitnym płomykiem.
    static let mint: DragonAppearance = {
        var a = DragonAppearance()
        a.name = "Mint"
        a.bodyColor = RGBA(hex: 0x8ED8B5)
        a.bellyColor = RGBA(hex: 0xEAFBF2)
        a.wingColor = RGBA(hex: 0xBDEBD6)
        a.hornColor = RGBA(hex: 0xFFFBEA)
        a.eyeColor = RGBA(hex: 0x23413A)
        a.flameColor = RGBA(hex: 0x5EC4F0)
        a.hornStyle = .short
        a.hornLength = 0.65
        a.plumpness = 1.12
        a.freckles = false
        return a
    }()

    /// Berry — fioletowa, z serduszkiem na ogonie i kokardką.
    static let berry: DragonAppearance = {
        var a = DragonAppearance()
        a.name = "Berry"
        a.bodyColor = RGBA(hex: 0x9F86D6)
        a.bellyColor = RGBA(hex: 0xF0E8FF)
        a.wingColor = RGBA(hex: 0xC9B6F0)
        a.hornColor = RGBA(hex: 0xFFF0F6)
        a.eyeColor = RGBA(hex: 0x2A1D3C)
        a.flameColor = RGBA(hex: 0xFF6FA8)
        a.tailTip = .heart
        a.hornLength = 0.9
        a.eyeSize = 1.12
        a.bow = true
        a.bowColor = RGBA(hex: 0xFF8DBF)
        return a
    }()

    /// Ash — szary, z zakręconymi różkami, grotem na ogonie i szalikiem.
    static let ash: DragonAppearance = {
        var a = DragonAppearance()
        a.name = "Ash"
        a.bodyColor = RGBA(hex: 0x9EA3AB)
        a.bellyColor = RGBA(hex: 0xE7E9EC)
        a.wingColor = RGBA(hex: 0xC5C9CF)
        a.hornColor = RGBA(hex: 0xEFE6D2)
        a.eyeColor = RGBA(hex: 0x1F2329)
        a.flameColor = RGBA(hex: 0xFFB13B)
        a.hornStyle = .curled
        a.tailTip = .arrow
        a.headSize = 0.95
        a.plumpness = 0.95
        a.freckles = false
        a.fangs = true
        a.scarf = true
        a.scarfColor = RGBA(hex: 0x5B7DB1)
        return a
    }()

    static let builtInPresets: [DragonAppearance] = [.spark, .mint, .berry, .ash]
}

// MARK: - Losowanie

extension DragonAppearance {
    /// Losuje ładną, spójną kolorystycznie kombinację. Imię zostaje bez zmian.
    static func random(keepingName name: String) -> DragonAppearance {
        var a = DragonAppearance()
        a.name = name

        let hue = Double.random(in: 0..<1)
        let saturation = Double.random(in: 0.35...0.6)
        let brightness = Double.random(in: 0.78...0.95)
        a.bodyColor = RGBA(hue: hue, saturation: saturation, brightness: brightness)
        a.bellyColor = RGBA(hue: hue + 0.03, saturation: Double.random(in: 0.08...0.18), brightness: 0.99)
        a.wingColor = RGBA(hue: hue + Double.random(in: -0.07...0.07),
                           saturation: saturation * 0.7, brightness: min(1, brightness + 0.06))
        a.hornColor = [RGBA(hex: 0xFFF4DC), RGBA(hex: 0xFFFBEA), RGBA(hex: 0xFFEFF4), RGBA(hex: 0xF6E7C1)].randomElement()!
        a.eyeColor = [RGBA(hex: 0x3A2316), RGBA(hex: 0x1F2A44), RGBA(hex: 0x2A1D3C), RGBA(hex: 0x1F2329)].randomElement()!
        a.flameColor = [RGBA(hex: 0xFF7A2F), RGBA(hex: 0xFF6FA8), RGBA(hex: 0x5EC4F0),
                        RGBA(hex: 0xB07CFF), RGBA(hex: 0xFFC93C)].randomElement()!

        a.plumpness = Double.random(in: 0.9...1.2)
        a.headSize = Double.random(in: 0.92...1.12)
        a.eyeSize = Double.random(in: 0.9...1.25)
        a.wingSize = Double.random(in: 0.8...1.3)
        a.tailLength = Double.random(in: 0.8...1.3)
        a.hornLength = Double.random(in: 0.7...1.3)

        let horns: [(HornStyle, Double)] = [(.short, 45), (.curled, 25), (.unicorn, 15), (.none, 15)]
        a.hornStyle = weightedRandom(horns)
        a.tailTip = TailTip.allCases.randomElement()!

        a.blush = Double.random(in: 0...1) < 0.85
        a.freckles = Bool.random()
        a.bellyStripes = Double.random(in: 0...1) < 0.7
        a.fangs = Double.random(in: 0...1) < 0.25

        // Najwyżej jeden dodatek, w kolorze dopełniającym.
        let accent = RGBA(hue: hue + 0.5, saturation: 0.55, brightness: 0.85)
        switch Int.random(in: 0..<9) {
        case 0: a.scarf = true; a.scarfColor = accent
        case 1: a.hat = true; a.hatColor = accent
        case 2: a.bow = true; a.bowColor = accent
        case 3: a.glasses = true
        case 4: a.crown = true
        default: break
        }
        return a
    }

    private static func weightedRandom<T>(_ items: [(T, Double)]) -> T {
        let total = items.reduce(0) { $0 + $1.1 }
        var roll = Double.random(in: 0..<total)
        for (item, weight) in items {
            if roll < weight { return item }
            roll -= weight
        }
        return items[items.count - 1].0
    }
}

// MARK: - Dawne imiona

extension DragonAppearance {
    /// Polskie imiona wbudowanych smoczków sprzed wersji 1.8.0 i ich angielskie odpowiedniki.
    static let legacyNames = ["Iskra": "Spark", "Mięta": "Mint", "Jagódka": "Berry", "Popiołek": "Ash"]

    /// Kopia z angielskim imieniem, gdy zapisany smoczek nosi jeszcze dawne imię wbudowanego presetu.
    func withEnglishName() -> DragonAppearance {
        guard let english = Self.legacyNames[name] else { return self }
        var a = self
        a.name = english
        return a
    }
}
