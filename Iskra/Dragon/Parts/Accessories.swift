import SwiftUI

/// Kolory zimowego kompletu (szalik i czapka) z dodatków sezonowych.
private let winterRed = RGBA(hex: 0xD64545)
private let winterCream = RGBA(hex: 0xFFF6E8)

extension DragonPaths {
    // MARK: Szalik

    static func scarfBand(_ g: DragonGeometry) -> Path {
        let y = g.neckY
        let hw = 13 * g.plump.squareRoot() + 4.5
        return Path(roundedRect: CGRect(x: 50 - hw, y: y - 3.4, width: hw * 2, height: 6.8), cornerRadius: 3.4)
    }

    static func scarfEnd(_ g: DragonGeometry) -> Path {
        let y = g.neckY
        return Path(roundedRect: CGRect(x: 55, y: y, width: 6.4, height: 13), cornerRadius: 2.4)
            .rotated(-10, around: P(58, y))
    }

    static func scarfStripes(_ g: DragonGeometry) -> Path {
        let y = g.neckY
        var p = Path()
        for dy in [CGFloat(5.5), 9.5] {
            p.move(to: P(55.8, y + dy))
            p.addLine(to: P(60.6, y + dy))
        }
        return p.rotated(-10, around: P(58, y))
    }

    // MARK: Czapka z pomponem

    static func hatDome(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.move(to: g.head(-18, -12))
        p.addCurve(to: g.head(0, -29), control1: g.head(-17, -24), control2: g.head(-9, -29))
        p.addCurve(to: g.head(18, -12), control1: g.head(9, -29), control2: g.head(17, -24))
        p.closeSubpath()
        return p
    }

    static func hatBand(_ g: DragonGeometry) -> Path {
        let a = g.head(-19, -15.5)
        let b = g.head(19, -9.5)
        return Path(roundedRect: CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y), cornerRadius: 2.6 * g.hs)
    }

    static func pompom(_ g: DragonGeometry) -> Path {
        .dot(g.head(0, -29.5), 4.4 * g.hs)
    }

    // MARK: Szlafmyca (piżamka) i czapeczka urodzinowa

    /// Długa, miękka czapka opadająca na bok, z pomponem na końcu.
    static func nightcap(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.move(to: g.head(-19, -12))
        p.addCurve(to: g.head(4, -30), control1: g.head(-18, -25), control2: g.head(-8, -31))
        p.addCurve(to: g.head(27, -17), control1: g.head(14, -30), control2: g.head(23, -25))
        p.addCurve(to: g.head(17, -17), control1: g.head(24, -19), control2: g.head(20, -21))
        p.addCurve(to: g.head(18, -12), control1: g.head(15, -15), control2: g.head(17, -13))
        p.closeSubpath()
        return p
    }

    static func nightcapStripes(_ g: DragonGeometry) -> Path {
        var p = Path()
        let stripes: [((CGFloat, CGFloat), (CGFloat, CGFloat), (CGFloat, CGFloat))] = [
            ((-13.5, -23.5), (-6, -19), (-1, -27.5)), ((2, -29.5), (8, -24), (12, -28.5))
        ]
        for (a, b, c) in stripes {
            p.move(to: g.head(a.0, a.1))
            p.addQuadCurve(to: g.head(c.0, c.1), control: g.head(b.0, b.1))
        }
        return p
    }

    static func nightcapBand(_ g: DragonGeometry) -> Path {
        let a = g.head(-20, -15)
        let b = g.head(19, -10)
        return Path(roundedRect: CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y), cornerRadius: 2.5 * g.hs)
    }

    static func nightcapPompom(_ g: DragonGeometry) -> Path {
        .dot(g.head(26, -14.5), 3.8 * g.hs)
    }

    /// Stożek z kropkami i pomponem, przekrzywiony na bok.
    static func partyHat(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.move(to: g.head(-12.5, -17))
        p.addLine(to: g.head(1, -44))
        p.addLine(to: g.head(12.5, -17))
        p.addQuadCurve(to: g.head(-12.5, -17), control: g.head(0, -14))
        p.closeSubpath()
        return p.rotated(12, around: g.head(0, -18))
    }

    static func partyHatDots(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.addPath(.dot(g.head(-4, -22), 1.6 * g.hs))
        p.addPath(.dot(g.head(4, -26), 1.6 * g.hs))
        p.addPath(.dot(g.head(-1, -33), 1.5 * g.hs))
        return p.rotated(12, around: g.head(0, -18))
    }

    static func partyHatPompom(_ g: DragonGeometry) -> Path {
        Path.dot(g.head(1, -44), 3.4 * g.hs).rotated(12, around: g.head(0, -18))
    }

    // MARK: Korona, kokardka, kwiatek, listek

    static func crown(_ g: DragonGeometry, raised: Bool) -> Path {
        let base = g.head(0, raised ? -30 : -20)
        let w = 9 * g.hs
        let h = 9 * g.hs
        var p = Path()
        p.move(to: P(base.x - w, base.y))
        p.addLine(to: P(base.x - w, base.y - h * 0.65))
        p.addLine(to: P(base.x - w * 0.5, base.y - h * 0.3))
        p.addLine(to: P(base.x, base.y - h))
        p.addLine(to: P(base.x + w * 0.5, base.y - h * 0.3))
        p.addLine(to: P(base.x + w, base.y - h * 0.65))
        p.addLine(to: P(base.x + w, base.y))
        p.closeSubpath()
        return p
    }

    static func crownGems(_ g: DragonGeometry, raised: Bool) -> Path {
        let base = g.head(0, raised ? -30 : -20)
        var p = Path()
        p.addPath(.dot(P(base.x, base.y - 2.6 * g.hs), 1.3 * g.hs))
        p.addPath(.dot(P(base.x - 5.2 * g.hs, base.y - 2.2 * g.hs), 0.9 * g.hs))
        p.addPath(.dot(P(base.x + 5.2 * g.hs, base.y - 2.2 * g.hs), 0.9 * g.hs))
        return p
    }

    static func bowLoops(_ g: DragonGeometry) -> Path {
        let k = g.head(16, -18)
        var p = Path()
        p.addPath(Path.oval(P(k.x - 4.4, k.y), 4.8, 3.3).rotated(-22, around: P(k.x - 4.4, k.y)))
        p.addPath(Path.oval(P(k.x + 4.4, k.y), 4.8, 3.3).rotated(22, around: P(k.x + 4.4, k.y)))
        return p
    }

    static func bowKnot(_ g: DragonGeometry) -> Path {
        .dot(g.head(16, -18), 2.1)
    }

    static func flowerPetals(_ g: DragonGeometry) -> Path {
        let c = g.head(15, -21)
        var p = Path()
        for i in 0..<5 {
            let angle = CGFloat(i) / 5 * 2 * .pi - .pi / 2
            p.addPath(.dot(P(c.x + cos(angle) * 2.9, c.y + sin(angle) * 2.9), 2.5))
        }
        return p
    }

    static func flowerCenter(_ g: DragonGeometry) -> Path {
        .dot(g.head(15, -21), 1.8)
    }

    static func leaf(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.move(to: P(0, -6.5))
        p.addQuadCurve(to: P(0, 6.5), control: P(6.5, 0))
        p.addQuadCurve(to: P(0, -6.5), control: P(-6.5, 0))
        p.closeSubpath()
        return p.placed(at: g.head(-5, -22), rotation: 35)
    }

    static func leafVein(_ g: DragonGeometry) -> Path {
        var p = Path()
        p.move(to: P(0, -5))
        p.addLine(to: P(0, 8))
        return p.placed(at: g.head(-5, -22), rotation: 35)
    }

    // MARK: Okulary

    static func glassesRims(_ g: DragonGeometry) -> Path {
        let r = g.eyeRadius * 1.3 + 0.8
        var p = Path()
        p.addPath(.dot(g.leftEye, r))
        p.addPath(.dot(g.rightEye, r))
        return p
    }

    static func glassesBridge(_ g: DragonGeometry) -> Path {
        let r = g.eyeRadius * 1.3 + 0.8
        let l = g.leftEye, rt = g.rightEye
        var p = Path()
        p.move(to: P(l.x + r, l.y - 0.5))
        p.addQuadCurve(to: P(rt.x - r, rt.y - 0.5), control: P((l.x + rt.x) / 2, l.y - 3))
        p.move(to: P(l.x - r, l.y - 1))
        p.addLine(to: P(l.x - r - 3.5, l.y - 2.5))
        p.move(to: P(rt.x + r, rt.y - 1))
        p.addLine(to: P(rt.x + r + 3.5, rt.y - 2.5))
        return p
    }
}

extension DragonPainter {
    /// Szalik: własny (z edytora) albo zimowy (sezonowy, czerwony w paski).
    func drawScarf(_ g: DragonGeometry, winter: Bool) {
        let color = winter ? winterRed : g.a.scarfColor
        let stripe = winter ? winterCream : g.a.scarfColor.shaded(0.35)
        let outline = color.shaded(-0.3).color
        fill(DragonPaths.scarfEnd(g), color.color, outline: outline, width: 0.9)
        line(DragonPaths.scarfStripes(g), stripe.color, width: 1.3)
        fill(DragonPaths.scarfBand(g), color.color, outline: outline, width: 0.9)
    }

    /// Wszystko, co nosi się na głowie: czapka, korona, kokardka, kwiatek, listek.
    func drawHeadwear(_ g: DragonGeometry, extras: SeasonalExtras) {
        let a = g.a
        // Jedna czapka naraz: urodzinowa > szlafmyca > czapka z edytora albo zimowa.
        if extras.partyHat || extras.nightcap {
            drawEventHat(g, party: extras.partyHat)
            if extras.flower {
                fill(DragonPaths.flowerPetals(g), Color(red: 1, green: 0.62, blue: 0.78),
                     outline: Color(red: 0.85, green: 0.4, blue: 0.58), width: 0.6)
                fill(DragonPaths.flowerCenter(g), Color(red: 1, green: 0.85, blue: 0.3))
            }
            return
        }
        let showHat = a.hat || extras.winterOutfit
        let hatColor = a.hat ? a.hatColor : winterRed
        let bandColor = a.hat ? a.hatColor.shaded(0.4) : winterCream
        if extras.leaf {
            let vein = Color(red: 0.6, green: 0.32, blue: 0.1)
            fill(DragonPaths.leaf(g), Color(red: 0.86, green: 0.5, blue: 0.17), outline: vein, width: 0.8)
            line(DragonPaths.leafVein(g), vein, width: 0.7)
        }
        if showHat {
            fill(DragonPaths.hatDome(g), hatColor.color, outline: hatColor.shaded(-0.3).color)
            fill(DragonPaths.hatBand(g), bandColor.color, outline: bandColor.shaded(-0.25).color, width: 0.9)
            fill(DragonPaths.pompom(g), winterCream.color, outline: winterCream.shaded(-0.25).color, width: 0.9)
        }
        if a.crown {
            fill(DragonPaths.crown(g, raised: showHat), a.crownColor.color, outline: a.crownColor.shaded(-0.35).color, width: 0.9)
            fill(DragonPaths.crownGems(g, raised: showHat), Color(red: 0.9, green: 0.25, blue: 0.35))
        }
        if a.bow {
            fill(DragonPaths.bowLoops(g), a.bowColor.color, outline: a.bowColor.shaded(-0.3).color, width: 0.9)
            fill(DragonPaths.bowKnot(g), a.bowColor.shaded(-0.1).color, outline: a.bowColor.shaded(-0.3).color, width: 0.9)
        }
        if extras.flower {
            fill(DragonPaths.flowerPetals(g), Color(red: 1, green: 0.62, blue: 0.78),
                 outline: Color(red: 0.85, green: 0.4, blue: 0.58), width: 0.6)
            fill(DragonPaths.flowerCenter(g), Color(red: 1, green: 0.85, blue: 0.3))
        }
    }

    /// Szlafmyca (granatowa w jasne paski) albo czapeczka urodzinowa (czerwona w złote kropki).
    func drawEventHat(_ g: DragonGeometry, party: Bool) {
        if party {
            let red = RGBA(hex: 0xFF2A3D), gold = RGBA(hex: 0xFFD54A)
            fill(DragonPaths.partyHat(g), red.color, outline: red.shaded(-0.35).color, width: 0.9)
            fill(DragonPaths.partyHatDots(g), gold.color)
            fill(DragonPaths.partyHatPompom(g), gold.color, outline: gold.shaded(-0.3).color, width: 0.8)
        } else {
            let navy = RGBA(hex: 0x3B4A8C), stripe = RGBA(hex: 0xC9D3FF)
            fill(DragonPaths.nightcap(g), navy.color, outline: navy.shaded(-0.35).color, width: 0.9)
            line(DragonPaths.nightcapStripes(g), stripe.color, width: 1.6)
            fill(DragonPaths.nightcapBand(g), stripe.color, outline: stripe.shaded(-0.3).color, width: 0.9)
            fill(DragonPaths.nightcapPompom(g), winterCream.color, outline: winterCream.shaded(-0.25).color, width: 0.9)
        }
    }

    /// Okulary z edytora albo letnie okularki przeciwsłoneczne.
    func drawGlasses(_ g: DragonGeometry, sun: Bool) {
        let frame = g.a.glasses ? g.a.glassesColor.color : Color(red: 0.17, green: 0.17, blue: 0.2)
        let lens = sun ? Color(red: 0.12, green: 0.12, blue: 0.16).opacity(0.88) : Color.white.opacity(0.18)
        fill(DragonPaths.glassesRims(g), lens, outline: frame, width: 1.4)
        line(DragonPaths.glassesBridge(g), frame, width: 1.3)
    }
}
