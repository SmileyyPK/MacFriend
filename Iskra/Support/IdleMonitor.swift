import CoreGraphics

/// Sprawdza, jak dawno użytkownik czegokolwiek dotknął (mysz, klawiatura, gładzik).
/// Nie wymaga uprawnień Dostępności — korzysta tylko z licznika czasu systemu.
enum IdleMonitor {
    static var secondsSinceLastInput: Double {
        // kCGAnyInputEventType == ~0 — „dowolne zdarzenie wejściowe”.
        if let anyInput = CGEventType(rawValue: ~UInt32(0)) {
            return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
        }
        let types: [CGEventType] = [.mouseMoved, .keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel, .flagsChanged]
        return types
            .map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }
            .min() ?? 0
    }
}
