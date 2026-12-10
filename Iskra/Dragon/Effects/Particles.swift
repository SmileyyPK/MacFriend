import SwiftUI

/// Rodzaje drobnych efektów.
enum ParticleKind {
    case spark, smoke, heart, snow, puff, confetti
}

/// Pojedyncza cząsteczka. Pozycje w przestrzeni projektowej smoczka (0…100).
struct Particle: Identifiable {
    let id = UUID()
    var kind: ParticleKind
    var start: CGPoint
    var drift: CGVector
    var size: CGFloat
    var duration: Double
    var color: Color
    var endScale: CGFloat = 1
    var spin: Double = 0
}

/// Emiter: dodaje cząsteczki i sam je usuwa po zakończeniu animacji.
/// Animacje są jednorazowe (SwiftUI), więc w spoczynku nic się nie liczy.
@MainActor @Observable
final class ParticleEmitter {
    private(set) var particles: [Particle] = []
    private let maxCount = 40

    func clear() { particles.removeAll() }

    func emit(_ new: [Particle]) {
        guard !new.isEmpty else { return }
        particles.append(contentsOf: new)
        if particles.count > maxCount { particles.removeFirst(particles.count - maxCount) }
        let ids = Set(new.map(\.id))
        let life = (new.map(\.duration).max() ?? 1) + 0.15
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(life))
            self?.particles.removeAll { ids.contains($0.id) }
        }
    }

    /// Iskierki wokół punktu.
    func sparks(around c: CGPoint, count: Int = 5) {
        let colors = [Color(red: 1, green: 0.85, blue: 0.3), Color(red: 1, green: 0.6, blue: 0.25), .white]
        emit((0..<count).map { _ in
            let angle = Double.random(in: 0..<(2 * .pi))
            let reach = Double.random(in: 16...28)
            return Particle(kind: .spark,
                            start: CGPoint(x: c.x + cos(angle) * 8, y: c.y + sin(angle) * 8 - 4),
                            drift: CGVector(dx: cos(angle) * reach, dy: sin(angle) * reach - 8),
                            size: CGFloat.random(in: 5...8),
                            duration: Double.random(in: 0.7...1.1),
                            color: colors.randomElement()!,
                            endScale: 0.3,
                            spin: Double.random(in: -90...90))
        })
    }

    /// Kółeczka dymu wypuszczane po kolei z nosa.
    func smoke(from p: CGPoint, toLeft: Bool, count: Int = 3) {
        for i in 0..<count {
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(250 * i))
                let ring = Particle(kind: .smoke, start: p,
                                    drift: CGVector(dx: (toLeft ? -1 : 1) * CGFloat.random(in: 8...16),
                                                    dy: -CGFloat.random(in: 18...28)),
                                    size: 5 + CGFloat(i), duration: 1.4,
                                    color: Color(white: 0.55), endScale: 2.2)
                self?.emit([ring])
            }
        }
    }

    /// Serduszka unoszące się nad głową.
    func hearts(at p: CGPoint, count: Int = 1) {
        emit((0..<count).map { _ in
            Particle(kind: .heart,
                     start: CGPoint(x: p.x + CGFloat.random(in: -8...8), y: p.y),
                     drift: CGVector(dx: CGFloat.random(in: -8...8), dy: -CGFloat.random(in: 22...30)),
                     size: CGFloat.random(in: 6...8.5), duration: 1.3,
                     color: Color(red: 1, green: 0.42, blue: 0.6), endScale: 1.2,
                     spin: Double.random(in: -20...20))
        })
    }

    /// Kilka płatków śniegu spadających na smoczka (zima).
    func snow(count: Int = 6) {
        emit((0..<count).map { _ in
            Particle(kind: .snow,
                     start: CGPoint(x: CGFloat.random(in: 22...78), y: CGFloat.random(in: -45 ... -25)),
                     drift: CGVector(dx: CGFloat.random(in: -8...8), dy: CGFloat.random(in: 50...62)),
                     size: CGFloat.random(in: 4...6), duration: Double.random(in: 3.5...5),
                     color: .white, endScale: 0.9, spin: Double.random(in: -120...120))
        })
    }

    /// Kolorowe konfetti spadające na smoczka (urodziny).
    func confetti(count: Int = 14) {
        let colors: [Color] = [Color(red: 1, green: 0.16, blue: 0.24), Color(red: 1, green: 0.85, blue: 0.3),
                               Color(red: 0.35, green: 0.8, blue: 1), Color(red: 0.55, green: 0.9, blue: 0.45),
                               Color(red: 1, green: 0.55, blue: 0.8), .white]
        emit((0..<count).map { _ in
            Particle(kind: .confetti,
                     start: CGPoint(x: CGFloat.random(in: 10...90), y: CGFloat.random(in: -50 ... -20)),
                     drift: CGVector(dx: CGFloat.random(in: -14...14), dy: CGFloat.random(in: 70...95)),
                     size: CGFloat.random(in: 3.5...5.5), duration: Double.random(in: 2.2...3.4),
                     color: colors.randomElement()!, endScale: 0.9, spin: Double.random(in: -400...400))
        })
    }

    /// Obłoczek przy pojawieniu się smoczka.
    func puff(at c: CGPoint) {
        emit((0..<7).map { i in
            let angle = Double(i) / 7 * 2 * .pi
            return Particle(kind: .puff,
                            start: c,
                            drift: CGVector(dx: cos(angle) * 22, dy: sin(angle) * 16),
                            size: 9, duration: 0.6, color: .white, endScale: 1.8)
        })
    }
}

/// Warstwa z cząsteczkami nakładana na smoczka (rozmiar = płótno smoczka).
struct ParticlesLayer: View {
    let emitter: ParticleEmitter
    let unit: CGFloat

    var body: some View {
        ZStack {
            ForEach(emitter.particles) { particle in
                ParticleView(particle: particle, unit: unit)
            }
        }
        .frame(width: 100 * unit, height: 100 * unit)
        .allowsHitTesting(false)
    }
}

private struct ParticleView: View {
    let particle: Particle
    let unit: CGFloat
    @State private var moved = false
    @State private var faded = false

    var body: some View {
        shape
            .frame(width: particle.size * unit, height: particle.size * unit)
            .scaleEffect(moved ? particle.endScale : 1)
            .rotationEffect(.degrees(moved ? particle.spin : 0))
            .opacity(faded ? 0 : 1)
            .position(x: (particle.start.x + (moved ? particle.drift.dx : 0)) * unit,
                      y: (particle.start.y + (moved ? particle.drift.dy : 0)) * unit)
            .onAppear {
                withAnimation(particle.kind == .snow || particle.kind == .confetti ? .linear(duration: particle.duration)
                                                     : .easeOut(duration: particle.duration)) {
                    moved = true
                }
                withAnimation(.easeIn(duration: particle.duration)) { faded = true }
            }
    }

    @ViewBuilder private var shape: some View {
        switch particle.kind {
        case .spark:
            SparkleShape().fill(particle.color)
                .shadow(color: .orange.opacity(0.6), radius: 1)
        case .smoke:
            Circle().stroke(particle.color.opacity(0.75), lineWidth: max(1, particle.size * unit * 0.2))
        case .heart:
            HeartShape().fill(particle.color)
        case .snow:
            SnowflakeShape().stroke(particle.color, style: StrokeStyle(lineWidth: max(1, particle.size * unit * 0.14), lineCap: .round))
                .shadow(color: .black.opacity(0.25), radius: 0.5)
        case .puff:
            Circle().fill(particle.color.opacity(0.85))
        case .confetti:
            Rectangle().fill(particle.color).scaleEffect(x: 1, y: 0.55)
        }
    }
}

/// Czteroramienna gwiazdka-iskierka.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let k = r * 0.18
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + k, y: c.y - k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - k, y: c.y - k))
        p.closeSubpath()
        return p
    }
}

/// Serduszko (ten sam kształt co końcówka ogona).
struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 2
        return DragonPaths.heart(size: s).applying(CGAffineTransform(translationX: rect.midX, y: rect.midY))
    }
}

/// Płatek śniegu z trzech kresek i małych gałązek.
struct SnowflakeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        for i in 0..<6 {
            let angle = CGFloat(i) * .pi / 3
            let tip = CGPoint(x: c.x + cos(angle) * r, y: c.y + sin(angle) * r)
            p.move(to: c)
            p.addLine(to: tip)
            let mid = CGPoint(x: c.x + cos(angle) * r * 0.6, y: c.y + sin(angle) * r * 0.6)
            for side in [CGFloat(-1), 1] {
                let branch = angle + side * .pi / 4
                p.move(to: mid)
                p.addLine(to: CGPoint(x: mid.x + cos(branch) * r * 0.3, y: mid.y + sin(branch) * r * 0.3))
            }
        }
        return p
    }
}
