import SwiftUI

/// Chwilowa „poza” smoczka — wszystko, co zmienia się w czasie (poza wyglądem).
struct DragonPose: Equatable {
    enum Mood: Equatable {
        case normal, happy, sleepy, sleeping, surprised, yawning
    }

    var mood: Mood = .normal
    var facingLeft = false
    var sitting = false
    var walking = false
    /// Faza kroku (radiany) — napędzana pętlą ruchu tylko podczas chodzenia.
    var walkPhase: Double = 0
    var held = false
    var airborne = false
    /// Przysiad przy lądowaniu (1 = brak).
    var squash: CGFloat = 1
    /// Wysokość podskoku w jednostkach projektowych.
    var hop: CGFloat = 0

    var armsUp: Bool { held || airborne || mood == .happy }
}

/// Smoczek jako widok SwiftUI (edytor wyglądu, miniaturki presetów).
/// Rysuje wszystkie części w jednym `Canvas`; animacje spoczynkowe liczone z zegara
/// `TimelineView` — płynnie, bo edytor jest na pierwszym planie.
/// Na pulpicie ten sam rysunek wyświetla `DragonPuppet` (warstwy Core Animation).
struct DragonView: View {
    let appearance: DragonAppearance
    var pose = DragonPose()
    var extras = SeasonalExtras.none
    var size: CGFloat = 100
    /// `false` = statyczna miniaturka (np. lista presetów).
    var animated = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var blinking = false

    private var lively: Bool { animated && !reduceMotion }

    var body: some View {
        TimelineView(.animation(paused: !lively)) { context in
            let motion = IdleMotion(time: lively ? context.date.timeIntervalSinceReferenceDate : 0,
                                    pose: pose, active: lively)
            Canvas(rendersAsynchronously: false) { ctx, _ in
                draw(in: ctx, motion: motion)
            }
            .frame(width: size * Self.canvasWidth, height: size * Self.canvasHeight)
        }
        // Płótno jest większe od smoczka (rogi, ogon, podskok), ale w układzie zajmuje size × size.
        .frame(width: size, height: size, alignment: .bottom)
        .scaleEffect(x: 1 + (1 - pose.squash) * 0.7, y: pose.squash, anchor: .bottom)
        .scaleEffect(x: pose.sitting ? 1.03 : 1, y: pose.sitting ? 0.95 : 1, anchor: .bottom)
        .offset(y: -pose.hop * size / 100)
        .scaleEffect(x: pose.facingLeft ? -1 : 1, y: 1)
        .task(id: animated) { await blinkLoop() }
        .accessibilityElement()
        .accessibilityLabel(tr("Smoczek \(appearance.name)", "Dragon \(appearance.name)"))
    }

    /// Zapas płótna wokół pola 100×100 (w krotnościach rozmiaru smoczka).
    private static let canvasWidth: CGFloat = 1.6
    private static let canvasHeight: CGFloat = 1.5

    /// Składa wszystkie przekształcenia (lustro, podskok, przysiad, kołysanie, oddech)
    /// i maluje części od tyłu do przodu.
    private func draw(in context: GraphicsContext, motion: IdleMotion) {
        var ctx = context
        let u = size / 100
        // Pole projektowe 100×100 leży na dole, pośrodku płótna.
        ctx.translateBy(x: size * (Self.canvasWidth - 1) / 2, y: size * (Self.canvasHeight - 1))
        ctx.scaleBy(x: u, y: u)

        let bottom = P(50, 100)
        func around(_ c: CGPoint, _ t: CGAffineTransform) -> CGAffineTransform {
            CGAffineTransform.identity.applyingAbout(c, t)
        }
        let sway = pose.walking ? sin(pose.walkPhase) * 3 : 0
        let bob = pose.walking ? abs(sin(pose.walkPhase)) * 1.6 : 0

        // Kołysanie i oddech zmieniają się co klatkę — liczymy je tutaj.
        // (Lustro, podskok, przysiad i siedzenie są modyfikatorami widoku, żeby
        // `withAnimation` z mózgu mógł je płynnie animować.)
        ctx.translateBy(x: 0, y: -bob)
        if sway != 0 { ctx.concatenate(around(bottom, CGAffineTransform(rotationAngle: sway * .pi / 180))) }
        if motion.breath != 0 {
            ctx.concatenate(around(bottom, CGAffineTransform(scaleX: 1 + 0.012 * motion.breath, y: 1 + 0.028 * motion.breath)))
        }

        let g = DragonGeometry(appearance)
        let painter = DragonPainter(ctx: ctx)
        painter.drawTail(g, flameScale: motion.flameScale)
        painter.drawWings(g, lift: motion.wingLift)
        painter.drawHorns(g)
        painter.drawBody(g, armsUp: pose.armsUp)
        painter.drawFeet(g, pose: pose, swing: motion.feetSwing)
        if appearance.scarf || extras.winterOutfit {
            painter.drawScarf(g, winter: extras.winterOutfit && !appearance.scarf)
        }
        painter.drawHead(g, mood: pose.mood)
        painter.drawEyes(g, mood: pose.mood, blinking: blinking)
        painter.drawHeadwear(g, extras: extras)
        if appearance.glasses || extras.sunglasses {
            painter.drawGlasses(g, sun: extras.sunglasses)
        }
    }

    /// Mruganie w losowych odstępach 2–6 s.
    private func blinkLoop() async {
        guard animated else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Double.random(in: 2...6)))
            if Task.isCancelled { return }
            blinking = true
            try? await Task.sleep(for: .milliseconds(140))
            blinking = false
        }
    }
}

/// Wartości animacji spoczynkowych w danej chwili (gładkie fale sinusoidalne).
struct IdleMotion {
    /// Oddech 0…1.
    var breath: CGFloat = 0
    /// Uniesienie skrzydełek 0…1.
    var wingLift: CGFloat = 0
    /// Skala płomyka na ogonie.
    var flameScale: CGFloat = 1
    /// Machanie nóżkami -1…1 (tylko gdy trzymany).
    var feetSwing: CGFloat = 0

    init(time t: Double, pose: DragonPose, active: Bool) {
        guard active else { return }
        func wave(_ period: Double) -> CGFloat { CGFloat((1 - cos(2 * .pi * t / period)) / 2) }
        let calmBody = !pose.walking && !pose.airborne && !pose.held
        if calmBody { breath = wave(pose.mood == .sleeping ? 5.2 : 3.4) }
        if pose.mood != .sleeping {
            let fast = pose.held || pose.airborne || pose.mood == .happy
            wingLift = wave(fast ? 0.3 : 1.9)
        }
        flameScale = 0.92 + 0.2 * wave(1.1)
        if pose.held { feetSwing = CGFloat(sin(2 * .pi * t / 0.6)) }
    }
}

extension CGAffineTransform {
    /// Dokleja przekształcenie `t` wykonane względem punktu `c` (np. skala od dołu smoczka).
    func applyingAbout(_ c: CGPoint, _ t: CGAffineTransform) -> CGAffineTransform {
        CGAffineTransform(translationX: -c.x, y: -c.y)
            .concatenating(t)
            .concatenating(CGAffineTransform(translationX: c.x, y: c.y))
            .concatenating(self)
    }
}
