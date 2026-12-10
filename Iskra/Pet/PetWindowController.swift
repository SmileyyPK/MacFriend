import AppKit
import SwiftUI

/// Przezroczysty panel, który nigdy nie staje się oknem głównym ani kluczowym.
final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Zawartość okna: sam obsługuje mysz (przeciąganie, kliknięcia, głaskanie)
/// i „przepuszcza” kliknięcia poza sylwetką smoczka. Pod spodem warstwy marionetki,
/// na wierzchu SwiftUI z dymkiem i cząsteczkami.
final class PetContentView: NSView {
    weak var controller: PetWindowController?
    private var petTrackingArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let petTrackingArea { removeTrackingArea(petTrackingArea) }
        let area = NSTrackingArea(rect: bounds, options: [.mouseMoved, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(area)
        petTrackingArea = area
    }

    /// Zdarzenia trafiają tylko tutaj (nigdy do widoków podrzędnych) i tylko w obrębie smoczka.
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let window, let controller else { return nil }
        let inWindow = superview?.convert(point, to: nil) ?? point
        return controller.dragonContains(window.convertPoint(toScreen: inWindow)) ? self : nil
    }

    override func mouseDown(with event: NSEvent) { controller?.handleMouseDown(event) }
    override func mouseDragged(with event: NSEvent) { controller?.handleMouseDragged() }
    override func mouseUp(with event: NSEvent) { controller?.handleMouseUp() }
    override func mouseMoved(with event: NSEvent) { controller?.pointerMoved() }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        controller?.refreshPuppet()
    }
}

/// „Ciało” smoczka: okno na pulpicie, ruch (pętla 60 fps tylko w ruchu),
/// mysz, siadanie na oknach. Decyzje podejmuje `PetBrain`.
@MainActor
final class PetWindowController {
    private let brain: PetBrain
    private let appearance: AppearanceStore
    private let settings: SettingsStore

    private var panel: PetPanel?
    private var contentView: PetContentView?
    private var puppetView: NSView?
    private var overlayView: NSHostingView<PetRootView>?
    private let puppet = DragonPuppet()
    private var observers: [NSObjectProtocol] = []
    private var globalMouseMonitor: Any?

    /// Punkt między stopami smoczka (globalne współrzędne AppKit).
    private(set) var foot: CGPoint = .zero

    // MARK: Ruch

    private struct Jump {
        let from: CGPoint
        let to: CGPoint
        let perch: Perch
        let velocity: CGVector
        var t: Double
        let duration: Double
    }

    private enum Motion {
        case none
        case walk(targetX: CGFloat, speed: CGFloat)
        case chase(speed: CGFloat)
        case air(PetPhysics.AirState, ignore: CGWindowID?, perches: [Perch])
        case jump(Jump)
    }

    private var motion: Motion = .none
    private var loopTimer: Timer?
    private var lastTick: CFTimeInterval = 0
    private var chaseFarSince: CFTimeInterval?

    // MARK: Siedzenie na oknie

    private(set) var perch: Perch? {
        didSet {
            let perched = perch != nil
            if brain.perched != perched { brain.perched = perched }
            schedulePerchCheck(after: 1)
        }
    }
    private var perchTimer: Timer?
    private var perchFastUntil: CFTimeInterval = 0

    var isPerched: Bool { perch != nil }

    // MARK: Mysz

    private var lastPointer: CGPoint = .zero
    private var lastPointerTime: CFTimeInterval = 0
    private var petDistance: CGFloat = 0
    private var lastPetSample: CFTimeInterval = 0
    private var fastPath: CGFloat = 0
    private var fastTurning: CGFloat = 0
    private var lastFastTime: CFTimeInterval = 0
    private var lastHeading: CGFloat?
    private var pressLocation: CGPoint?
    private var grabOffset: CGVector = .zero
    private var dragSamples: [(point: CGPoint, time: CFTimeInterval)] = []
    private(set) var isDragging = false

    init(brain: PetBrain, appearance: AppearanceStore, settings: SettingsStore) {
        self.brain = brain
        self.appearance = appearance
        self.settings = settings
    }

    private var size: CGFloat { brain.dragonSize }

    // MARK: - Okno

    func start() {
        guard panel == nil else { return }
        let contentSize = brain.windowSize
        let panel = PetPanel(contentRect: CGRect(origin: .zero, size: contentSize),
                             styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovable = false
        panel.ignoresMouseEvents = true
        panel.acceptsMouseMovedEvents = true
        panel.animationBehavior = .none

        let frame = CGRect(origin: .zero, size: contentSize)
        let content = PetContentView(frame: frame)
        content.wantsLayer = true
        content.controller = self

        // Widok „hostujący” warstwy marionetki (warstwę ustawiamy przed `wantsLayer`).
        let puppetHost = NSView(frame: frame)
        puppetHost.layer = CALayer()
        puppetHost.wantsLayer = true
        puppetHost.layer?.addSublayer(puppet.rootLayer)
        content.addSubview(puppetHost)

        let overlay = NSHostingView(rootView: PetRootView(brain: brain))
        overlay.sizingOptions = []
        overlay.frame = frame
        content.addSubview(overlay)

        panel.contentView = content
        self.panel = panel
        self.contentView = content
        self.puppetView = puppetHost
        self.overlayView = overlay
        refreshPuppet()
        observePuppetInputs()

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.ensureOnScreen() }
            })
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.ensureOnScreen() }
            })
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshPuppet() }
            })
    }

    // MARK: - Marionetka

    /// Przekazuje wygląd i pozę do warstw. Wywoływane przy każdej zmianie (także co klatkę ruchu).
    func refreshPuppet() {
        guard let panel else { return }
        puppet.update(appearance: appearance.current,
                      extras: settings.seasonalExtras().merged(brain.eventExtras),
                      pose: brain.pose,
                      lively: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                      size: size,
                      scale: panel.backingScaleFactor,
                      windowWidth: brain.windowSize.width)
    }

    /// Obserwuje (`@Observable`) wszystko, od czego zależy wygląd marionetki.
    private func observePuppetInputs() {
        withObservationTracking {
            _ = brain.pose
            _ = appearance.current
            _ = settings.seasonalExtras()
            _ = brain.eventExtras
            _ = brain.dragonSize
            _ = brain.windowSize
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.refreshPuppet()
                self?.observePuppetInputs()
            }
        }
    }

    func playHop() { puppet.playHop() }
    func playLanding(strength: CGFloat) { puppet.playLanding(strength: strength) }

    /// Pokazuje smoczka na podłodze ekranu, na którym jest kursor.
    func show() {
        guard let panel else { return }
        let mouse = NSEvent.mouseLocation
        let b = PetPhysics.bounds(for: mouse, size: size)
        perch = nil
        foot = CGPoint(x: clamp(mouse.x + CGFloat.random(in: -150...150), b.minX, b.maxX), y: b.floor)
        applyPosition()
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.35
            panel.animator().alphaValue = 1
        }
    }

    func hide() {
        stopMotion()
        perch = nil
        isDragging = false
        panel?.orderOut(nil)
    }

    /// Zmiana rozmiaru smoczka (ustawienia × edytor). Okno jest tylko trochę większe od smoczka.
    func updateSize(_ dragonSize: CGFloat) {
        brain.dragonSize = dragonSize
        // Okno ma zapas nad smoczkiem na dymek z ciekawostką (kilka linijek tekstu).
        brain.windowSize = CGSize(width: ceil(max(dragonSize * 1.6, 300)), height: ceil(dragonSize * 1.12 + 150))
        guard let panel, let contentView else { return }
        panel.setContentSize(brain.windowSize)
        let frame = CGRect(origin: .zero, size: brain.windowSize)
        contentView.frame = frame
        puppetView?.frame = frame
        overlayView?.frame = frame
        clampFoot()
        applyPosition()
    }

    private func applyPosition() {
        guard let panel else { return }
        panel.setFrameOrigin(NSPoint(x: foot.x - brain.windowSize.width / 2, y: foot.y - size * 0.03))
        updateBubbleOffset()
    }

    /// Przy krawędzi ekranu przesuwa dymek tak, żeby cały tekst był widoczny.
    private func updateBubbleOffset() {
        let visible = PetPhysics.screen(containing: foot).visibleFrame
        let half = brain.windowSize.width / 2
        var offset: CGFloat = 0
        if foot.x - half < visible.minX { offset = visible.minX - (foot.x - half) }
        if foot.x + half > visible.maxX { offset = visible.maxX - (foot.x + half) }
        offset = offset.rounded()
        if offset != brain.bubbleOffset { brain.bubbleOffset = offset }
    }

    /// Elipsa obejmująca głowę i tułów — tylko tu smoczek „łapie” mysz.
    func dragonContains(_ p: CGPoint) -> Bool {
        let center = CGPoint(x: foot.x, y: foot.y + size * 0.45)
        let dx = (p.x - center.x) / (size * 0.3)
        let dy = (p.y - center.y) / (size * 0.47)
        return dx * dx + dy * dy <= 1
    }

    private func refreshHover(at p: CGPoint = NSEvent.mouseLocation) {
        guard let panel else { return }
        let ignore = !isDragging && !(dragonContains(p) && panel.alphaValue > 0.5)
        if panel.ignoresMouseEvents != ignore { panel.ignoresMouseEvents = ignore }
    }

    // MARK: - Pętla ruchu (działa tylko, gdy smoczek się porusza)

    private func setMotion(_ newMotion: Motion) {
        motion = newMotion
        if case .none = newMotion {
            loopTimer?.invalidate()
            loopTimer = nil
            return
        }
        guard loopTimer == nil else { return }
        lastTick = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        loopTimer = timer
    }

    func stopMotion() {
        setStepping(false)
        if case .none = motion { return }
        setMotion(.none)
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = CGFloat(min(1.0 / 20.0, max(0, now - lastTick)))
        lastTick = now

        switch motion {
        case .none:
            setMotion(.none)
            return

        case let .walk(targetX, speed):
            let dx = targetX - foot.x
            let step = speed * dt
            if abs(dx) <= step {
                foot.x = targetX
                applyPosition()
                setStepping(false)
                setMotion(.none)
                brain.didArrive()
                return
            }
            foot.x += dx > 0 ? step : -step
            advanceWalkPhase(dt: dt, speed: speed)
            clampFoot()

        case let .chase(speed):
            if !tickChase(dt: dt, speed: speed, now: now) { return }

        case .air(var air, let ignore, let perches):
            let b = PetPhysics.bounds(for: air.position, size: size)
            let result = PetPhysics.step(&air, dt: dt, bounds: b, perches: perches, ignoring: ignore, size: size)
            foot = air.position
            switch result {
            case .flying:
                motion = .air(air, ignore: ignore, perches: perches)
            case let .bounced(impact):
                motion = .air(air, ignore: ignore, perches: perches)
                brain.didBounce(impact: impact)
            case let .landed(impact):
                applyPosition()
                setMotion(.none)
                brain.didLand(onPerch: false, impact: impact)
                refreshHover()
                return
            case let .landedOnPerch(newPerch, impact):
                applyPosition()
                setMotion(.none)
                perch = newPerch
                brain.didLand(onPerch: true, impact: impact)
                refreshHover()
                return
            }

        case var .jump(jump):
            jump.t += Double(dt)
            if jump.t >= jump.duration {
                foot = jump.to
                applyPosition()
                setMotion(.none)
                perch = jump.perch
                let endSpeed = jump.velocity.dy - PetPhysics.gravity * CGFloat(jump.duration)
                brain.didLand(onPerch: true, impact: abs(endSpeed))
                refreshHover()
                return
            }
            let t = CGFloat(jump.t)
            foot = CGPoint(x: jump.from.x + jump.velocity.dx * t,
                           y: jump.from.y + jump.velocity.dy * t - 0.5 * PetPhysics.gravity * t * t)
            foot.y = min(foot.y, PetPhysics.bounds(for: foot, size: size).ceiling)
            motion = .jump(jump)
        }
        applyPosition()
        refreshHover()
    }

    /// Zwraca `false`, jeśli gonitwa się zakończyła.
    private func tickChase(dt: CGFloat, speed: CGFloat, now: CFTimeInterval) -> Bool {
        let mouse = NSEvent.mouseLocation
        let b = PetPhysics.bounds(for: foot, size: size)
        if !b.screenFrame.contains(mouse) || abs(mouse.x - foot.x) > 650 {
            let since = chaseFarSince ?? now
            chaseFarSince = since
            if now - since > 2.5 {
                chaseFarSince = nil
                setStepping(false)
                setMotion(.none)
                brain.chaseLostCursor()
                return false
            }
        } else {
            chaseFarSince = nil
        }
        let target = clamp(mouse.x, b.minX, b.maxX)
        let dx = target - foot.x
        if abs(dx) > 16 {
            foot.x += (dx > 0 ? 1 : -1) * min(speed * dt, abs(dx))
            setFacing(left: dx < 0)
            setStepping(true)
            advanceWalkPhase(dt: dt, speed: speed)
        } else {
            setStepping(false)
            setFacing(left: mouse.x < foot.x)
        }
        foot.y = b.floor
        return true
    }

    private func advanceWalkPhase(dt: CGFloat, speed: CGFloat) {
        brain.walkPhase += Double(dt) * (7 + Double(speed) * 0.08)
    }

    private func setStepping(_ stepping: Bool) {
        if brain.isStepping != stepping { brain.isStepping = stepping }
    }

    private func setFacing(left: Bool) {
        if brain.facingLeft != left { brain.facingLeft = left }
    }

    // MARK: - Polecenia od mózgu

    func randomWalkTarget() -> CGFloat {
        let b = PetPhysics.bounds(for: foot, size: size)
        let room = max(81, b.maxX - b.minX)
        // Spacery wzdłuż dolnej krawędzi ekranu: czasem krótkie, czasem przez pół ekranu.
        let distance = CGFloat.random(in: 80...max(80, min(room * 0.6, 900)))
        var direction: CGFloat = Bool.random() ? 1 : -1
        let candidate = foot.x + direction * distance
        if candidate > b.maxX || candidate < b.minX { direction = -direction }
        return clamp(foot.x + direction * distance, b.minX, b.maxX)
    }

    /// Cel spaceru z przypomnieniem: obok kursora (na tym samym ekranie), od strony smoczka.
    /// `nil`, gdy kursor jest na innym ekranie albo smoczek siedzi na oknie.
    func reminderWalkTarget() -> CGFloat? {
        guard perch == nil else { return nil }
        let mouse = NSEvent.mouseLocation
        let mine = PetPhysics.screen(containing: CGPoint(x: foot.x, y: foot.y + 1))
        guard mine.frame.contains(mouse) else { return nil }
        let b = PetPhysics.bounds(for: foot, size: size)
        let side: CGFloat = foot.x < mouse.x ? -1 : 1
        return clamp(mouse.x + side * size * 0.7, b.minX, b.maxX)
    }

    func walk(to targetX: CGFloat, speed: CGFloat) {
        guard perch == nil else { return }
        foot.y = PetPhysics.bounds(for: foot, size: size).floor
        setFacing(left: targetX < foot.x)
        setStepping(true)
        setMotion(.walk(targetX: targetX, speed: speed))
    }

    func startChase(speed: CGFloat) {
        guard perch == nil else { return }
        chaseFarSince = nil
        setMotion(.chase(speed: speed))
    }

    /// Spadanie (po puszczeniu, po zniknięciu okna, po przywołaniu).
    func fall(velocity: CGVector, ignoring ignored: CGWindowID? = nil) {
        perch = nil
        setStepping(false)
        let perches = settings.windowSitting ? WindowScanner.perches() : []
        setMotion(.air(PetPhysics.AirState(position: foot, velocity: velocity), ignore: ignored, perches: perches))
    }

    /// Zeskok z okna w stronę bliższej krawędzi.
    func hopOff() {
        guard let current = perch else {
            fall(velocity: .zero)
            return
        }
        let direction: CGFloat = (foot.x - current.minX) < (current.maxX - foot.x) ? -1 : 1
        setFacing(left: direction < 0)
        perch = nil
        let perches = settings.windowSitting ? WindowScanner.perches() : []
        setMotion(.air(PetPhysics.AirState(position: foot, velocity: CGVector(dx: direction * 140, dy: 420)),
                       ignore: current.windowID, perches: perches))
    }

    /// Wybiera okno, na które da się wskoczyć na bieżącym ekranie.
    func choosePerch() -> Perch? {
        guard perch == nil else { return nil }
        let b = PetPhysics.bounds(for: foot, size: size)
        let candidates = WindowScanner.perches().filter { p in
            let low = max(p.minX + size * 0.3, b.minX)
            let high = min(p.maxX - size * 0.3, b.maxX)
            return high - low >= size * 0.3
                && p.top > b.floor + size * 0.7
                && p.top + size * 0.98 <= b.visible.maxY
                && p.top - b.floor < 900
        }
        return candidates.randomElement()
    }

    func jump(to target: Perch) {
        let b = PetPhysics.bounds(for: foot, size: size)
        let low = max(target.minX + size * 0.3, b.minX)
        let high = max(low, min(target.maxX - size * 0.3, b.maxX))
        let destination = CGPoint(x: clamp(foot.x + CGFloat.random(in: -60...60), low, high), y: target.top)
        let distance = hypot(destination.x - foot.x, destination.y - foot.y)
        let duration = min(1.0, max(0.5, 0.45 + Double(distance) / 1400))
        let velocity = PetPhysics.jumpVelocity(from: foot, to: destination, duration: CGFloat(duration))
        setFacing(left: destination.x < foot.x)
        setStepping(false)
        setMotion(.jump(Jump(from: foot, to: destination, perch: target, velocity: velocity, t: 0, duration: duration)))
    }

    /// Ustawia smoczka przy kursorze (potem spada na podłogę).
    func summon() {
        guard let panel else { return }
        let mouse = NSEvent.mouseLocation
        let b = PetPhysics.bounds(for: mouse, size: size)
        perch = nil
        stopMotion()
        foot = CGPoint(x: clamp(mouse.x, b.minX, b.maxX), y: clamp(mouse.y - size * 0.45, b.floor, b.ceiling))
        applyPosition()
        if !panel.isVisible || panel.alphaValue < 1 {
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                panel.animator().alphaValue = 1
            }
        }
    }

    /// Jeśli kursor jest na innym monitorze — smoczek „przenosi się” tam (zanika i pojawia się).
    func followCursorScreenIfNeeded() -> Bool {
        guard let panel, !isDragging else { return false }
        let mouse = NSEvent.mouseLocation
        let mine = PetPhysics.screen(containing: CGPoint(x: foot.x, y: foot.y + 1))
        guard let target = NSScreen.screens.first(where: { $0.frame.contains(mouse) }),
              target.frame != mine.frame else { return false }
        perch = nil
        stopMotion()
        let b = PetPhysics.bounds(on: target, size: size)
        let destination = CGPoint(x: clamp(mouse.x, b.minX, b.maxX), y: b.floor)
        Task { [weak self] in
            // Zanikanie → przeniesienie → pojawienie się.
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                panel.animator().alphaValue = 0
            }
            guard let self else { return }
            self.foot = destination
            self.applyPosition()
            self.brain.particles.puff(at: CGPoint(x: 50, y: 70))
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                panel.animator().alphaValue = 1
            }
        }
        return true
    }

    /// Po zmianie monitorów / wybudzeniu: smoczek wraca na widoczny ekran.
    func ensureOnScreen() {
        guard panel != nil, !isDragging else { return }
        let visible = NSScreen.screens.contains { $0.frame.insetBy(dx: -1, dy: -1).contains(foot) }
        if !visible {
            perch = nil
            stopMotion()
            let screen = NSScreen.main ?? PetPhysics.screen(containing: NSEvent.mouseLocation)
            let b = PetPhysics.bounds(on: screen, size: size)
            foot = CGPoint(x: clamp(b.visible.midX, b.minX, b.maxX), y: b.floor)
            brain.rest()
        }
        clampFoot()
        applyPosition()
    }

    private func clampFoot() {
        let b = PetPhysics.bounds(for: foot, size: size)
        foot.x = clamp(foot.x, b.minX, b.maxX)
        var airborne = false
        switch motion {
        case .air, .jump: airborne = true
        default: break
        }
        if perch == nil && !airborne && !isDragging {
            foot.y = b.floor
        } else {
            foot.y = clamp(foot.y, b.floor, max(b.floor, b.ceiling))
        }
    }

    // MARK: - Siedzenie na oknie: śledzenie okna

    private func schedulePerchCheck(after seconds: Double) {
        perchTimer?.invalidate()
        perchTimer = nil
        guard perch != nil else { return }
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkPerch() }
        }
        timer.tolerance = seconds * 0.2
        RunLoop.main.add(timer, forMode: .common)
        perchTimer = timer
    }

    /// Okno się przesunęło → smoczek jedzie razem z nim; zniknęło → spada.
    private func checkPerch() {
        guard let old = perch, !isDragging else { return }
        if case .none = motion {} else {
            schedulePerchCheck(after: 1)
            return
        }
        guard let current = WindowScanner.perches().first(where: { $0.windowID == old.windowID }) else {
            perchVanished()
            return
        }
        let now = CACurrentMediaTime()
        let dx = current.windowFrame.minX - old.windowFrame.minX
        let dy = current.windowFrame.maxY - old.windowFrame.maxY
        if abs(dx) > 0.5 || abs(dy) > 0.5 {
            foot.x += dx
            perchFastUntil = now + 1.5
        }
        foot.y = current.top
        let b = PetPhysics.bounds(for: foot, size: size)
        let margin = size * 0.15
        if foot.x < current.minX + margin || foot.x > current.maxX - margin
            || current.top + size * 0.98 > b.visible.maxY + 1 || current.top < b.floor {
            perchVanished()
            return
        }
        perch = current
        applyPosition()
        schedulePerchCheck(after: now < perchFastUntil ? 0.05 : 1.0)
    }

    private func perchVanished() {
        perch = nil
        brain.perchLost()
    }

    // MARK: - Mysz

    func pointerMoved() {
        guard let panel, panel.isVisible else { return }
        let p = NSEvent.mouseLocation
        guard p != lastPointer else { return }
        let now = CACurrentMediaTime()
        refreshHover(at: p)
        let dt = now - lastPointerTime
        let distance = hypot(p.x - lastPointer.x, p.y - lastPointer.y)
        let previous = lastPointer
        lastPointer = p
        lastPointerTime = now
        guard dt > 0.001, dt < 0.3, !isDragging else { return }
        let speed = distance / CGFloat(dt)
        detectPetting(at: p, distance: distance, speed: speed, now: now)
        detectWiggle(at: p, from: previous, distance: distance, speed: speed, now: now)
    }

    /// Głaskanie: powolne ruchy kursora nad smoczkiem.
    private func detectPetting(at p: CGPoint, distance: CGFloat, speed: CGFloat, now: CFTimeInterval) {
        guard dragonContains(p) else { return }
        if now - lastPetSample > 0.7 { petDistance = 0 }
        lastPetSample = now
        guard speed > 15, speed < 450 else {
            if speed >= 450 { petDistance = 0 }
            return
        }
        petDistance += distance
        if petDistance > size * 1.3 {
            petDistance = size * 0.6
            brain.pettingDetected()
        }
    }

    /// Szybkie kręcenie kursorem blisko smoczka (sumujemy drogę i skręty).
    private func detectWiggle(at p: CGPoint, from previous: CGPoint, distance: CGFloat, speed: CGFloat, now: CFTimeInterval) {
        if now - lastFastTime > 0.45 {
            fastPath = 0
            fastTurning = 0
            lastHeading = nil
        }
        let center = CGPoint(x: foot.x, y: foot.y + size * 0.45)
        let near = hypot(p.x - center.x, p.y - center.y) < max(170, size * 1.8)
        guard near, speed > 900 else { return }
        lastFastTime = now
        let heading = atan2(p.y - previous.y, p.x - previous.x)
        if let last = lastHeading {
            var turn = abs(heading - last)
            if turn > .pi { turn = 2 * .pi - turn }
            fastTurning += turn
        }
        lastHeading = heading
        fastPath += distance
        if fastPath > 1200, fastTurning > 2 * .pi {
            fastPath = 0
            fastTurning = 0
            brain.cursorWiggled()
        }
    }

    func handleMouseDown(_ event: NSEvent) {
        let p = NSEvent.mouseLocation
        if event.clickCount >= 2 {
            pressLocation = nil
            brain.doubleClicked()
            return
        }
        pressLocation = p
        grabOffset = CGVector(dx: p.x - foot.x, dy: p.y - foot.y)
        dragSamples = [(p, CACurrentMediaTime())]
    }

    func handleMouseDragged() {
        guard let start = pressLocation else { return }
        let p = NSEvent.mouseLocation
        if !isDragging {
            guard hypot(p.x - start.x, p.y - start.y) > 4 else { return }
            isDragging = true
            perch = nil
            setStepping(false)
            setMotion(.none)
            brain.dragBegan()
        }
        let b = PetPhysics.bounds(for: p, size: size)
        foot = CGPoint(x: clamp(p.x - grabOffset.dx, b.minX, b.maxX),
                       y: clamp(p.y - grabOffset.dy, b.floor, max(b.floor, b.ceiling)))
        let now = CACurrentMediaTime()
        dragSamples.append((p, now))
        dragSamples.removeAll { now - $0.time > 0.12 }
        applyPosition()
    }

    func handleMouseUp() {
        defer { pressLocation = nil }
        guard isDragging else {
            if pressLocation != nil { brain.clicked() }
            return
        }
        isDragging = false
        var velocity = CGVector.zero
        if let first = dragSamples.first, let last = dragSamples.last, last.time - first.time > 0.01 {
            let dt = CGFloat(last.time - first.time)
            velocity = CGVector(dx: (last.point.x - first.point.x) / dt, dy: (last.point.y - first.point.y) / dt)
        }
        velocity.dx = clamp(velocity.dx, -1400, 1400)
        velocity.dy = clamp(velocity.dy, -1400, 1400)
        dragSamples.removeAll()
        brain.dragEnded(velocity: velocity)
        refreshHover()
    }
}

private func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
    min(max(value, low), high)
}
