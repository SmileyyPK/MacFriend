import SwiftUI

/// Warstwa SwiftUI nad marionetką: komiksowy dymek nad głową i drobne efekty
/// (iskierki, dym, serduszka, śnieg). Gdy nic się nie dzieje — nic się nie przerysowuje.
struct PetRootView: View {
    let brain: PetBrain

    var body: some View {
        let size = brain.dragonSize
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let text = brain.bubble {
                SpeechBubbleView(text: text)
                    .frame(maxWidth: brain.windowSize.width - 16)
                    .fixedSize(horizontal: false, vertical: true)
                    .offset(x: brain.bubbleOffset)
                    .transition(.scale(scale: 0.5, anchor: .bottom).combined(with: .opacity))
            }
            // Pole smoczka (rysuje go marionetka pod spodem); tu tylko cząsteczki.
            Color.clear
                .frame(width: size, height: size)
                .overlay { ParticlesLayer(emitter: brain.particles, unit: size / 100) }
        }
        .animation(.spring(duration: 0.35), value: brain.bubble)
        .frame(width: brain.windowSize.width, height: brain.windowSize.height, alignment: .bottom)
        .allowsHitTesting(false)
    }
}
