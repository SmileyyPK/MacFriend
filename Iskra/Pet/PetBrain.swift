import SwiftUI

/// Stany zachowania smoczka.
enum PetState: String, CaseIterable {
    case idle, walking, sitting, sittingOnWindow, chasingCursor
    case sleepy, sleeping, held, falling, celebrating, petted
}

/// Maszyna stanów: decyzje, timery, nastrój, dymki i efekty.
/// Wszystkie timery to zadania „śpiące” (`Task.sleep`) — w spoczynku nie zużywają procesora.
@MainActor @Observable
final class PetBrain {
    // MARK: Stan obserwowany przez widok

    private(set) var state: PetState = .idle
    var facingLeft = false
    var walkPhase: Double = 0
    var isStepping = false
    var airborne = false
    var perched = false
    private(set) var isYawning = false
    private(set) var bubble: String?
    /// Przesunięcie dymka w poziomie, żeby przy krawędzi ekranu nie wychodził poza niego.
    var bubbleOffset: CGFloat = 0
    var dragonSize: CGFloat = 100
    var windowSize = CGSize(width: 200, height: 180)
    let particles = ParticleEmitter()
    /// Dodatki od zdarzeń: piżamka po północy, czapeczka w urodziny.
    private(set) var eventExtras = SeasonalExtras.none
    /// Słaba bateria — smoczek jest zmęczony (zachowuje się jak w nocy).
    private(set) var isTired = false

    // MARK: Zależności

    @ObservationIgnored weak var mover: PetWindowController?
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let appearance: AppearanceStore
    @ObservationIgnored private let funFacts = FunFacts()

    // MARK: Zadania i timery

    @ObservationIgnored private var stateTask: Task<Void, Never>?
    @ObservationIgnored private var bubbleLoop: Task<Void, Never>?
    @ObservationIgnored private var bubbleHide: Task<Void, Never>?
    @ObservationIgnored private var yawnTask: Task<Void, Never>?
    @ObservationIgnored private var idleTimer: Timer?
    @ObservationIgnored private(set) var isRunning = false
    @ObservationIgnored private var lastPetting = Date.distantPast
    @ObservationIgnored private var lastChaseEnd = Date.distantPast
    @ObservationIgnored private var waterClock = ReminderClock(resetsAfterAway: false)
    @ObservationIgnored private var breakClock = ReminderClock(resetsAfterAway: true)
    /// Przypomnienie, z którym smoczek właśnie idzie do kursora.
    @ObservationIgnored private var pendingReminder: String?
    @ObservationIgnored private var lastBatteryCheck = Date.distantPast

    private static let restingStates: Set<PetState> = [.idle, .sleepy, .sitting, .sittingOnWindow]

    init(settings: SettingsStore, appearance: AppearanceStore) {
        self.settings = settings
        self.appearance = appearance
    }

    /// Systemowe „Ogranicz ruch”.
    private var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    // MARK: - Poza dla widoku

    var pose: DragonPose {
        var p = DragonPose()
        p.facingLeft = facingLeft
        p.walkPhase = walkPhase
        p.airborne = airborne
        switch state {
        case .walking, .chasingCursor: p.walking = isStepping
        case .sitting: p.sitting = true
        case .sittingOnWindow: p.sitting = !airborne
        case .sleepy: p.mood = .sleepy
        case .sleeping: p.mood = .sleeping; p.sitting = !airborne
        case .held: p.held = true; p.mood = .surprised
        case .falling: p.mood = airborne ? .surprised : .normal
        case .celebrating: p.mood = .happy
        case .petted: p.mood = .happy; p.sitting = perched
        case .idle: break
        }
        if isYawning && state != .sleeping { p.mood = .yawning }
        if p.airborne { p.walking = false; p.sitting = false }
        return p
    }

    // MARK: - Cykl życia

    func start() {
        guard !isRunning else { return }
        isRunning = true
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.idleTick() }
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        idleTimer = timer
        startBubbleLoop()
        rest()
    }

    func stop() {
        isRunning = false
        stateTask?.cancel()
        bubbleLoop?.cancel()
        bubbleHide?.cancel()
        yawnTask?.cancel()
        idleTimer?.invalidate()
        idleTimer = nil
        bubble = nil
        isYawning = false
        airborne = false
        isStepping = false
        mover?.stopMotion()
        state = .idle
    }

    // MARK: - Przejścia

    /// Powrót do spokojnego stanu odpowiedniego do miejsca i pory dnia.
    func rest() {
        guard isRunning else { return }
        if mover?.isPerched == true {
            enter(.sittingOnWindow)
        } else {
            enter(isSleepyTime ? .sleepy : .idle)
        }
    }

    /// Noc albo słaba bateria: smoczek częściej ziewa i siada.
    private var isSleepyTime: Bool { settings.isNight() || isTired }

    private func enter(_ new: PetState) {
        stateTask?.cancel()
        stateTask = nil
        if new != .walking { pendingReminder = nil }
        state = new

        switch new {
        case .idle, .sleepy:
            mover?.stopMotion()
            schedule(after: restDuration()) { $0.decide() }
        case .walking:
            startWalking()
        case .sitting:
            mover?.stopMotion()
            schedule(after: Double.random(in: 6...14) / activity) { brain in
                if brain.isSleepyTime || Double.random(in: 0...1) < 0.3 { brain.yawn() }
                brain.rest()
            }
        case .sittingOnWindow:
            mover?.stopMotion()
            schedule(after: Double.random(in: 15...40)) { $0.hopDown() }
        case .chasingCursor:
            mover?.startChase(speed: walkSpeed * 2.6)
            schedule(after: 10) { $0.tiredOfChasing() }
        case .sleeping, .held:
            mover?.stopMotion()
        case .falling:
            break
        case .celebrating:
            mover?.stopMotion()
            celebrate()
        case .petted:
            mover?.stopMotion()
            purr()
        }
    }

    private func schedule(after seconds: Double, _ action: @escaping @MainActor (PetBrain) -> Void) {
        stateTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
    }

    private var activity: Double { max(0.3, settings.activity) }

    private func restDuration() -> Double {
        Double.random(in: 2...5) / activity * (reduceMotion ? 1.6 : 1)
    }

    private var walkSpeed: CGFloat {
        42 * CGFloat(settings.walkSpeed) * (dragonSize / 100).squareRoot() * (reduceMotion ? 0.7 : 1) * (isTired ? 0.7 : 1)
    }

    // MARK: - Decyzje (przejścia losowe z wagami)

    private enum Choice { case walk, sit, window, yawn, look }

    private func decide() {
        guard isRunning else { return }
        if mover?.followCursorScreenIfNeeded() == true {
            schedule(after: 2) { $0.rest() }
            return
        }
        let night = isSleepyTime
        var options: [(Choice, Double)] = night
            ? [(.walk, 30), (.sit, 35), (.window, 5), (.yawn, 20), (.look, 10)]
            : [(.walk, 65), (.sit, 15), (.window, 8), (.yawn, 5), (.look, 7)]
        if !settings.windowSitting { options.removeAll { $0.0 == .window } }
        if reduceMotion { options = options.map { $0.0 == .walk ? ($0.0, $0.1 * 0.4) : $0 } }

        switch weightedPick(options) {
        case .walk:
            enter(.walking)
        case .sit:
            enter(.sitting)
        case .window:
            if !jumpOntoWindow() { enter(.sitting) }
        case .yawn:
            yawn()
            schedule(after: 3) { $0.rest() }
        case .look:
            facingLeft.toggle()
            if Double.random(in: 0...1) < 0.3 { happyPuff() }
            schedule(after: 3) { $0.rest() }
        }
    }

    private func weightedPick<T>(_ items: [(T, Double)]) -> T {
        let total = items.reduce(0) { $0 + $1.1 }
        var roll = Double.random(in: 0..<max(total, 0.001))
        for (item, weight) in items {
            if roll < weight { return item }
            roll -= weight
        }
        return items[items.count - 1].0
    }

    // MARK: - Chodzenie

    private func startWalking() {
        guard let mover else { return }
        let target = mover.randomWalkTarget()
        mover.walk(to: target, speed: walkSpeed)
    }

    func didArrive() {
        guard state == .walking else { return }
        isStepping = false
        if let reminder = pendingReminder {
            pendingReminder = nil
            showReminder(reminder)
            return
        }
        if Double.random(in: 0...1) < 0.15 { enter(.sitting) } else { rest() }
    }

    // MARK: - Okna

    private func jumpOntoWindow() -> Bool {
        guard let mover, let perch = mover.choosePerch() else { return false }
        stateTask?.cancel()
        state = .sittingOnWindow
        airborne = true
        mover.jump(to: perch)
        return true
    }

    private func hopDown() {
        guard state == .sittingOnWindow, let mover, mover.isPerched else {
            rest()
            return
        }
        enter(.falling)
        airborne = true
        mover.hopOff()
    }

    func perchLost() {
        guard state != .held else { return }
        enter(.falling)
        airborne = true
        mover?.fall(velocity: .zero)
    }

    // MARK: - Lądowanie

    func didBounce(impact: CGFloat) {
        squashBounce(strength: min(1, impact / 1200))
    }

    func didLand(onPerch: Bool, impact: CGFloat) {
        airborne = false
        squashBounce(strength: min(1, impact / 900))
        guard isRunning else { return }
        if onPerch { enter(.sittingOnWindow) } else { rest() }
    }

    /// Przysiad przy lądowaniu i sprężyste wyprostowanie (animacja marionetki).
    private func squashBounce(strength: CGFloat) {
        guard strength > 0.05 else { return }
        mover?.playLanding(strength: strength)
    }

    // MARK: - Mysz

    func clicked() {
        guard isRunning else { return }
        if state == .sleeping {
            wakeUp()
            return
        }
        if Self.restingStates.contains(state), let mover {
            facingLeft = NSEvent.mouseLocation.x < mover.foot.x
        }
    }

    func doubleClicked() {
        // W locie (skok, spadanie) nie przerywamy ruchu — smoczek nie może zawisnąć w powietrzu.
        guard isRunning, state != .held, !airborne else { return }
        isYawning = false
        enter(.celebrating)
    }

    func dragBegan() {
        pendingReminder = nil
        isYawning = false
        airborne = false
        enter(.held)
    }

    func dragEnded(velocity: CGVector) {
        enter(.falling)
        airborne = true
        mover?.fall(velocity: velocity)
    }

    func summoned() {
        particles.puff(at: CGPoint(x: 50, y: 60))
        enter(.falling)
        airborne = true
        mover?.fall(velocity: .zero)
    }

    // MARK: - Głaskanie

    func pettingDetected() {
        guard isRunning, !airborne else { return }
        lastPetting = .now
        switch state {
        case .sleeping:
            particles.hearts(at: heartOrigin)
        case .idle, .sleepy, .sitting, .sittingOnWindow, .walking:
            enter(.petted)
        default:
            break
        }
    }

    /// Mruczenie z serduszkami, dopóki trwa głaskanie.
    private func purr() {
        if settings.bubblesEnabled { say(tr("Mrrr…", "Purrr…")) }
        stateTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let brain = self else { return }
                if Date.now.timeIntervalSince(brain.lastPetting) > 1.4 { break }
                brain.particles.hearts(at: brain.heartOrigin)
                try? await Task.sleep(for: .milliseconds(450))
            }
            guard !Task.isCancelled, let brain = self else { return }
            brain.happyPuff()
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            brain.rest()
        }
    }

    // MARK: - Gonienie kursora

    func cursorWiggled() {
        guard isRunning, settings.cursorChasing, !reduceMotion, pendingReminder == nil,
              mover?.isPerched == false,
              [.idle, .sleepy, .walking, .sitting].contains(state),
              Date.now.timeIntervalSince(lastChaseEnd) > 15 else { return }
        enter(.chasingCursor)
    }

    private func tiredOfChasing() {
        lastChaseEnd = .now
        mover?.stopMotion()
        if settings.bubblesEnabled { say(tr("Uff… muszę odpocząć", "Phew… I need a rest")) }
        enter(.sitting)
    }

    func chaseLostCursor() {
        guard state == .chasingCursor else { return }
        lastChaseEnd = .now
        rest()
    }

    // MARK: - Radość

    private func celebrate() {
        let jumps = reduceMotion ? 0 : 2
        stateTask = Task { [weak self] in
            guard let self else { return }
            self.happyPuff()
            for _ in 0..<jumps {
                self.mover?.playHop()
                try? await Task.sleep(for: .milliseconds(380))
                if Task.isCancelled { return }
                self.squashBounce(strength: 0.6)
                self.particles.sparks(around: self.headCenter, count: 3)
                try? await Task.sleep(for: .milliseconds(220))
            }
            try? await Task.sleep(for: .milliseconds(jumps == 0 ? 1200 : 500))
            if Task.isCancelled { return }
            self.rest()
        }
    }

    /// Szczęśliwy smoczek: kółeczka dymu i iskierki.
    func happyPuff() {
        particles.smoke(from: nostril, toLeft: facingLeft)
        particles.sparks(around: headCenter, count: reduceMotion ? 2 : 5)
    }

    // MARK: - Sen i bezczynność

    private func fallAsleep() {
        isStepping = false
        enter(.sleeping)
    }

    private func wakeUp() {
        guard state == .sleeping else { return }
        yawn()
        if settings.bubblesEnabled && Bool.random() {
            say([tr("Już nie śpię!", "I'm awake!"), tr("Dzień dobry! ☀️", "Good morning! ☀️"),
                 tr("Witaj z powrotem!", "Welcome back!")].randomElement()!)
        }
        rest()
    }

    func yawn() {
        guard !isYawning else { return }
        isYawning = true
        yawnTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.2))
            self?.isYawning = false
        }
    }

    /// Co 5 s: bezczynność użytkownika, tryb nocny, śnieg.
    private func idleTick() {
        guard isRunning else { return }
        let idle = IdleMonitor.secondsSinceLastInput
        let limit = Double(max(1, settings.sleepAfterMinutes)) * 60

        if state == .sleeping {
            if idle < 4 { wakeUp() }
        } else if idle >= limit, !airborne, Self.restingStates.contains(state) || state == .walking {
            fallAsleep()
        }

        let night = settings.isNight()
        if state == .idle && night {
            enter(.sleepy)
        } else if state == .sleepy && !night {
            enter(.idle)
        }
        if night && idle < 120 { maybeBedtimeBubble() }

        if settings.seasonalExtras().winterOutfit,
           Self.restingStates.contains(state) || state == .sleeping,
           Double.random(in: 0...1) < 0.025 {
            particles.snow()
        }

        eventsTick(idle: idle)
        remindersTick(idle: idle)
    }

    // MARK: - Przypomnienia (woda, przerwa od ekranu)

    private func remindersTick(idle: Double) {
        waterClock.tick(seconds: 5, userIdle: idle)
        breakClock.tick(seconds: 5, userIdle: idle)
        guard pendingReminder == nil, bubble == nil, idle < 60 else { return }
        if settings.breakReminder, breakClock.isDue(everyMinutes: settings.breakEveryMinutes) {
            if remind(PetLines.screenBreak) { breakClock.reset() }
        } else if settings.waterReminder, waterClock.isDue(everyMinutes: settings.waterEveryMinutes) {
            if remind(PetLines.water) { waterClock.reset() }
        }
    }

    /// Smoczek podchodzi do kursora i mówi przypomnienie. `false`, gdy teraz nie może (np. jest niesiony).
    @discardableResult
    func remind(_ text: String) -> Bool {
        guard isRunning, !airborne,
              Self.restingStates.contains(state) || [.walking, .sleeping].contains(state) else { return false }
        if state == .sleeping { wakeUp() }
        guard let mover, !reduceMotion, let target = mover.reminderWalkTarget(),
              abs(target - mover.foot.x) > 30 else {
            showReminder(text)
            return true
        }
        pendingReminder = text
        enter(.walking)
        mover.walk(to: target, speed: walkSpeed * 1.8)
        return true
    }

    private func showReminder(_ text: String) {
        if let mover { facingLeft = NSEvent.mouseLocation.x < mover.foot.x }
        happyPuff()
        say(text, duration: 9)
        enter(mover?.isPerched == true ? .sittingOnWindow : .sitting)
    }

    // MARK: - Zdarzenia (bateria, północ, urodziny)

    private func eventsTick(idle: Double) {
        let active = idle < 120

        // Słaba bateria: sprawdzana co 30 s.
        if Date.now.timeIntervalSince(lastBatteryCheck) >= 30 {
            lastBatteryCheck = .now
            let low = settings.batteryReaction && LowBattery.isLow(PowerMonitor.battery, wasLow: isTired)
            if low != isTired {
                isTired = low
                if low {
                    yawn()
                    say(PetLines.lowBattery, duration: 6)
                    if state == .idle { enter(.sleepy) }
                } else if settings.batteryReaction, PowerMonitor.battery?.onBattery == false {
                    happyPuff()
                    say(PetLines.charged)
                }
            }
        }

        var extras = SeasonalExtras.none
        // Piżamka od północy do rana; raz na noc smoczek mówi, że ją zakłada.
        if settings.pajamas, settings.isPajamaTime() {
            extras.nightcap = true
            let key = settings.midnightKey()
            if active, settings.lastMidnightNight != key, state != .held, !airborne {
                settings.lastMidnightNight = key
                let hour = Calendar.current.component(.hour, from: .now)
                particles.puff(at: headCenter)
                yawn()
                say(hour == 0 ? PetLines.midnight : PetLines.lateNight, duration: 6)
            }
        }
        // Urodziny: czapeczka przez cały dzień, życzenia i konfetti raz w roku.
        if settings.isBirthday() {
            extras.partyHat = true
            let year = Calendar.current.component(.year, from: .now)
            if active, settings.lastBirthdayGreeting != year, state != .held, !airborne {
                settings.lastBirthdayGreeting = year
                if state == .sleeping { wakeUp() }
                particles.confetti(count: 24)
                enter(.celebrating)
                say(PetLines.birthday, duration: 9)
            } else if Self.restingStates.contains(state), Double.random(in: 0...1) < 0.02 {
                particles.confetti()
            }
        }
        if extras != eventExtras { eventExtras = extras }
    }

    /// „Może pora spać? 🌙” — najwyżej raz na wieczór (zapamiętywane trwale).
    private func maybeBedtimeBubble() {
        guard settings.bubblesEnabled, state != .sleeping, state != .held else { return }
        let key = settings.eveningKey()
        guard settings.lastBedtimeEvening != key else { return }
        settings.lastBedtimeEvening = key
        yawn()
        say(tr("Może pora spać? 🌙", "Maybe it's bedtime? 🌙"), duration: 4)
    }

    // MARK: - Dymki

    private func startBubbleLoop() {
        bubbleLoop?.cancel()
        bubbleLoop = Task { [weak self] in
            // Pierwsza ciekawostka szybko po starcie, żeby było wiadomo, że smoczek je zna.
            var first = true
            while !Task.isCancelled {
                let range = self?.settings.bubbleFrequency.interval ?? 600...900
                let wait = first ? Double.random(in: 30...60) : Double.random(in: range)
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled, let brain = self else { return }
                if brain.settings.bubblesEnabled, brain.bubble == nil,
                   [.idle, .sleepy, .walking, .sitting, .sittingOnWindow].contains(brain.state) {
                    // Głównie ciekawostki, czasem zwykłe zdanie.
                    if brain.settings.funFactsEnabled, first || Double.random(in: 0...1) < 0.75 {
                        brain.tellFunFact()
                    } else {
                        brain.say(brain.randomPhrase())
                    }
                    first = false
                }
            }
        }
    }

    /// Smoczek opowiada ciekawostkę (także na życzenie z menu).
    func tellFunFact() {
        guard isRunning, state != .held else { return }
        if state == .sleeping { wakeUp() }
        let fact = funFacts.next(onlyCustom: settings.onlyCustomFacts)
        let text = tr("💡 Wiesz, że…", "💡 Did you know…") + "\n\(fact)"
        if Self.restingStates.contains(state) { happyPuff() }
        say(text, duration: FunFacts.readingTime(for: fact))
    }

    func say(_ text: String, duration: Double = 3) {
        bubble = text
        bubbleHide?.cancel()
        bubbleHide = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.bubble = nil
        }
    }

    private func randomPhrase() -> String {
        if isTired {
            return [tr("Ziew… bateria…", "Yawn… battery…"), tr("Jestem taki zmęczony 🔋", "I'm so tired 🔋")].randomElement()!
        }
        if settings.isNight() {
            return [tr("Ziew…", "Yawn…"), tr("Mrrr…", "Purrr…"), tr("Robi się późno 🌙", "It's getting late 🌙"),
                    tr("Pij wodę 💧", "Drink some water 💧")].randomElement()!
        }
        let name = appearance.current.name
        var phrases = [tr("Hej!", "Hey!"), tr("Co robimy?", "What are we doing?"), tr("Mrrr…", "Purrr…"),
                       tr("Pij wodę 💧", "Drink some water 💧"), tr("Jestem \(name)!", "I'm \(name)!"),
                       tr("Może krótka przerwa? 🌿", "Maybe a short break? 🌿"),
                       tr("Rozprostuj plecy 🙆", "Stretch your back 🙆"), tr("Dasz radę! ✨", "You can do it! ✨"),
                       tr("Lubię tu być", "I like it here"), tr("Uśmiechnij się 🙂", "Smile 🙂"),
                       tr("Ciekawe, co dziś odkryjemy?", "I wonder what we'll discover today?"), tr("Hop, hop!", "Hop, hop!")]
        switch settings.currentSeason {
        case .winter: phrases.append(tr("Brrr, zimno! ❄️", "Brrr, it's cold! ❄️"))
        case .spring: phrases.append(tr("Pachnie wiosną 🌸", "It smells like spring 🌸"))
        case .summer: phrases.append(tr("Ale słoneczko! ☀️", "What a sunny day! ☀️"))
        case .autumn: phrases.append(tr("Szur, szur, liście 🍂", "Rustle, rustle, leaves 🍂"))
        }
        return phrases.randomElement()!
    }

    // MARK: - Punkty efektów (przestrzeń projektowa, z odbiciem lustrzanym)

    private var geometry: DragonGeometry { DragonGeometry(appearance.current) }

    private func mirrored(_ p: CGPoint) -> CGPoint {
        facingLeft ? CGPoint(x: 100 - p.x, y: p.y) : p
    }

    private var nostril: CGPoint { mirrored(geometry.face(4, 6)) }
    private var heartOrigin: CGPoint { mirrored(geometry.head(0, -24)) }
    private var headCenter: CGPoint { mirrored(geometry.headCenter) }
}
