import SwiftUI

// Wszystkie części smoczka rysujemy w przestrzeni projektowej 100×100
// (oś Y w dół, smoczek patrzy w prawo, stopy na wysokości ~97).
// `DragonView` skaluje je do faktycznego rozmiaru w jednym `Canvas`.

/// Skrót do tworzenia punktu w przestrzeni projektowej.
func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

/// Przestrzeń nazw dla funkcji budujących ścieżki części smoczka.
enum DragonPaths {}

/// Maluje części smoczka w jednym `Canvas`. Kontekst jest już przeskalowany
/// do jednostek projektowych, więc grubości linii też podajemy w tych jednostkach.
struct DragonPainter {
    var ctx: GraphicsContext

    /// Wypełniona część z opcjonalnym konturem.
    func fill(_ path: Path, _ color: Color, outline: Color? = nil, width: CGFloat = 1.2) {
        ctx.fill(path, with: .color(color))
        if let outline {
            line(path, outline, width: width)
        }
    }

    /// Sama linia (paski, zamknięte oczy, uśmiech).
    func line(_ path: Path, _ color: Color, width: CGFloat = 1.2) {
        ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// Linie przycięte do kształtu (np. paski tylko na brzuszku).
    func line(_ path: Path, _ color: Color, width: CGFloat, clippedTo clip: Path) {
        var clipped = ctx
        clipped.clip(to: clip)
        clipped.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
}

extension Path {
    static func oval(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2))
    }

    static func dot(_ c: CGPoint, _ r: CGFloat) -> Path { oval(c, r, r) }

    /// Odbicie lustrzane względem pionowej osi x = 50.
    func mirroredX() -> Path {
        applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 100, ty: 0))
    }

    func rotated(_ degrees: CGFloat, around c: CGPoint) -> Path {
        applying(CGAffineTransform(translationX: c.x, y: c.y)
            .rotated(by: degrees * .pi / 180)
            .translatedBy(x: -c.x, y: -c.y))
    }

    /// Przenosi ścieżkę narysowaną wokół (0,0) w punkt `c`, z obrotem.
    func placed(at c: CGPoint, rotation degrees: CGFloat = 0) -> Path {
        applying(CGAffineTransform(translationX: c.x, y: c.y).rotated(by: degrees * .pi / 180))
    }

    func scaled(_ factor: CGFloat, around c: CGPoint) -> Path {
        applying(CGAffineTransform(translationX: c.x, y: c.y).scaledBy(x: factor, y: factor).translatedBy(x: -c.x, y: -c.y))
    }
}

/// Położenie najważniejszych punktów smoczka wynikające z jego proporcji.
struct DragonGeometry {
    let a: DragonAppearance
    /// Przesunięcie rysów twarzy w prawo (lekki widok 3/4).
    var faceShift: CGFloat = 1.6

    init(_ appearance: DragonAppearance) {
        a = appearance
    }

    /// Skala głowy: „duża głowa” to 108% bazowego rozmiaru × suwak z edytora.
    var hs: CGFloat { CGFloat(a.headSize) * 1.08 }
    var plump: CGFloat { CGFloat(a.plumpness) }

    var headCenter: CGPoint { P(50, 55 - 21 * hs) }
    var headRX: CGFloat { 25 * hs }
    var headRY: CGFloat { 21.5 * hs }

    /// Punkt względem środka głowy (skaluje się z głową).
    func head(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint {
        P(headCenter.x + dx * hs, headCenter.y + dy * hs)
    }

    /// Punkt rysów twarzy (z przesunięciem 3/4).
    func face(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint {
        head(dx + faceShift, dy)
    }

    var eyeRadius: CGFloat { 5.4 * CGFloat(a.eyeSize) * hs }
    var leftEye: CGPoint { face(-9.5, -1) }
    var rightEye: CGPoint { face(9.5, -1) }

    var bodyTop: CGFloat { 50 }
    var neckY: CGFloat { headCenter.y + 19.5 * hs }

    var wingAttach: CGPoint { P(50 + 12 * plump.squareRoot(), 61) }

    var tailEnd: CGPoint {
        let length = CGFloat(a.tailLength)
        return P(34 - 23 * length, 79 - 8 * length)
    }
}
