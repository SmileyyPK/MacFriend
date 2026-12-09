import AppKit
import CoreGraphics

/// Górna krawędź okna, na której smoczek może usiąść (współrzędne AppKit).
struct Perch: Equatable {
    let windowID: CGWindowID
    /// Ramka okna w globalnych współrzędnych AppKit (początek: lewy DOLNY róg ekranu głównego).
    let windowFrame: CGRect
    /// Widoczny (niezasłonięty) odcinek górnej krawędzi.
    let minX: CGFloat
    let maxX: CGFloat

    var top: CGFloat { windowFrame.maxY }
}

/// Lista okien z `CGWindowListCopyWindowInfo`. Czytamy wyłącznie geometrię
/// (`kCGWindowBounds`) oraz techniczne pola potrzebne do filtrowania
/// (warstwa, numer okna, przezroczystość) — nigdy tytułów ani zawartości okien.
/// Ta funkcja nie wymaga uprawnienia „Nagrywanie ekranu”.
enum WindowScanner {
    /// Przelicza prostokąt z układu CoreGraphics (początek w lewym GÓRNYM rogu
    /// ekranu głównego, oś Y w dół) na układ AppKit (lewy DOLNY róg, oś Y w górę).
    /// Oba układy są globalne dla wszystkich monitorów i dzielą oś X, więc wystarczy
    /// odbić Y względem wysokości ekranu głównego (tego, którego ramka zaczyna się w 0,0).
    static func appKitRect(fromCG rect: CGRect) -> CGRect {
        let primary = NSScreen.screens.first { $0.frame.origin == .zero } ?? NSScreen.screens.first
        let primaryHeight = primary?.frame.height ?? 0
        return CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// Okna aplikacji (warstwa 0) od najbliższego użytkownikowi, z widocznym fragmentem górnej krawędzi.
    static func perches(minimumWidth: CGFloat = 80) -> [Perch] {
        guard let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        var covering: [CGRect] = []   // okna leżące wyżej w stosie
        var result: [Perch] = []

        for info in list {
            guard let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let number = info[kCGWindowNumber as String] as? Int,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let cgRect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { continue }
            if let alpha = info[kCGWindowAlpha as String] as? Double, alpha < 0.1 { continue }

            let frame = appKitRect(fromCG: cgRect)
            defer { covering.append(frame) }
            guard frame.width >= 120, frame.height >= 60 else { continue }

            // Odejmij fragmenty krawędzi zasłonięte przez okna leżące wyżej.
            let edgeY = frame.maxY
            var segments: [ClosedRange<CGFloat>] = [frame.minX...frame.maxX]
            for cover in covering where cover.minY < edgeY - 1 && cover.maxY > edgeY + 1 {
                segments = segments.flatMap { subtract(cover.minX...cover.maxX, from: $0) }
            }
            let widest = segments.max { ($0.upperBound - $0.lowerBound) < ($1.upperBound - $1.lowerBound) }
            if let widest, widest.upperBound - widest.lowerBound >= minimumWidth {
                result.append(Perch(windowID: CGWindowID(number), windowFrame: frame,
                                    minX: widest.lowerBound, maxX: widest.upperBound))
            }
        }
        return result
    }

    private static func subtract(_ cut: ClosedRange<CGFloat>, from segment: ClosedRange<CGFloat>) -> [ClosedRange<CGFloat>] {
        guard cut.overlaps(segment) else { return [segment] }
        var out: [ClosedRange<CGFloat>] = []
        if cut.lowerBound > segment.lowerBound { out.append(segment.lowerBound...cut.lowerBound) }
        if cut.upperBound < segment.upperBound { out.append(cut.upperBound...segment.upperBound) }
        return out
    }
}
