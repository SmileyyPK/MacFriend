import SwiftUI

extension DragonPaths {
    /// Krótki, zwężający się ogonek wychodzący zza ciała w lewo.
    static func tail(_ g: DragonGeometry) -> Path {
        let e = g.tailEnd
        var p = Path()
        p.move(to: P(35, 82))
        p.addCurve(to: P(e.x, e.y - 1.2), control1: P(27, 82.5), control2: P(e.x + 5, e.y + 6))
        p.addLine(to: P(e.x + 1, e.y + 1.4))
        p.addCurve(to: P(39, 93.5), control1: P(e.x + 9, e.y + 13), control2: P(27, 95))
        p.closeSubpath()
        return p
    }

    /// Kropla płomienia narysowana wokół (0,0), czubkiem do góry.
    static func flameDrop(scale s: CGFloat) -> Path {
        var p = Path()
        p.move(to: P(0, -10 * s))
        p.addCurve(to: P(0, 3 * s), control1: P(7 * s, -3 * s), control2: P(5.5 * s, 3 * s))
        p.addCurve(to: P(0, -10 * s), control1: P(-5.5 * s, 3 * s), control2: P(-7 * s, -3 * s))
        p.closeSubpath()
        return p
    }

    /// Serduszko wokół (0,0); `s` ≈ połowa szerokości.
    static func heart(size s: CGFloat) -> Path {
        var p = Path()
        p.move(to: P(0, s * 0.9))
        p.addCurve(to: P(-s, -s * 0.2), control1: P(-s * 0.55, s * 0.55), control2: P(-s, s * 0.2))
        p.addCurve(to: P(0, -s * 0.45), control1: P(-s, -s * 0.85), control2: P(-s * 0.15, -s * 0.9))
        p.addCurve(to: P(s, -s * 0.2), control1: P(s * 0.15, -s * 0.9), control2: P(s, -s * 0.85))
        p.addCurve(to: P(0, s * 0.9), control1: P(s, s * 0.2), control2: P(s * 0.55, s * 0.55))
        p.closeSubpath()
        return p
    }

    /// Grot (strzałka) wokół (0,0), czubkiem do góry.
    static func arrowTip() -> Path {
        var p = Path()
        p.move(to: P(0, -9))
        p.addLine(to: P(5.5, 1.5))
        p.addQuadCurve(to: P(-5.5, 1.5), control: P(0, -2.5))
        p.closeSubpath()
        return p
    }

    static func tailTip(_ g: DragonGeometry) -> Path {
        let e = g.tailEnd
        switch g.a.tailTip {
        case .flame: return flameDrop(scale: 0.95).placed(at: P(e.x - 1.2, e.y - 1.6), rotation: -35)
        case .heart: return heart(size: 4.8).placed(at: P(e.x - 2.6, e.y - 2.2), rotation: -25)
        case .ball: return .dot(P(e.x - 1.6, e.y - 1.6), 4.2)
        case .arrow: return arrowTip().placed(at: P(e.x - 0.8, e.y - 1.2), rotation: -40)
        }
    }

    static func innerFlame(_ g: DragonGeometry) -> Path {
        let e = g.tailEnd
        return flameDrop(scale: 0.5).placed(at: P(e.x - 1.0, e.y - 0.6), rotation: -35)
    }
}

extension DragonPainter {
    /// Sam ogonek (bez końcówki).
    func drawTailBody(_ g: DragonGeometry) {
        fill(DragonPaths.tail(g), g.a.bodyColor.color, outline: g.a.bodyColor.shaded(-0.32).color)
    }

    /// Końcówka ogona; płomyk można powiększyć (`flameScale`) wokół końca ogona.
    func drawTailTip(_ g: DragonGeometry, flameScale: CGFloat = 1) {
        let a = g.a
        let e = g.tailEnd
        if a.tailTip == .flame {
            fill(DragonPaths.tailTip(g).scaled(flameScale, around: e), a.flameColor.color,
                 outline: a.flameColor.shaded(-0.25).color, width: 0.8)
            fill(DragonPaths.innerFlame(g).scaled(flameScale, around: e), Color(red: 1, green: 0.9, blue: 0.5))
        } else {
            fill(DragonPaths.tailTip(g), a.flameColor.color, outline: a.flameColor.shaded(-0.3).color, width: 0.9)
        }
    }

    func drawTail(_ g: DragonGeometry, flameScale: CGFloat) {
        drawTailBody(g)
        drawTailTip(g, flameScale: flameScale)
    }
}
