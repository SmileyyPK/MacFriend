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

    /// Nowsze wydanie z GitHuba (wtedy menu ma pozycję „Pobierz nową wersję”).
    private(set) var updateRelease: AppRelease?
    private(set) var updateStatus = ""   // postęp aktualizacji jednym kliknięciem (pusty, gdy nic się nie dzieje)
    @ObservationIgnored private var announcedUpdate = ""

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
        if UpdateChecker.autoCheckAllowed {
            // Smoczek mieszka na pulpicie całymi dniami: sprawdzamy przy starcie i raz na dobę.
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(8))
                while !Task.isCancelled {
                    await self?.checkForUpdates(manual: false)
                    try? await Task.sleep(for: .seconds(24 * 60 * 60))
                }
            }
        }
    }

    // MARK: - Aktualizacje

    func checkForUpdates(manual: Bool = true) async {
        do {
            let release = try await UpdateChecker.check(repo: "MacFriend", app: "MacFriend")
            updateRelease = release ?? updateRelease
            if let release, manual {
                askToDownload(release)
            } else if let release, release.version != announcedUpdate {
                announcedUpdate = release.version
                // Sprawdzenie w tle: mówi smoczek, a przycisk czeka w menu.
                brain.say(tr("🔥 Jest nowa wersja \(release.version)!\nZaktualizuj ją z menu w pasku menu.", "🔥 Version \(release.version) is out!\nUpdate from the menu bar menu."), duration: 8)
            } else if manual {
                alert(title: tr("Masz najnowszą wersję", "You're up to date"), text: tr("MacFriend \(UpdateChecker.currentVersion) jest aktualny.", "MacFriend \(UpdateChecker.currentVersion) is the latest version."))
            }
        } catch {
            if manual { alert(title: tr("Nie udało się sprawdzić aktualizacji", "Couldn't check for updates"), text: error.localizedDescription) }
        }
    }

    /// Pobiera nową wersję, podmienia aplikację i uruchamia ją ponownie (bez możliwości: przeglądarka).
    func downloadUpdate() {
        guard let release = updateRelease else { return }
        SelfUpdater.updateOrOpen(release, status: { [weak self] in self?.updateStatus = $0 }, failed: { [weak self] text in
            self?.updateStatus = ""
            self?.alert(title: tr("Nie udało się zaktualizować", "Couldn't update"), text: text)
        })
    }

    private func askToDownload(_ release: AppRelease) {
        let alert = NSAlert()
        alert.messageText = tr("Nowa wersja \(release.version)", "New version \(release.version)")
        alert.informativeText = tr("MacFriend pobierze ją, podmieni się i uruchomi ponownie. Wygląd i ustawienia smoczka zostaną.", "MacFriend will download it, replace itself and start again. Your dragon's look and settings will stay.")
        alert.addButton(withTitle: SelfUpdater.installTitle)
        alert.addButton(withTitle: tr("Później", "Later"))
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn { downloadUpdate() }
    }

    private func alert(title: String, text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        NSApp.activate()
        alert.runModal()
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
