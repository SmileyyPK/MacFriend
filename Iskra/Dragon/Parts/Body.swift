import SwiftUI

extension DragonPaths {
    /// Pulchne ciało w kształcie gruszki.
    static func body(_ g: DragonGeometry) -> Path {
        let p = g.plump
        let top = g.bodyTop
        let bottom: CGFloat = 94.5
        let wb = 21.5 * p          // połowa szerokości na dole
        let wt = 13 * p.squareRoot() // połowa szerokości u góry
        var path = Path()
        path.move(to: P(50, top))
        path.addCurve(to: P(50 + wb, 81), control1: P(50 + wt + 4, top), control2: P(50 + wb, top + 15))
        path.addCurve(to: P(50, bottom), control1: P(50 + wb, 91), control2: P(50 + wb * 0.55, bottom))
        path.addCurve(to: P(50 - wb, 81), control1: P(50 - wb * 0.55, bottom), control2: P(50 - wb, 91))
        path.addCurve(to: P(50, top), control1: P(50 - wb, top + 15), control2: P(50 - wt - 4, top))
        path.closeSubpath()
        return path
    }

    static func belly(_ g: DragonGeometry) -> Path {
        .oval(P(50, 79), 13.5 * g.plump, 13.8)
    }

    /// Poziome, lekko wygięte paski na brzuszku.
    static func bellyStripes(_ g: DragonGeometry) -> Path {
        var path = Path()
        for y in stride(from: CGFloat(70), through: 90, by: 4.6) {
            path.move(to: P(28, y))
            path.addQuadCurve(to: P(72, y), control: P(50, y + 2.6))
        }
        return path
    }

    /// Prawa łapka (lewa = odbicie lustrzane).
    static func arm(_ g: DragonGeometry, raised: Bool) -> Path {
        // W spoczynku łapka leży na boku brzuszka, uniesiona — odstaje w górę.
        let x = 50 + 13.5 * g.plump
        let c = raised ? P(x + 3, 63) : P(x, 69.5)
        return Path.oval(c, 3.4, 5.6).rotated(raised ? -35 : 28, around: c)
    }

    static func foot(center c: CGPoint, sitting: Bool) -> Path {
        .oval(c, sitting ? 7.2 : 6.6, sitting ? 4.1 : 3.9)
    }
}

extension DragonPainter {
    func drawBody(_ g: DragonGeometry, armsUp: Bool) {
        let a = g.a
        let outline = a.bodyColor.shaded(-0.32).color
        let arm = DragonPaths.arm(g, raised: armsUp)
        fill(DragonPaths.body(g), a.bodyColor.color, outline: outline)
        fill(DragonPaths.belly(g), a.bellyColor.color)
        if a.bellyStripes {
            line(DragonPaths.bellyStripes(g), a.bellyColor.shaded(-0.16).color, width: 1.1, clippedTo: DragonPaths.belly(g))
        }
        fill(arm, a.bodyColor.color, outline: outline)
        fill(arm.mirroredX(), a.bodyColor.color, outline: outline)
    }

    func drawFoot(_ g: DragonGeometry, center: CGPoint, sitting: Bool, rotation: CGFloat = 0) {
        let path = DragonPaths.foot(center: center, sitting: sitting).rotated(rotation, around: P(center.x, center.y - 6))
        fill(path, g.a.bodyColor.shaded(-0.06).color, outline: g.a.bodyColor.shaded(-0.32).color)
    }

    /// Nóżki: kroki przy chodzeniu, wysunięte przy siedzeniu, machanie (`swing` -1…1) gdy trzymany.
    func drawFeet(_ g: DragonGeometry, pose: DragonPose, swing: CGFloat) {
        let (left, right) = Self.feetCenters(pose)
        drawFoot(g, center: left, sitting: pose.sitting, rotation: 12 * swing)
        drawFoot(g, center: right, sitting: pose.sitting, rotation: -12 * swing)
    }

    static func feetCenters(_ pose: DragonPose) -> (CGPoint, CGPoint) {
        if pose.sitting { return (P(37.5, 94.6), P(62.5, 94.6)) }
        var left = P(42, 93.6)
        var right = P(58, 93.6)
        if pose.walking {
            let s = CGFloat(sin(pose.walkPhase))
            let c = CGFloat(cos(pose.walkPhase))
            left.y -= max(0, s) * 3.2
            right.y -= max(0, -s) * 3.2
            left.x += c * 1.5
            right.x -= c * 1.5
        }
        if pose.held {
            left.y += 1.5
            right.y += 1.5
        }
        return (left, right)
    }
}
