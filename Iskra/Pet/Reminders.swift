import Foundation

/// Licznik jednego przypomnienia (woda albo przerwa). Liczy tylko czas, gdy użytkownik
/// faktycznie pracuje; dłuższa nieobecność (≥ 5 min) to już przerwa, więc licznik przerwy zeruje.
struct ReminderClock {
    /// Ile sekund aktywnej pracy upłynęło od ostatniego przypomnienia.
    private(set) var activeSeconds: Double = 0
    /// Czy po długiej nieobecności licznik ma się zerować (przerwa: tak, woda: nie).
    let resetsAfterAway: Bool

    static let awayThreshold: Double = 5 * 60
    static let activeThreshold: Double = 60

    init(resetsAfterAway: Bool) {
        self.resetsAfterAway = resetsAfterAway
    }

    /// Dolicza `seconds`, jeśli użytkownik był aktywny w ostatniej minucie.
    mutating func tick(seconds: Double, userIdle: Double) {
        if resetsAfterAway && userIdle >= Self.awayThreshold {
            activeSeconds = 0
        } else if userIdle < Self.activeThreshold {
            activeSeconds += seconds
        }
    }

    func isDue(everyMinutes: Int) -> Bool {
        activeSeconds >= Double(max(1, everyMinutes)) * 60
    }

    mutating func reset() { activeSeconds = 0 }
}

/// Teksty przypomnień i reakcji na zdarzenia (losowane, żeby się nie nudziły).
enum PetLines {
    static var water: String {
        [tr("💧 Pora na łyk wody!", "💧 Time for a sip of water!"),
         tr("💧 Napijesz się wody?\nJa już wypiłem.", "💧 How about some water?\nI just had mine."),
         tr("💧 Szklanka wody dobrze ci zrobi.", "💧 A glass of water will do you good.")].randomElement()!
    }

    static var screenBreak: String {
        [tr("👀 Przerwa od ekranu!\nPopatrz w dal przez 20 sekund.", "👀 Screen break!\nLook into the distance for 20 seconds."),
         tr("🌿 Wstań na chwilę i się przeciągnij.", "🌿 Get up for a moment and stretch."),
         tr("👀 Daj oczom odpocząć.\nZamknij je na kilka sekund.", "👀 Give your eyes a rest.\nClose them for a few seconds.")].randomElement()!
    }

    static var lowBattery: String {
        tr("🔋 Bateria mi siada…\nPodłączysz ładowarkę?", "🔋 My battery is running low…\nCould you plug in the charger?")
    }

    static var charged: String {
        tr("⚡ Dziękuję! Od razu lepiej.", "⚡ Thank you! Much better.")
    }

    static var midnight: String {
        tr("🌙 Północ! Zakładam piżamkę.", "🌙 Midnight! Time for my pyjamas.")
    }

    static var lateNight: String {
        tr("🌙 Już po północy, mam piżamkę.\nTy też niedługo idź spać.", "🌙 It's past midnight, I'm in my pyjamas.\nYou should get some sleep soon, too.")
    }

    static var birthday: String {
        tr("🎂 Wszystkiego najlepszego!\nDziś Twoje urodziny!", "🎂 Happy birthday!\nToday is your day!")
    }
}
