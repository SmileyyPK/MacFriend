import SwiftUI

/// MacFriend — smoczek Iskra mieszkający na pulpicie.
/// Aplikacja działa tylko w pasku menu (`LSUIElement = YES`).
@main
struct IskraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        // Czcionki strony (Space Grotesk, JetBrains Mono) — przed pierwszym oknem i dymkiem.
        Theme.registerFonts()
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: AppModel.shared)
        } label: {
            Image(systemName: "flame.fill")
        }

        Window(tr("Edytor wyglądu", "Appearance editor"), id: "editor") {
            EditorView(model: AppModel.shared)
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 940, height: 700)

        Settings {
            SettingsView(model: AppModel.shared)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppModel.shared.start()
    }
}

/// Zawartość menu w pasku menu.
private struct MenuContent: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        // Odczyt języka: menu przebudowuje się po jego zmianie.
        let _ = model.settings.language
        let name = model.appearanceStore.current.name
        Text("🐉 \(name)")
        Divider()
        Button(model.isPetVisible ? tr("Ukryj smoczka", "Hide dragon") : tr("Pokaż smoczka", "Show dragon")) {
            model.toggleVisibility()
        }
        if let until = model.hiddenUntil {
            Text(tr("\(name) wróci o ", "\(name) is back at ") + until.formatted(date: .omitted, time: .shortened))
        } else {
            Button(tr("Schowaj na 1 godzinę", "Hide for 1 hour")) { model.hideForOneHour() }
        }
        Button(tr("Przywołaj tutaj", "Summon here")) { model.summonHere() }
        Button(tr("Powiedz ciekawostkę 💡", "Tell a fun fact 💡")) { model.brain.tellFunFact() }
            .disabled(!model.isPetVisible)
        Divider()
        Button(tr("Edytor wyglądu…", "Appearance editor…")) {
            NSApp.activate()
            openWindow(id: "editor")
        }
        Button(tr("Ustawienia…", "Settings…")) {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        if let release = model.updateRelease {
            Button(tr("Pobierz nową wersję \(release.version)…", "Download version \(release.version)…")) { model.downloadUpdate() }
        } else {
            Button(tr("Sprawdź aktualizacje…", "Check for updates…")) { Task { await model.checkForUpdates() } }
        }
        Divider()
        Button(tr("Zakończ", "Quit")) { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
