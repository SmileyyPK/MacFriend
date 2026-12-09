import AppKit

/// Grawitacja, podłoga, ściany ekranu i lądowanie na oknach.
/// Pozycja smoczka = punkt między stopami (`foot`) w globalnych współrzędnych AppKit.
enum PetPhysics {
    /// Przyspieszenie ziemskie w pt/s² (kreskówkowo „miękkie”).
    static let gravity: CGFloat = 2300

    /// Granice ruchu na jednym ekranie.
    struct Bounds {
        let screenFrame: CGRect
        let visible: CGRect
        let minX: CGFloat
        let maxX: CGFloat
        /// Podłoga = dolna krawędź `visibleFrame` (nad Dockiem).
        let floor: CGFloat
        /// Najwyższa pozycja stóp, przy której cały smoczek mieści się pod paskiem menu.
        let ceiling: CGFloat
    }

    static func screen(containing point: CGPoint) -> NSScreen {
        let screens = NSScreen.screens
        if let screen = screens.first(where: { $0.frame.contains(point) }) { return screen }
        if let nearest = screens.min(by: { distance(point, $0.frame) < distance(point, $1.frame) }) { return nearest }
        return NSScreen.main ?? NSScreen.screens[0]
    }

    static func bounds(on screen: NSScreen, size: CGFloat) -> Bounds {
        let visible = screen.visibleFrame
        let half = size * 0.32
        return Bounds(screenFrame: screen.frame,
                      visible: visible,
                      minX: visible.minX + half,
                      maxX: max(visible.minX + half, visible.maxX - half),
                      floor: visible.minY,
                      ceiling: max(visible.minY, visible.maxY - size * 0.98))
    }

    static func bounds(for point: CGPoint, size: CGFloat) -> Bounds {
        bounds(on: screen(containing: point), size: size)
    }

    private static func distance(_ p: CGPoint, _ r: CGRect) -> CGFloat {
        let dx = max(r.minX - p.x, 0, p.x - r.maxX)
        let dy = max(r.minY - p.y, 0, p.y - r.maxY)
        return hypot(dx, dy)
    }

    // MARK: - Lot

    struct AirState {
        var position: CGPoint
        var velocity: CGVector
        var bounced = false
    }

    enum StepResult {
        case flying
        case bounced(impact: CGFloat)
        case landed(impact: CGFloat)
        case landedOnPerch(Perch, impact: CGFloat)
    }

    /// Jeden krok symulacji spadania/rzutu.
    static func step(_ s: inout AirState, dt: CGFloat, bounds b: Bounds,
                     perches: [Perch], ignoring ignored: CGWindowID?, size: CGFloat) -> StepResult {
        let previous = s.position
        s.velocity.dy -= gravity * dt
        s.velocity.dx *= pow(0.6, dt) // lekki opór powietrza
        s.position.x += s.velocity.dx * dt
        s.position.y += s.velocity.dy * dt

        // Ściany ekranu — miękkie odbicie.
        if s.position.x < b.minX { s.position.x = b.minX; s.velocity.dx = abs(s.velocity.dx) * 0.4 }
        if s.position.x > b.maxX { s.position.x = b.maxX; s.velocity.dx = -abs(s.velocity.dx) * 0.4 }
        if s.position.y > b.ceiling { s.position.y = b.ceiling; s.velocity.dy = min(0, s.velocity.dy) }

        // Lądowanie na górnej krawędzi okna (tylko gdy spada i przecina krawędź).
        if s.velocity.dy < 0 {
            for perch in perches where perch.windowID != ignored {
                guard previous.y >= perch.top - 0.5, s.position.y <= perch.top,
                      s.position.x >= perch.minX + size * 0.2, s.position.x <= perch.maxX - size * 0.2,
                      perch.top + size * 0.98 <= b.visible.maxY else { continue }
                let impact = -s.velocity.dy
                s.position.y = perch.top
                return .landedOnPerch(perch, impact: impact)
            }
        }

        // Podłoga: jedno miękkie odbicie przy mocnym uderzeniu, potem lądowanie.
        if s.position.y <= b.floor {
            s.position.y = b.floor
            let impact = -s.velocity.dy
            if !s.bounced && impact > 650 {
                s.bounced = true
                s.velocity.dy = impact * 0.28
                s.velocity.dx *= 0.6
                return .bounced(impact: impact)
            }
            return .landed(impact: impact)
        }
        return .flying
    }

    /// Prędkość początkowa skoku po paraboli z `a` do `b` w czasie `duration`.
    static func jumpVelocity(from a: CGPoint, to b: CGPoint, duration t: CGFloat) -> CGVector {
        CGVector(dx: (b.x - a.x) / t, dy: (b.y - a.y + 0.5 * gravity * t * t) / t)
    }
}
