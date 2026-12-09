import SwiftUI

extension DragonPaths {
    static func head(_ g: DragonGeometry) -> Path {
        .oval(g.headCenter, g.headRX, g.headRY)
    }

    static func muzzle(_ g: DragonGeometry) -> Path {
        .oval(g.face(0, 9), 12 * g.hs, 7.4 * g.hs)
    }

    static func nostrils(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.addPath(.oval(g.face(-3.4, 7), 0.95 * g.hs, 0.75 * g.hs))
        p.addPath(.oval(g.face(3.4, 7), 0.95 * g.hs, 0.75 * g.hs))
        return p
    }

    static func blush(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.addPath(.oval(g.face(-15, 5.5), 4.3 * g.hs, 2.6 * g.hs))
        p.addPath(.oval(g.face(15, 5.5), 4.3 * g.hs, 2.6 * g.hs))
        return p
    }

    static func freckles(_ g: DragonGeometry) -> Path {
        var p = Path()
        let spots: [(CGFloat, CGFloat)] = [(-17, 2.4), (-14.4, 1.6), (-12.6, 3.2)]
        for (dx, dy) in spots {
            p.addPath(.dot(g.face(dx, dy), 0.6 * g.hs))
            p.addPath(.dot(g.face(-dx, dy), 0.6 * g.hs))
        }
        return p
    }

    /// Buzia zależna od nastroju. `filled` = otwarta (wypełniona), inaczej linia.
    static func mouth(_ g: DragonGeometry, mood: DragonPose.Mood) -> (path: Path, filled: Bool) {
        var p = Path()
        switch mood {
        case .happy:
            p.move(to: g.face(-4.6, 10.4))
            p.addQuadCurve(to: g.face(4.6, 10.4), control: g.face(0, 17.5))
            p.closeSubpath()
            return (p, true)
        case .yawning:
            return (.oval(g.face(0, 12.6), 3.4 * g.hs, 4.6 * g.hs), true)
        case .surprised:
            return (.dot(g.face(0, 12.2), 1.9 * g.hs), true)
        case .sleeping:
            p.move(to: g.face(-2, 12))
            p.addQuadCurve(to: g.face(2, 12), control: g.face(0, 12.9))
            return (p, false)
        case .sleepy:
            p.move(to: g.face(-3.2, 11.3))
            p.addQuadCurve(to: g.face(3.2, 11.3), control: g.face(0, 13))
            return (p, false)
        case .normal:
            p.move(to: g.face(-4, 10.8))
            p.addQuadCurve(to: g.face(4, 10.8), control: g.face(0, 14.5))
            return (p, false)
        }
    }

    /// Dwa malutkie kiełki.
    static func fangs(_ g: DragonGeometry, mood: DragonPose.Mood) -> Path {
        let y: CGFloat = mood == .happy ? 10.5 : 11.6
        var p = Path()
        for dx in [CGFloat(-2.6), 2.6] {
            p.move(to: g.face(dx - 1.1, y - 0.5))
            p.addLine(to: g.face(dx + 1.1, y - 0.5))
            p.addLine(to: g.face(dx, y + 1.9))
            p.closeSubpath()
        }
        return p
    }
}

extension DragonPainter {
    func drawHead(_ g: DragonGeometry, mood: DragonPose.Mood) {
        let a = g.a
        let outline = a.bodyColor.shaded(-0.32).color
        let mouth = DragonPaths.mouth(g, mood: mood)
        fill(DragonPaths.head(g), a.bodyColor.color, outline: outline)
        fill(DragonPaths.muzzle(g), a.bodyColor.shaded(0.22).color)
        if a.blush {
            fill(DragonPaths.blush(g), Color(red: 1, green: 0.47, blue: 0.55).opacity(0.5))
        }
        if a.freckles {
            fill(DragonPaths.freckles(g), a.bodyColor.shaded(-0.4).color.opacity(0.7))
        }
        fill(DragonPaths.nostrils(g), outline)
        if mouth.filled {
            fill(mouth.path, Color(red: 0.45, green: 0.16, blue: 0.18), outline: outline, width: 0.9)
        } else {
            line(mouth.path, outline, width: 1.3)
        }
        if a.fangs && [.normal, .happy, .sleepy].contains(mood) {
            fill(DragonPaths.fangs(g, mood: mood), .white, outline: outline, width: 0.5)
        }
    }
}
