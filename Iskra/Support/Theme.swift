import SwiftUI
import AppKit
import CoreText

/// Wspólny wygląd okien aplikacji — taki sam jak na stronie smileyy.:
/// czarne tło, czerwony akcent, Space Grotesk w interfejsie i JetBrains Mono w drobnych etykietach.
/// Dotyczy tylko „ramy” wokół smoczka; sam smoczek ma własne kolory.
enum Theme {
    // MARK: Kolory

    static let bg = hex(0x070708)
    static let bg2 = hex(0x0C0C0E)
    static let panel = hex(0x101012)
    static let panel2 = hex(0x151518)
    static let line = hex(0x1C1C1F)
    static let line2 = hex(0x2E2E31)
    static let text = hex(0xF5F5F6)
    static let muted = hex(0xA1A1AA)
    static let dim = hex(0x63636C)
    static let red = hex(0xFF2A3D)
    static let redHover = hex(0xFF4757)
    static let red2 = hex(0xD10022)
    static let redSoft = hex(0x26090C)
    static let redLine = hex(0x7A1520)
    static let errorText = hex(0xFCA5AD)
    /// Tekst na czerwonym (i białym) tle — prawie czarny, jak przyciski na stronie.
    static let onAccent = hex(0x0A0A0A)
    /// Tło kwadracika z ikoną.
    static let iconTile = hex(0x1A1A1D)

    static func hex(_ value: UInt32) -> Color {
        Color(red: Double((value >> 16) & 0xFF) / 255,
              green: Double((value >> 8) & 0xFF) / 255,
              blue: Double(value & 0xFF) / 255)
    }

    // MARK: Czcionki

    enum Weight {
        case regular, medium, bold
        var suffix: String {
            switch self {
            case .regular: "Regular"
            case .medium: "Medium"
            case .bold: "Bold"
            }
        }
        var system: Font.Weight {
            switch self {
            case .regular: .regular
            case .medium: .medium
            case .bold: .bold
            }
        }
    }

    /// Rejestruje czcionki z paczki aplikacji (tylko dla tego procesu). Wywoływane raz, na starcie.
    static func registerFonts() {
        for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// Czy czcionki się wczytały — jeśli nie, używamy systemowych (bez „pustych” napisów).
    private static let hasSans = NSFont(name: "SpaceGrotesk-Regular", size: 12) != nil
    private static let hasMono = NSFont(name: "JetBrainsMono-Regular", size: 12) != nil

    /// Space Grotesk — cały interfejs.
    static func sans(_ size: CGFloat, _ weight: Weight = .regular) -> Font {
        hasSans ? .custom("SpaceGrotesk-\(weight.suffix)", fixedSize: size)
                : .system(size: size, weight: weight.system)
    }

    /// JetBrains Mono — etykiety, liczby, skróty, wersja.
    static func mono(_ size: CGFloat, _ weight: Weight = .regular) -> Font {
        hasMono ? .custom("JetBrainsMono-\(weight.suffix)", fixedSize: size)
                : .system(size: size, weight: weight.system, design: .monospaced)
    }

    /// Wersja aplikacji do drobnych etykiet, np. „v1.0”.
    static var versionLabel: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return version.map { "v\($0)" } ?? ""
    }

    // MARK: Okno

    /// Okno zawsze ciemne, pasek tytułu przezroczysty (w kolorze tła), bez napisu i bez linii pod spodem —
    /// nagłówek jest w treści. Treść zaczyna się pod paskiem tytułu, więc przewijana lista nie „wjeżdża”
    /// pod przyciski okna. SwiftUI potrafi te ustawienia nadpisać, dlatego ustawiamy je kilka razy
    /// (tylko gdy coś się różni).
    @MainActor static func style(_ window: NSWindow) {
        if window.appearance?.name != .darkAqua { window.appearance = NSAppearance(named: .darkAqua) }
        if !window.titlebarAppearsTransparent { window.titlebarAppearsTransparent = true }
        if window.titleVisibility != .hidden { window.titleVisibility = .hidden }
        if window.titlebarSeparatorStyle != .none { window.titlebarSeparatorStyle = .none }
        if window.styleMask.contains(.fullSizeContentView) { window.styleMask.remove(.fullSizeContentView) }
        let background = NSColor(bg)
        if window.backgroundColor != background { window.backgroundColor = background }
    }
}

/// Doczepiane jako `.background(ThemedWindow())` — ustawia okno, w którym leży widok.
struct ThemedWindow: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { HookView() }
    func updateNSView(_ nsView: NSView, context: Context) {
        if let window = nsView.window { Theme.style(window) }
    }

    private final class HookView: NSView {
        private var observers: [NSObjectProtocol] = []

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
            guard let window else { return }
            restyle()
            // Jeszcze raz po tym, jak SwiftUI skończy konfigurować okno, i przy każdym ponownym otwarciu.
            DispatchQueue.main.async { [weak self] in self?.restyle() }
            for name in [NSWindow.didBecomeKeyNotification, NSWindow.didBecomeMainNotification,
                         NSWindow.didResizeNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.restyle() }
                })
            }
        }

        private func restyle() {
            if let window { Theme.style(window) }
        }

        deinit {
            observers.forEach(NotificationCenter.default.removeObserver)
        }
    }
}

extension View {
    /// Ciemne okno w stylu strony: tło `bg` także pod paskiem tytułu, ciemne kontrolki systemowe.
    func themedWindow() -> some View {
        self
            .background(Theme.bg.ignoresSafeArea())
            .background(ThemedWindow())
            .toolbarBackground(.hidden, for: .windowToolbar)
            .preferredColorScheme(.dark)
            .environment(\.colorScheme, .dark)
            .tint(Theme.red)
    }
}
