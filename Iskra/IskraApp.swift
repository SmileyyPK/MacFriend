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

    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let hub = HubArguments(CommandLine.arguments.dropFirst())
        if let language = hub.language {
            AppModel.shared.settings.language = language  // zapis jak wybór w Ustawieniach
        }
        AppModel.shared.start()
        if hub.settings {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { SettingsWindow.shared.show() }
        }
    }
}

/// Argumenty, z którymi SmileyyHub uruchamia moduły: `--settings` (od razu Ustawienia)
/// i `--language en|pl` (język interfejsu, zapisywany). Nieznany język jest pomijany.
struct HubArguments {
    var settings = false
    var language: AppLanguage?

    init<S: Sequence>(_ arguments: S) where S.Element == String {
        var iterator = arguments.makeIterator()
        while let argument = iterator.next() {
            var value: String?
            if argument == "--settings" {
                settings = true
            } else if argument == "--language" {
                value = iterator.next()
            } else if argument.hasPrefix("--language=") {
                value = String(argument.dropFirst("--language=".count))
            }
            switch value?.lowercased() {
            case "en": language = .english
            case "pl": language = .polish
            default: break
            }
        }
    }
}

/// Okno Ustawień. Otwieramy je sami (menu i SmileyyHub), bo scena `Settings` w SwiftUI
/// od macOS 14 nie daje się otworzyć spoza widoku w menu.
@MainActor
final class SettingsWindow {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: AppModel.shared)))
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        window?.title = tr("Ustawienia MacFriend", "MacFriend Settings")
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

/// Zawartość menu w pasku menu.
private struct MenuContent: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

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
            SettingsWindow.shared.show()
        }
        .keyboardShortcut(",")
        if !model.updateStatus.isEmpty {
            Button(model.updateStatus) {}.disabled(true)
        } else if let release = model.updateRelease {
            Button(SelfUpdater.installTitle(version: release.version)) { model.downloadUpdate() }
        } else {
            Button(tr("Sprawdź aktualizacje…", "Check for updates…")) { Task { await model.checkForUpdates() } }
        }
        Divider()
        Button(tr("Zakończ", "Quit")) { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
