import SwiftUI
import ServiceManagement

/// Jak często pojawiają się dymki z tekstem.
enum BubbleFrequency: String, CaseIterable, Identifiable {
    case rare, normal, often

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rare: tr("Rzadko", "Rarely")
        case .normal: tr("Czasami", "Sometimes")
        case .often: tr("Często", "Often")
        }
    }

    /// Odstęp między dymkami w sekundach.
    var interval: ClosedRange<Double> {
        switch self {
        case .rare: 900...1800
        case .normal: 240...480
        case .often: 120...240
        }
    }
}

/// Wybór pory roku: automatycznie z daty albo na sztywno (np. żeby obejrzeć dodatki).
enum SeasonMode: String, CaseIterable, Identifiable {
    case automatic, winter, spring, summer, autumn

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: tr("Automatycznie (z daty)", "Automatic (from date)")
        case .winter: Season.winter.title
        case .spring: Season.spring.title
        case .summer: Season.summer.title
        case .autumn: Season.autumn.title
        }
    }

    var season: Season? {
        switch self {
        case .automatic: nil
        case .winter: .winter
        case .spring: .spring
        case .summer: .summer
        case .autumn: .autumn
        }
    }
}

/// Ustawienia aplikacji zapisywane w `UserDefaults` (przetrwają restart).
@MainActor @Observable
final class SettingsStore {
    @ObservationIgnored private let defaults = UserDefaults.standard

    /// Mnożnik szybkości chodzenia (0,5–2).
    var walkSpeed: Double { didSet { defaults.set(walkSpeed, forKey: Keys.walkSpeed) } }
    /// Jak często smoczek zmienia zajęcie (0,3–2).
    var activity: Double { didSet { defaults.set(activity, forKey: Keys.activity) } }
    /// Rozmiar smoczka na pulpicie (0,5–2 = 50–200%).
    var petScale: Double { didSet { defaults.set(petScale, forKey: Keys.petScale) } }
    /// Po ilu minutach bezczynności użytkownika smoczek zasypia.
    var sleepAfterMinutes: Int { didSet { defaults.set(sleepAfterMinutes, forKey: Keys.sleepAfter) } }
    /// Godzina początku trybu nocnego.
    var nightStartHour: Int { didSet { defaults.set(nightStartHour, forKey: Keys.nightStart) } }
    /// Godzina końca trybu nocnego.
    var nightEndHour: Int { didSet { defaults.set(nightEndHour, forKey: Keys.nightEnd) } }
    var windowSitting: Bool { didSet { defaults.set(windowSitting, forKey: Keys.windowSitting) } }
    var cursorChasing: Bool { didSet { defaults.set(cursorChasing, forKey: Keys.cursorChasing) } }
    var bubblesEnabled: Bool { didSet { defaults.set(bubblesEnabled, forKey: Keys.bubbles) } }
    var bubbleFrequency: BubbleFrequency { didSet { defaults.set(bubbleFrequency.rawValue, forKey: Keys.bubbleFrequency) } }
    /// Czy w dymkach pojawiają się ciekawostki o świecie.
    var funFactsEnabled: Bool { didSet { defaults.set(funFactsEnabled, forKey: Keys.funFacts) } }
    var seasonalWinter: Bool { didSet { defaults.set(seasonalWinter, forKey: Keys.winter) } }
    var seasonalSpring: Bool { didSet { defaults.set(seasonalSpring, forKey: Keys.spring) } }
    var seasonalSummer: Bool { didSet { defaults.set(seasonalSummer, forKey: Keys.summer) } }
    var seasonalAutumn: Bool { didSet { defaults.set(seasonalAutumn, forKey: Keys.autumn) } }
    var seasonMode: SeasonMode { didSet { defaults.set(seasonMode.rawValue, forKey: Keys.seasonMode) } }
    /// Język interfejsu i dymków.
    var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Keys.language)
            Lang.current = language.resolved
        }
    }
    /// Przypomnienie o piciu wody i co ile minut aktywnej pracy.
    var waterReminder: Bool { didSet { defaults.set(waterReminder, forKey: Keys.waterReminder) } }
    var waterEveryMinutes: Int { didSet { defaults.set(waterEveryMinutes, forKey: Keys.waterEvery) } }
    /// Przypomnienie o przerwie od ekranu i co ile minut aktywnej pracy.
    var breakReminder: Bool { didSet { defaults.set(breakReminder, forKey: Keys.breakReminder) } }
    var breakEveryMinutes: Int { didSet { defaults.set(breakEveryMinutes, forKey: Keys.breakEvery) } }
    /// Zmęczony smoczek przy słabej baterii.
    var batteryReaction: Bool { didSet { defaults.set(batteryReaction, forKey: Keys.battery) } }
    /// Piżamka (szlafmyca) od północy do rana.
    var pajamas: Bool { didSet { defaults.set(pajamas, forKey: Keys.pajamas) } }
    /// Urodziny użytkownika: miesiąc 0 = nie ustawiono.
    var birthdayMonth: Int { didSet { defaults.set(birthdayMonth, forKey: Keys.birthdayMonth) } }
    var birthdayDay: Int { didSet { defaults.set(birthdayDay, forKey: Keys.birthdayDay) } }
    /// Tylko ciekawostki z własnego pliku (bez wbudowanych).
    var onlyCustomFacts: Bool { didSet { defaults.set(onlyCustomFacts, forKey: Keys.onlyCustomFacts) } }

    private enum Keys {
        static let walkSpeed = "walkSpeed", activity = "activity", petScale = "petScale"
        static let sleepAfter = "sleepAfterMinutes", nightStart = "nightStartHour", nightEnd = "nightEndHour"
        static let windowSitting = "windowSitting", cursorChasing = "cursorChasing"
        static let bubbles = "bubblesEnabled", bubbleFrequency = "bubbleFrequency", funFacts = "funFactsEnabled"
        static let winter = "seasonalWinter", spring = "seasonalSpring", summer = "seasonalSummer", autumn = "seasonalAutumn"
        static let seasonMode = "seasonMode", lastBedtime = "lastBedtimeEvening", language = "language"
        static let waterReminder = "waterReminder", waterEvery = "waterEveryMinutes"
        static let breakReminder = "breakReminder", breakEvery = "breakEveryMinutes"
        static let battery = "batteryReaction", pajamas = "pajamas"
        static let birthdayMonth = "birthdayMonth", birthdayDay = "birthdayDay"
        static let onlyCustomFacts = "onlyCustomFacts", lastMidnight = "lastMidnightNight"
        static let lastBirthday = "lastBirthdayGreeting"
    }

    init() {
        let d = UserDefaults.standard
        walkSpeed = d.object(forKey: Keys.walkSpeed) as? Double ?? 1.0
        activity = d.object(forKey: Keys.activity) as? Double ?? 1.0
        petScale = d.object(forKey: Keys.petScale) as? Double ?? 1.0
        sleepAfterMinutes = d.object(forKey: Keys.sleepAfter) as? Int ?? 5
        nightStartHour = d.object(forKey: Keys.nightStart) as? Int ?? 22
        nightEndHour = d.object(forKey: Keys.nightEnd) as? Int ?? 6
        windowSitting = d.object(forKey: Keys.windowSitting) as? Bool ?? false
        cursorChasing = d.object(forKey: Keys.cursorChasing) as? Bool ?? true
        bubblesEnabled = d.object(forKey: Keys.bubbles) as? Bool ?? true
        bubbleFrequency = BubbleFrequency(rawValue: d.string(forKey: Keys.bubbleFrequency) ?? "") ?? .normal
        funFactsEnabled = d.object(forKey: Keys.funFacts) as? Bool ?? true
        seasonalWinter = d.object(forKey: Keys.winter) as? Bool ?? true
        seasonalSpring = d.object(forKey: Keys.spring) as? Bool ?? true
        seasonalSummer = d.object(forKey: Keys.summer) as? Bool ?? true
        seasonalAutumn = d.object(forKey: Keys.autumn) as? Bool ?? true
        seasonMode = SeasonMode(rawValue: d.string(forKey: Keys.seasonMode) ?? "") ?? .automatic
        language = AppLanguage(rawValue: d.string(forKey: Keys.language) ?? "") ?? .automatic
        waterReminder = d.object(forKey: Keys.waterReminder) as? Bool ?? true
        waterEveryMinutes = d.object(forKey: Keys.waterEvery) as? Int ?? 60
        breakReminder = d.object(forKey: Keys.breakReminder) as? Bool ?? true
        breakEveryMinutes = d.object(forKey: Keys.breakEvery) as? Int ?? 50
        batteryReaction = d.object(forKey: Keys.battery) as? Bool ?? true
        pajamas = d.object(forKey: Keys.pajamas) as? Bool ?? true
        birthdayMonth = d.object(forKey: Keys.birthdayMonth) as? Int ?? 0
        birthdayDay = d.object(forKey: Keys.birthdayDay) as? Int ?? 1
        onlyCustomFacts = d.object(forKey: Keys.onlyCustomFacts) as? Bool ?? false
        // didSet nie działa w init — język ustawiamy ręcznie.
        Lang.current = language.resolved
    }

    /// Przywraca wartości domyślne (nie rusza autostartu).
    func resetToDefaults() {
        walkSpeed = 1; activity = 1; petScale = 1
        sleepAfterMinutes = 5; nightStartHour = 22; nightEndHour = 6
        windowSitting = false; cursorChasing = true
        bubblesEnabled = true; bubbleFrequency = .normal; funFactsEnabled = true
        seasonalWinter = true; seasonalSpring = true; seasonalSummer = true; seasonalAutumn = true
        seasonMode = .automatic
        waterReminder = true; waterEveryMinutes = 60
        breakReminder = true; breakEveryMinutes = 50
        batteryReaction = true; pajamas = true
        onlyCustomFacts = false
        // Język i urodziny zostają — to nie są „ustawienia smoczka”.
    }

    // MARK: - Pora roku i noc

    var currentSeason: Season { seasonMode.season ?? Season.of(.now) }

    func seasonalExtras(on date: Date = .now) -> SeasonalExtras {
        var extras = SeasonalExtras()
        switch seasonMode.season ?? Season.of(date) {
        case .winter: extras.winterOutfit = seasonalWinter
        case .spring: extras.flower = seasonalSpring
        case .summer: extras.sunglasses = seasonalSummer
        case .autumn: extras.leaf = seasonalAutumn
        }
        return extras
    }

    func isNight(_ date: Date = .now) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        guard nightStartHour != nightEndHour else { return false }
        if nightStartHour < nightEndHour {
            return hour >= nightStartHour && hour < nightEndHour
        }
        return hour >= nightStartHour || hour < nightEndHour
    }

    /// Klucz „wieczoru” — data dnia, w którym zaczęła się noc. Dzięki temu dymek
    /// „Może pora spać?” pojawia się najwyżej raz na wieczór, także po północy.
    func eveningKey(_ date: Date = .now) -> String {
        let calendar = Calendar.current
        var day = date
        if nightStartHour > nightEndHour, calendar.component(.hour, from: date) < nightEndHour {
            day = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        }
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    /// Ostatni wieczór, w którym pokazano dymek o spaniu (zapisywany trwale).
    var lastBedtimeEvening: String? {
        get { defaults.string(forKey: Keys.lastBedtime) }
        set { defaults.set(newValue, forKey: Keys.lastBedtime) }
    }

    // MARK: - Piżamka i urodziny

    /// Piżamkowa pora: od północy do końca trybu nocnego (albo do 6:00, gdy noc nie przechodzi przez północ).
    func isPajamaTime(_ date: Date = .now) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        let end = nightStartHour > nightEndHour ? nightEndHour : 6
        return hour < end
    }

    /// Klucz nocy dla dymka o piżamce (raz na noc).
    func midnightKey(_ date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    var lastMidnightNight: String? {
        get { defaults.string(forKey: Keys.lastMidnight) }
        set { defaults.set(newValue, forKey: Keys.lastMidnight) }
    }

    /// Czy dziś są urodziny użytkownika (29 lutego obchodzimy 28 lutego w latach nieprzestępnych).
    func isBirthday(_ date: Date = .now) -> Bool {
        guard (1...12).contains(birthdayMonth) else { return false }
        let calendar = Calendar.current
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        if birthdayMonth == 2, birthdayDay == 29, let year = c.year,
           calendar.range(of: .day, in: .month, for: calendar.date(from: DateComponents(year: year, month: 2))!)?.count == 28 {
            return c.month == 2 && c.day == 28
        }
        return c.month == birthdayMonth && c.day == birthdayDay
    }

    /// Rok, w którym smoczek już złożył życzenia (raz na urodziny).
    var lastBirthdayGreeting: Int {
        get { defaults.integer(forKey: Keys.lastBirthday) }
        set { defaults.set(newValue, forKey: Keys.lastBirthday) }
    }

    // MARK: - Autostart

    var launchAtLoginEnabled: Bool { SMAppService.mainApp.status == .enabled }

    func setLaunchAtLogin(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
