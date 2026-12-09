import AppKit
import SwiftUI

/// Smoczek na pulpicie jako „marionetka” z warstw Core Animation.
///
/// Każda część jest rysowana tym samym kodem SwiftUI (`Canvas` + `Path`, zob. `DragonPainter`)
/// do obrazka — tylko wtedy, gdy zmienia się wygląd albo nastrój. Animacje spoczynkowe
/// (oddech, skrzydełka, płomyk, machanie nóżkami, „z z z”, podskok, przysiad) to animacje
/// Core Animation wykonywane przez serwer okien, więc w spoczynku aplikacja nie liczy klatek.
/// Przy chodzeniu zmieniamy tylko kilka przekształceń warstw — bez przerysowywania.
@MainActor
final class DragonPuppet {
    /// Warstwa główna — wstawiana do widoku okna smoczka.
    let rootLayer = CALayer()

    private let poseLayer = CALayer()    // lustro, siedzenie, kołysanie przy chodzeniu
    private let bounceLayer = CALayer()  // podskok i przysiad (animacje jednorazowe)
    private let breathLayer = CALayer()  // oddech (animacja ciągła)
    private let tail = CALayer()
    private let flame = CALayer()
    private let leftWing = CALayer()
    private let rightWing = CALayer()
    private let torso = CALayer()
    private let leftFoot = CALayer()
    private let rightFoot = CALayer()
    private let head = CALayer()
    private let eyesOpen = CALayer()
    private let eyesClosed = CALayer()
    private let front = CALayer()
    private var zzzLayers: [CATextLayer] = []

    // Stan ostatniego renderu — przerysowujemy tylko to, co się zmieniło.
    private var size: CGFloat = 0
    private var scale: CGFloat = 0
    private var windowWidth: CGFloat = 0
    private var appearance: DragonAppearance?
    private var extras = SeasonalExtras.none
    private var mood: DragonPose.Mood?
    private var armsUp: Bool?
    private var sitting: Bool?
    private var animationKey: String?
    private var zzzKey: String?
    private var eyesCanBlink = true
    private var blinkTask: Task<Void, Never>?

    /// Płótno części: pole projektowe 100×100 plus margines na rogi i ogon.
    private static let marginX: CGFloat = 15
    private static let marginTop: CGFloat = 15
    static let widthFactor: CGFloat = (100 + 2 * marginX) / 100
    static let heightFactor: CGFloat = (100 + marginTop) / 100

    private static let noActions: [String: CAAction] = {
        var actions: [String: CAAction] = [:]
        for key in ["contents", "position", "bounds", "frame", "transform", "hidden", "anchorPoint", "opacity", "string", "fontSize"] {
            actions[key] = NSNull()
        }
        return actions
    }()

    init() {
        let parts = [tail, flame, leftWing, rightWing, torso, leftFoot, rightFoot, head, eyesOpen, eyesClosed, front]
        for layer in [rootLayer, poseLayer, bounceLayer, breathLayer] + parts {
            layer.actions = Self.noActions
        }
        rootLayer.addSublayer(poseLayer)
        poseLayer.addSublayer(bounceLayer)
        bounceLayer.addSublayer(breathLayer)
        for part in parts {
            part.contentsGravity = .resize
            breathLayer.addSublayer(part)
        }
        eyesClosed.isHidden = true

        for _ in 0..<3 {
            let z = CATextLayer()
            z.actions = Self.noActions
            z.string = "z"
            z.alignmentMode = .center
            z.foregroundColor = NSColor(white: 0.3, alpha: 1).cgColor
            z.shadowColor = NSColor.white.cgColor
            z.shadowOpacity = 1
            z.shadowRadius = 1
            z.shadowOffset = .zero
            z.opacity = 0
            rootLayer.addSublayer(z)
            zzzLayers.append(z)
        }
        startBlinking()
    }

    // MARK: - Aktualizacja

    /// Dopasowuje warstwy do wyglądu i pozy. Tanie, gdy zmienia się tylko poza.
    func update(appearance newAppearance: DragonAppearance, extras newExtras: SeasonalExtras,
                pose: DragonPose, lively: Bool, size newSize: CGFloat, scale newScale: CGFloat,
                windowWidth newWindowWidth: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        let g = DragonGeometry(newAppearance)
        if newSize != size || newScale != scale || newWindowWidth != windowWidth
            || newAppearance != appearance || newExtras != extras {
            size = newSize
            scale = newScale
            windowWidth = newWindowWidth
            appearance = newAppearance
            extras = newExtras
            renderStaticParts(g)
            mood = nil
            armsUp = nil
            sitting = nil
            animationKey = nil
            zzzKey = nil
        }

        if pose.armsUp != armsUp {
            armsUp = pose.armsUp
            torso.contents = image { painter in
                painter.drawHorns(g)
                painter.drawBody(g, armsUp: pose.armsUp)
            }
        }

        if pose.sitting != sitting {
            sitting = pose.sitting
            var base = pose
            base.walking = false
            base.held = false
            let (leftCenter, rightCenter) = DragonPainter.feetCenters(base)
            place(leftFoot, pivot: P(leftCenter.x, leftCenter.y - 6))
            place(rightFoot, pivot: P(rightCenter.x, rightCenter.y - 6))
            leftFoot.contents = image { $0.drawFoot(g, center: leftCenter, sitting: pose.sitting) }
            rightFoot.contents = image { $0.drawFoot(g, center: rightCenter, sitting: pose.sitting) }
        }

        if pose.mood != mood {
            mood = pose.mood
            let extrasNow = extras
            head.contents = image { painter in
                if g.a.scarf || extrasNow.winterOutfit {
                    painter.drawScarf(g, winter: extrasNow.winterOutfit && !g.a.scarf)
                }
                painter.drawHead(g, mood: pose.mood)
            }
            eyesOpen.contents = image { $0.drawEyes(g, mood: pose.mood, blinking: false) }
            eyesClosed.contents = image { $0.drawEyes(g, mood: pose.mood, blinking: true) }
            eyesCanBlink = [.normal, .sleepy, .surprised].contains(pose.mood)
            eyesOpen.isHidden = false
            eyesClosed.isHidden = true
        }

        applyPose(pose)
        updateAnimations(pose: pose, lively: lively)
        updateZzz(sleeping: pose.mood == .sleeping, facingLeft: pose.facingLeft, lively: lively, g: g)
    }

    /// Podskok (radość).
    func playHop(height: CGFloat = 14) {
        let animation = CAKeyframeAnimation(keyPath: "transform.translation.y")
        animation.values = [0, height * size / 100, 0]
        animation.keyTimes = [0, 0.53, 1]
        animation.timingFunctions = [CAMediaTimingFunction(name: .easeOut), CAMediaTimingFunction(name: .easeIn)]
        animation.duration = 0.38
        bounceLayer.add(animation, forKey: "hop")
    }

    /// Miękki przysiad przy lądowaniu (`strength` 0…1).
    func playLanding(strength: CGFloat) {
        let s = 0.22 * min(1, max(0, strength))
        let animation = CAKeyframeAnimation(keyPath: "transform")
        animation.values = [
            CATransform3DIdentity,
            CATransform3DMakeScale(1 + 0.7 * s, 1 - s, 1),
            CATransform3DMakeScale(1 - 0.15 * s, 1 + 0.12 * s, 1),
            CATransform3DIdentity
        ].map { NSValue(caTransform3D: $0) }
        animation.keyTimes = [0, 0.18, 0.55, 1]
        animation.timingFunctions = [CAMediaTimingFunction(name: .easeOut),
                                     CAMediaTimingFunction(name: .easeInEaseOut),
                                     CAMediaTimingFunction(name: .easeInEaseOut)]
        animation.duration = 0.42
        bounceLayer.add(animation, forKey: "landing")
    }

    // MARK: - Rysowanie części

    private func renderStaticParts(_ g: DragonGeometry) {
        let canvas = canvasSize
        rootLayer.frame = CGRect(x: (windowWidth - canvas.width) / 2, y: 0, width: canvas.width, height: canvas.height)
        for layer in [poseLayer, bounceLayer, breathLayer] {
            place(layer, pivot: P(50, 100))
        }
        for layer in [tail, torso, head, eyesOpen, eyesClosed, front] {
            place(layer, pivot: nil)
        }
        place(flame, pivot: g.tailEnd)
        place(rightWing, pivot: g.wingAttach)
        place(leftWing, pivot: P(100 - g.wingAttach.x, g.wingAttach.y))

        let tipIsFlame = g.a.tailTip == .flame
        tail.contents = image { painter in
            painter.drawTailBody(g)
            if !tipIsFlame { painter.drawTailTip(g) }
        }
        flame.contents = tipIsFlame ? image { $0.drawTailTip(g) } : nil
        leftWing.contents = image { $0.drawWing(g, left: true) }
        rightWing.contents = image { $0.drawWing(g, left: false) }
        let extrasNow = extras
        front.contents = image { painter in
            painter.drawHeadwear(g, extras: extrasNow)
            if g.a.glasses || extrasNow.sunglasses {
                painter.drawGlasses(g, sun: extrasNow.sunglasses)
            }
        }
        for layer in [tail, flame, leftWing, rightWing, torso, leftFoot, rightFoot, head, eyesOpen, eyesClosed, front] {
            layer.contentsScale = scale
        }
    }

    private var canvasSize: CGSize {
        CGSize(width: size * Self.widthFactor, height: size * Self.heightFactor)
    }

    /// Rysuje część do obrazka (ten sam kod co w edytorze: `Canvas` + `DragonPainter`).
    private func image(_ draw: @escaping (DragonPainter) -> Void) -> CGImage? {
        let u = size / 100
        let canvas = Canvas { context, _ in
            var ctx = context
            ctx.translateBy(x: Self.marginX * u, y: Self.marginTop * u)
            ctx.scaleBy(x: u, y: u)
            draw(DragonPainter(ctx: ctx))
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = scale
        return renderer.cgImage
    }

    /// Punkt projektowy (y w dół) → punkt jednostkowy warstwy (y w górę, jak w AppKit).
    private func unitPoint(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (Self.marginX + p.x) / (100 + 2 * Self.marginX),
                y: (100 - p.y) / (100 + Self.marginTop))
    }

    /// Punkt projektowy → współrzędne warstwy głównej (w punktach).
    private func rootPoint(_ p: CGPoint) -> CGPoint {
        let unit = unitPoint(p)
        return CGPoint(x: unit.x * canvasSize.width, y: unit.y * canvasSize.height)
    }

    /// Ustawia warstwę na całe płótno, z punktem obrotu w `pivot`.
    private func place(_ layer: CALayer, pivot: CGPoint?) {
        let canvas = canvasSize
        let anchor = pivot.map(unitPoint) ?? CGPoint(x: 0.5, y: 0.5)
        layer.bounds = CGRect(origin: .zero, size: canvas)
        layer.anchorPoint = anchor
        layer.position = CGPoint(x: anchor.x * canvas.width, y: anchor.y * canvas.height)
    }

    // MARK: - Poza (co klatkę przy chodzeniu)

    private func applyPose(_ pose: DragonPose) {
        let u = size / 100
        let sway = pose.walking ? CGFloat(sin(pose.walkPhase)) * 3 : 0
        let bob = pose.walking ? CGFloat(abs(sin(pose.walkPhase))) * 1.6 : 0
        // Kolejność: kołysanie → podskok kroku → siedzenie → lustro.
        var transform = CATransform3DMakeRotation(-sway * .pi / 180, 0, 0, 1)
        transform = CATransform3DConcat(transform, CATransform3DMakeTranslation(0, bob * u, 0))
        if pose.sitting { transform = CATransform3DConcat(transform, CATransform3DMakeScale(1.03, 0.95, 1)) }
        if pose.facingLeft { transform = CATransform3DConcat(transform, CATransform3DMakeScale(-1, 1, 1)) }
        poseLayer.transform = transform

        var left = CGVector.zero
        var right = CGVector.zero
        if pose.walking && !pose.sitting {
            let s = CGFloat(sin(pose.walkPhase))
            let c = CGFloat(cos(pose.walkPhase))
            left = CGVector(dx: c * 1.5, dy: max(0, s) * 3.2)
            right = CGVector(dx: -c * 1.5, dy: max(0, -s) * 3.2)
        }
        if pose.held {
            left.dy -= 1.5
            right.dy -= 1.5
        }
        leftFoot.transform = CATransform3DMakeTranslation(left.dx * u, left.dy * u, 0)
        rightFoot.transform = CATransform3DMakeTranslation(right.dx * u, right.dy * u, 0)
    }

    // MARK: - Animacje ciągłe (Core Animation)

    private func updateAnimations(pose: DragonPose, lively: Bool) {
        let sleeping = pose.mood == .sleeping
        let fast = pose.held || pose.airborne || pose.mood == .happy
        let calm = !pose.walking && !pose.airborne && !pose.held
        let key = "\(lively)|\(sleeping)|\(fast)|\(calm)|\(pose.held)"
        guard key != animationKey else { return }
        animationKey = key

        breathLayer.removeAnimation(forKey: "breath")
        for layer in [leftWing, rightWing, flame, leftFoot, rightFoot] {
            layer.removeAnimation(forKey: "loop")
        }
        // „Ogranicz ruch”: bez animacji ciągłych (zostaje tylko mruganie).
        guard lively else { return }

        if calm {
            breathLayer.add(loop("transform",
                                 from: NSValue(caTransform3D: CATransform3DIdentity),
                                 to: NSValue(caTransform3D: CATransform3DMakeScale(1.012, 1.028, 1)),
                                 halfPeriod: sleeping ? 2.6 : 1.7), forKey: "breath")
        }
        if !sleeping {
            let half = fast ? 0.15 : 0.95
            let angle = 9 * CGFloat.pi / 180
            rightWing.add(loop("transform.rotation.z", from: 0, to: angle, halfPeriod: half), forKey: "loop")
            leftWing.add(loop("transform.rotation.z", from: 0, to: -angle, halfPeriod: half), forKey: "loop")
        }
        flame.add(loop("transform.scale", from: 0.92, to: 1.12, halfPeriod: 0.55), forKey: "loop")
        if pose.held {
            let angle = 12 * CGFloat.pi / 180
            leftFoot.add(loop("transform.rotation.z", from: -angle, to: angle, halfPeriod: 0.3), forKey: "loop")
            rightFoot.add(loop("transform.rotation.z", from: angle, to: -angle, halfPeriod: 0.3), forKey: "loop")
        }
    }

    private func loop(_ keyPath: String, from: Any, to: Any, halfPeriod: Double) -> CABasicAnimation {
        let animation = CABasicAnimation(keyPath: keyPath)
        animation.fromValue = from
        animation.toValue = to
        animation.duration = halfPeriod
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        animation.isRemovedOnCompletion = false
        return animation
    }

    /// „z z z” nad głową — trzy litery unoszące się na zmianę.
    private func updateZzz(sleeping: Bool, facingLeft: Bool, lively: Bool, g: DragonGeometry) {
        let key = sleeping ? "\(facingLeft)|\(lively)" : "off"
        guard key != zzzKey else { return }
        zzzKey = key
        let u = size / 100
        let originDesign = g.head(15, -18)
        let origin = rootPoint(facingLeft ? P(100 - originDesign.x, originDesign.y) : originDesign)
        let drift = CGVector(dx: (facingLeft ? -18 : 18) * u, dy: 28 * u)
        let font = NSFont.systemFont(ofSize: 12, weight: .heavy)
        let rounded = font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 12) } ?? font
        let now = CACurrentMediaTime()

        for (index, z) in zzzLayers.enumerated() {
            z.removeAllAnimations()
            z.opacity = 0
            guard sleeping else { continue }
            let fontSize = max(9, (8 + CGFloat(index) * 2.5) * u)
            z.font = rounded
            z.fontSize = fontSize
            z.contentsScale = scale
            z.bounds = CGRect(x: 0, y: 0, width: fontSize * 1.2, height: fontSize * 1.4)
            z.position = origin
            guard lively else {
                // Bez ruchu: litery stoją nieruchomo, schodkami.
                z.opacity = 0.9
                z.position = CGPoint(x: origin.x + drift.dx * CGFloat(index) / 3, y: origin.y + drift.dy * CGFloat(index) / 3)
                continue
            }
            let move = CABasicAnimation(keyPath: "position")
            move.fromValue = NSValue(point: origin)
            move.toValue = NSValue(point: CGPoint(x: origin.x + drift.dx, y: origin.y + drift.dy))
            move.timingFunction = CAMediaTimingFunction(name: .easeOut)
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.95, 0]
            fade.keyTimes = [0, 0.12, 1]
            let group = CAAnimationGroup()
            group.animations = [move, fade]
            group.duration = 2.7
            group.repeatCount = .infinity
            group.beginTime = now + Double(index) * 0.9
            group.isRemovedOnCompletion = false
            z.add(group, forKey: "zzz")
        }
    }

    // MARK: - Mruganie (zadanie śpiące 2–6 s)

    private func startBlinking() {
        blinkTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 2...6)))
                guard let puppet = self, !Task.isCancelled else { return }
                guard puppet.eyesCanBlink else { continue }
                puppet.setEyesClosed(true)
                try? await Task.sleep(for: .milliseconds(140))
                puppet.setEyesClosed(false)
            }
        }
    }

    private func setEyesClosed(_ closed: Bool) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        eyesOpen.isHidden = closed
        eyesClosed.isHidden = !closed
        CATransaction.commit()
    }
}
