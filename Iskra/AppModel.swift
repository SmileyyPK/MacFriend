import SwiftUI

/// Wspólny stan aplikacji: ustawienia, wygląd, mózg i okno smoczka.
@MainActor @Observable
final class AppModel {
    static let shared = AppModel()

    let settings: SettingsStore
    let appearanceStore: AppearanceStore
    let brain: PetBrain
    @ObservationIgnored private(set) var controller: PetWindowController?

    private(set) var isPetVisible = true
    private(set) var hiddenUntil: Date?
    @ObservationIgnored private var unhideTask: Task<Void, Never>?

    private init() {
        let settings = SettingsStore()
        let appearanceStore = AppearanceStore()
        self.settings = settings
        self.appearanceStore = appearanceStore
        self.brain = PetBrain(settings: settings, appearance: appearanceStore)
    }

    /// Wywoływane po starcie aplikacji (gdy AppKit jest gotowy).
    func start() {
        guard controller == nil else { return }
        let controller = PetWindowController(brain: brain, appearance: appearanceStore, settings: settings)
        brain.mover = controller
        self.controller = controller
        controller.updateSize(dragonSize)
        controller.start()
        controller.show()
        brain.start()
        observeSize()
    }

    /// Rozmiar = 100 pt × rozmiar z ustawień × rozmiar całości z edytora.
    private var dragonSize: CGFloat {
        100 * CGFloat(settings.petScale) * CGFloat(appearanceStore.current.size)
    }

    private func observeSize() {
        withObservationTracking {
            _ = dragonSize
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.controller?.updateSize(self.dragonSize)
                self.observeSize()
            }
        }
    }

    // MARK: - Pasek menu

    func toggleVisibility() {
        isPetVisible ? hidePet() : showPet()
    }

    func showPet() {
        unhideTask?.cancel()
        hiddenUntil = nil
        guard !isPetVisible else { return }
        isPetVisible = true
        controller?.show()
        brain.start()
    }

    func hidePet(until date: Date? = nil) {
        brain.stop()
        controller?.hide()
        isPetVisible = false
        hiddenUntil = date
        unhideTask?.cancel()
        if let date {
            unhideTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(max(1, date.timeIntervalSinceNow)))
                guard !Task.isCancelled else { return }
                self?.showPet()
            }
        }
    }

    func hideForOneHour() {
        hidePet(until: Date.now.addingTimeInterval(3600))
    }

    /// „Przywołaj tutaj” — smoczek zjawia się przy kursorze.
    func summonHere() {
        unhideTask?.cancel()
        hiddenUntil = nil
        if !isPetVisible {
            isPetVisible = true
            brain.start()
        }
        controller?.summon()
        brain.summoned()
    }
}
