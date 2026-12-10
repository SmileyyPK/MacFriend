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

        Window("Edytor wyglądu", id: "editor") {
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
        let name = model.appearanceStore.current.name
        Text("🐉 \(name)")
        Divider()
        Button(model.isPetVisible ? "Ukryj smoczka" : "Pokaż smoczka") {
            model.toggleVisibility()
        }
        if let until = model.hiddenUntil {
            Text("\(name) wróci o \(until.formatted(date: .omitted, time: .shortened))")
        } else {
            Button("Schowaj na 1 godzinę") { model.hideForOneHour() }
        }
        Button("Przywołaj tutaj") { model.summonHere() }
        Button("Powiedz ciekawostkę 💡") { model.brain.tellFunFact() }
            .disabled(!model.isPetVisible)
        Divider()
        Button("Edytor wyglądu…") {
            NSApp.activate()
            openWindow(id: "editor")
        }
        Button("Ustawienia…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        if let release = model.updateRelease {
            Button("Pobierz nową wersję \(release.version)…") { model.downloadUpdate() }
        } else {
            Button("Sprawdź aktualizacje…") { Task { await model.checkForUpdates() } }
        }
        Divider()
        Button("Zakończ") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
