import SwiftUI

extension DragonPaths {
    /// Krótki, zaokrąglony różek narysowany wokół (0,0), czubkiem do góry.
    private static func roundedHorn(length l: CGFloat, width w: CGFloat) -> Path {
        var p = Path()
        p.move(to: P(-w, 0))
        p.addCurve(to: P(-w * 0.3, -l + w * 0.35), control1: P(-w, -l * 0.55), control2: P(-w * 0.65, -l + w * 0.25))
        p.addQuadCurve(to: P(w * 0.3, -l + w * 0.35), control: P(0, -l - w * 0.25))
        p.addCurve(to: P(w, 0), control1: P(w * 0.65, -l + w * 0.25), control2: P(w, -l * 0.55))
        p.addQuadCurve(to: P(-w, 0), control: P(0, w * 0.6))
        p.closeSubpath()
        return p
    }

    /// Prawy różek wybranego rodzaju (lewy = odbicie lustrzane). Dla jednorożca — jeden róg.
    static func rightHorn(_ g: DragonGeometry) -> Path {
        let k = CGFloat(g.a.hornLength) * g.hs
        switch g.a.hornStyle {
        case .none:
            return Path()
        case .short:
            return roundedHorn(length: 9 * k, width: 3.8 * g.hs)
                .placed(at: g.head(10.5, -18.5), rotation: 22)
        case .curled:
            let b = g.head(9.5, -18)
            func q(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { P(b.x + dx * k, b.y + dy * k) }
            var p = Path()
            p.move(to: b)
            p.addCurve(to: q(6.5, -9), control1: q(0.5, -6.5), control2: q(2.5, -9.5))
            p.addCurve(to: q(8.5, -2.5), control1: q(10.5, -8.5), control2: q(11, -4))
            p.addCurve(to: q(5.2, -4.2), control1: q(7, -1.4), control2: q(5, -2.6))
            return p.strokedPath(StrokeStyle(lineWidth: 4.2 * g.hs, lineCap: .round, lineJoin: .round))
        case .unicorn:
            let l = 15 * k
            let w = 4 * g.hs
            var p = Path()
            p.move(to: P(-w, 0))
            p.addQuadCurve(to: P(-0.8, -l + 1.2), control: P(-w * 0.55, -l * 0.5))
            p.addQuadCurve(to: P(0.8, -l + 1.2), control: P(0, -l - 0.6))
            p.addQuadCurve(to: P(w, 0), control: P(w * 0.55, -l * 0.5))
            p.addQuadCurve(to: P(-w, 0), control: P(0, w * 0.6))
            p.closeSubpath()
            return p.placed(at: g.head(0, -20.5))
        }
    }

    /// Spiralne paski na rogu jednorożca.
    static func unicornStripes(_ g: DragonGeometry) -> Path {
        let k = CGFloat(g.a.hornLength) * g.hs
        let l = 15 * k
        let w = 4 * g.hs
        var p = Path()
        for t in [CGFloat(0.22), 0.45, 0.67] {
            let half = w * (1 - t) * 0.85
            p.move(to: P(-half, -l * t + 1.2))
            p.addLine(to: P(half, -l * t - 1.4))
        }
        return p.placed(at: g.head(0, -20.5))
    }
}

extension DragonPainter {
    func drawHorns(_ g: DragonGeometry) {
        let a = g.a
        let color = a.hornColor.color
        let outline = a.hornColor.shaded(-0.35).color
        let horn = DragonPaths.rightHorn(g)
        switch a.hornStyle {
        case .none:
            break
        case .unicorn:
            fill(horn, color, outline: outline)
            line(DragonPaths.unicornStripes(g), a.hornColor.shaded(-0.22).color, width: 0.9)
        case .short, .curled:
            fill(horn, color, outline: outline)
            fill(horn.mirroredX(), color, outline: outline)
        }
    }
}
