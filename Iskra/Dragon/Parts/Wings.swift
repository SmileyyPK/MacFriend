import SwiftUI

extension DragonPaths {
    /// Prawe, okrągłe skrzydełko-nietoperzowe (z falbankami na dolnej krawędzi).
    static func wing(_ g: DragonGeometry) -> Path {
        let a = g.wingAttach
        let w = CGFloat(g.a.wingSize) * 0.88  // skrzydełka „za małe, by latać”
        func q(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { P(a.x + dx * w, a.y + dy * w) }
        var p = Path()
        p.move(to: q(-1, 2))
        p.addCurve(to: q(21, -17), control1: q(3, -14), control2: q(13, -20))
        p.addQuadCurve(to: q(19.5, -4), control: q(16.5, -10))
        p.addQuadCurve(to: q(11, 1.5), control: q(13, -4))
        p.addQuadCurve(to: q(1, 7), control: q(5, 1))
        p.closeSubpath()
        return p
    }

    /// „Paluszki” skrzydełka.
    static func wingRibs(_ g: DragonGeometry) -> Path {
        let a = g.wingAttach
        let w = CGFloat(g.a.wingSize) * 0.88  // skrzydełka „za małe, by latać”
        func q(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { P(a.x + dx * w, a.y + dy * w) }
        var p = Path()
        p.move(to: q(1, 1.5))
        p.addQuadCurve(to: q(18.5, -5), control: q(10, -6))
        p.move(to: q(1, 2.5))
        p.addLine(to: q(10.5, 0.8))
        return p
    }
}

/// Skrzydełka; `lift` (0…1) = uniesienie o maks. 9°.
extension DragonPainter {
    func drawWing(_ g: DragonGeometry, left: Bool, lift: CGFloat = 0) {
        let a = g.a
        let attach = left ? P(100 - g.wingAttach.x, g.wingAttach.y) : g.wingAttach
        let angle = (left ? 9 : -9) * lift
        let wing = left ? DragonPaths.wing(g).mirroredX() : DragonPaths.wing(g)
        let ribs = left ? DragonPaths.wingRibs(g).mirroredX() : DragonPaths.wingRibs(g)
        fill(wing.rotated(angle, around: attach), a.wingColor.color, outline: a.wingColor.shaded(-0.32).color)
        line(ribs.rotated(angle, around: attach), a.wingColor.shaded(-0.18).color, width: 0.9)
    }

    func drawWings(_ g: DragonGeometry, lift: CGFloat) {
        drawWing(g, left: true, lift: lift)
        drawWing(g, left: false, lift: lift)
    }
}
