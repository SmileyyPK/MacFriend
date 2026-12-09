import SwiftUI

/// Komiksowy dymek z ogonkiem skierowanym w dół (do głowy smoczka).
struct SpeechBubbleView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(.black)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 10)
            .padding(.top, 6)
            .padding(.bottom, 6 + BubbleShape.tailHeight)
            .background(BubbleShape().fill(.white))
            .overlay(BubbleShape().stroke(.black, style: StrokeStyle(lineWidth: 1.6, lineJoin: .round)))
            .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
            .accessibilityLabel(text)
    }
}

struct BubbleShape: Shape {
    static let tailHeight: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        let r: CGFloat = 10
        let bottom = rect.maxY - Self.tailHeight
        let tailX = rect.midX - 4
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY + r), radius: r)
        p.addLine(to: CGPoint(x: rect.maxX, y: bottom - r))
        p.addArc(tangent1End: CGPoint(x: rect.maxX, y: bottom), tangent2End: CGPoint(x: rect.maxX - r, y: bottom), radius: r)
        p.addLine(to: CGPoint(x: tailX + 6, y: bottom))
        p.addLine(to: CGPoint(x: tailX - 2, y: rect.maxY))
        p.addLine(to: CGPoint(x: tailX - 4, y: bottom))
        p.addLine(to: CGPoint(x: rect.minX + r, y: bottom))
        p.addArc(tangent1End: CGPoint(x: rect.minX, y: bottom), tangent2End: CGPoint(x: rect.minX, y: bottom - r), radius: r)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.minX + r, y: rect.minY), radius: r)
        p.closeSubpath()
        return p
    }
}
