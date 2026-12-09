import SwiftUI

/// „z z z” unoszące się nad głową śpiącego smoczka.
/// Pozycje liczone z zegara o niskim klatkażu (15 kl./s) — tanio także podczas długiego snu.
struct ZzzView: View {
    let unit: CGFloat
    /// Punkt startowy w przestrzeni projektowej (okolice czubka głowy).
    let origin: CGPoint
    let toLeft: Bool

    private let cycle = 2.7

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    letter(index: index, progress: progress(t, index: index))
                }
            }
        }
        .frame(width: 100 * unit, height: 100 * unit)
        .allowsHitTesting(false)
    }

    /// 0…1 w obrębie cyklu; litery przesunięte w czasie o 1/3 cyklu.
    private func progress(_ t: Double, index: Int) -> CGFloat {
        let shifted = t - Double(index) * cycle / 3
        let phase = shifted.truncatingRemainder(dividingBy: cycle)
        return CGFloat((phase < 0 ? phase + cycle : phase) / cycle)
    }

    private func letter(index: Int, progress p: CGFloat) -> some View {
        let eased = 1 - (1 - p) * (1 - p)
        let fade = p < 0.12 ? p / 0.12 : 1 - (p - 0.12) / 0.88
        return Text("z")
            .font(.system(size: max(9, (8 + CGFloat(index) * 2.5) * unit), weight: .heavy, design: .rounded))
            .foregroundStyle(Color(white: 0.3))
            .shadow(color: .white, radius: 1)
            .opacity(0.95 * fade)
            .position(x: (origin.x + (toLeft ? -18 : 18) * eased) * unit,
                      y: (origin.y - 28 * eased) * unit)
    }
}
