import SwiftUI

extension DragonPaths {
    /// Zamknięte, uśmiechnięte oko „^”.
    static func happyEye(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = Path()
        p.move(to: P(c.x - r * 0.8, c.y + r * 0.25))
        p.addQuadCurve(to: P(c.x + r * 0.8, c.y + r * 0.25), control: P(c.x, c.y - r * 0.9))
        return p
    }

    /// Zamknięte, śpiące oko „◡”.
    static func sleepingEye(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = Path()
        p.move(to: P(c.x - r * 0.8, c.y))
        p.addQuadCurve(to: P(c.x + r * 0.8, c.y), control: P(c.x, c.y + r * 0.75))
        return p
    }

    /// Opadająca powieka zakrywająca górną część oka (`amount` 0…1).
    static func eyelid(_ c: CGPoint, _ r: CGFloat, amount: CGFloat) -> Path {
        let lidY = c.y - r + 2 * r * amount
        let rect = Path(CGRect(x: c.x - r - 1, y: c.y - r - 1, width: 2 * r + 2, height: lidY - (c.y - r - 1)))
        return rect.intersection(.dot(c, r + 0.25))
    }
}

/// Duże, okrągłe oczy z dwoma błyskami. Mruganie sterowane z `DragonView`.
extension DragonPainter {
    func drawEyes(_ g: DragonGeometry, mood: DragonPose.Mood, blinking: Bool) {
        drawEye(g, at: g.leftEye, mood: mood, blinking: blinking)
        drawEye(g, at: g.rightEye, mood: mood, blinking: blinking)
    }

    private func drawEye(_ g: DragonGeometry, at c: CGPoint, mood: DragonPose.Mood, blinking: Bool) {
        let r = g.eyeRadius
        let eyeColor = g.a.eyeColor.color
        switch mood {
        case .happy, .yawning:
            line(DragonPaths.happyEye(c, r), eyeColor, width: 1.8)
            return
        case .sleeping:
            line(DragonPaths.sleepingEye(c, r), eyeColor, width: 1.7)
            return
        default:
            break
        }
        if blinking {
            line(DragonPaths.sleepingEye(c, r), eyeColor, width: 1.7)
            return
        }
        let rr = mood == .surprised ? r * 1.12 : r
        fill(.dot(c, rr), eyeColor)
        fill(.dot(P(c.x - rr * 0.3, c.y - rr * 0.34), rr * 0.34), .white)
        fill(.dot(P(c.x + rr * 0.36, c.y + rr * 0.3), rr * 0.16), .white)
        if mood == .sleepy {
            fill(DragonPaths.eyelid(c, rr, amount: 0.48), g.a.bodyColor.color,
                 outline: g.a.bodyColor.shaded(-0.32).color, width: 0.8)
        }
    }
}
