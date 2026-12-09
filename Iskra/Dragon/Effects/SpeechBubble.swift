import SwiftUI

/// Pikselowy dymek z ogonkiem-schodkami skierowanym w dół (do głowy smoczka).
struct SpeechBubbleView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .monospaced))
            .foregroundStyle(.black)
            .multilineTextAlignment(.center)
            .lineSpacing(1)
            .padding(.horizontal, 10)
            .padding(.top, 7)
            .padding(.bottom, 7 + BubbleShape.tailHeight)
            .background(BubbleShape().fill(Color(red: 1, green: 0.99, blue: 0.93)))
            .overlay(BubbleShape().stroke(.black, style: StrokeStyle(lineWidth: 2, lineCap: .square, lineJoin: .miter)))
            .background(BubbleShape().fill(.black.opacity(0.25)).offset(x: 3, y: 3))
            .accessibilityLabel(text)
    }
}

/// Prostokąt ze ściętymi „schodkowo” rogami i schodkowym ogonkiem — jak w grach 8-bit.
struct BubbleShape: Shape {
    static let tailHeight: CGFloat = 8
    /// Wielkość jednego „piksela” ramki.
    static let step: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        let s = Self.step
        let top = rect.minY
        let left = rect.minX
        let right = rect.maxX
        let bottom = rect.maxY - Self.tailHeight
        let tailX = (rect.midX / s).rounded() * s

        var p = Path()
        // Górna krawędź z rogami-schodkami.
        p.move(to: CGPoint(x: left + 2 * s, y: top))
        p.addLine(to: CGPoint(x: right - 2 * s, y: top))
        p.addLine(to: CGPoint(x: right - 2 * s, y: top + s))
        p.addLine(to: CGPoint(x: right - s, y: top + s))
        p.addLine(to: CGPoint(x: right - s, y: top + 2 * s))
        p.addLine(to: CGPoint(x: right, y: top + 2 * s))
        // Prawa krawędź.
        p.addLine(to: CGPoint(x: right, y: bottom - 2 * s))
        p.addLine(to: CGPoint(x: right - s, y: bottom - 2 * s))
        p.addLine(to: CGPoint(x: right - s, y: bottom - s))
        p.addLine(to: CGPoint(x: right - 2 * s, y: bottom - s))
        p.addLine(to: CGPoint(x: right - 2 * s, y: bottom))
        // Dolna krawędź z ogonkiem-schodkami.
        p.addLine(to: CGPoint(x: tailX + 2 * s, y: bottom))
        p.addLine(to: CGPoint(x: tailX + 2 * s, y: bottom + s))
        p.addLine(to: CGPoint(x: tailX + s, y: bottom + s))
        p.addLine(to: CGPoint(x: tailX + s, y: rect.maxY))
        p.addLine(to: CGPoint(x: tailX - s, y: rect.maxY))
        p.addLine(to: CGPoint(x: tailX - s, y: bottom))
        p.addLine(to: CGPoint(x: left + 2 * s, y: bottom))
        // Lewa krawędź.
        p.addLine(to: CGPoint(x: left + 2 * s, y: bottom - s))
        p.addLine(to: CGPoint(x: left + s, y: bottom - s))
        p.addLine(to: CGPoint(x: left + s, y: bottom - 2 * s))
        p.addLine(to: CGPoint(x: left, y: bottom - 2 * s))
        p.addLine(to: CGPoint(x: left, y: top + 2 * s))
        p.addLine(to: CGPoint(x: left + s, y: top + 2 * s))
        p.addLine(to: CGPoint(x: left + s, y: top + s))
        p.addLine(to: CGPoint(x: left + 2 * s, y: top + s))
        p.closeSubpath()
        return p
    }
}
