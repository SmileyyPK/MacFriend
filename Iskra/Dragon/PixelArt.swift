import CoreGraphics
import SwiftUI

/// Zamienia gładki rysunek smoczka w pixel art.
///
/// Każda część jest najpierw rysowana w bardzo małej rozdzielczości (kilkadziesiąt pikseli
/// na szerokość), a potem „czyszczona”: piksele są albo w pełni widoczne, albo przezroczyste,
/// kolory są ograniczone do kilku poziomów na kanał, a wokół kształtu powstaje ciemny
/// kontur grubości jednego piksela. Na ekranie obrazek jest powiększany bez wygładzania
/// (`magnificationFilter = .nearest`), więc piksele są ostre i kwadratowe.
enum PixelArt {
    /// Ile „pikseli” mieści się na szerokość płótna smoczka (pole 100×100 + marginesy).
    static let gridWidth: CGFloat = 52

    /// Od jakiej nieprzezroczystości (0–255) piksel uznajemy za pełny.
    private static let alphaThreshold: UInt8 = 110

    /// Ile poziomów na kanał koloru (mniej = bardziej „retro”).
    private static let colorLevels: Double = 7

    /// Jak mocno przyciemniamy kolor sąsiada, żeby dostać kontur.
    private static let outlineDarkening: Double = 0.32

    /// Oczyszcza obrazek: twarde krawędzie, mniej kolorów, kontur.
    static func pixelate(_ image: CGImage, outline: Bool = true) -> CGImage? {
        let w = image.width
        let h = image.height
        guard w > 0, h > 0, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        var source = [UInt8](repeating: 0, count: w * h * 4)
        let drew: Bool = source.withUnsafeMutableBytes { buffer in
            guard let ctx = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: space, bitmapInfo: bitmapInfo) else { return false }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drew else { return nil }

        var out = [UInt8](repeating: 0, count: w * h * 4)
        var solid = [Bool](repeating: false, count: w * h)
        for i in 0..<(w * h) {
            let alpha = source[i * 4 + 3]
            guard alpha >= alphaThreshold else { continue }
            solid[i] = true
            for c in 0..<3 {
                // Obrazek ma kolory przemnożone przez alfę — odwracamy to przed kwantyzacją.
                let value = Double(source[i * 4 + c]) * 255 / Double(alpha)
                out[i * 4 + c] = quantize(value)
            }
            out[i * 4 + 3] = 255
        }

        if outline {
            let neighbours = [(1, 0), (-1, 0), (0, 1), (0, -1)]
            for y in 0..<h {
                for x in 0..<w where !solid[y * w + x] {
                    let i = y * w + x
                    for (dx, dy) in neighbours {
                        let nx = x + dx, ny = y + dy
                        guard nx >= 0, ny >= 0, nx < w, ny < h, solid[ny * w + nx] else { continue }
                        let j = ny * w + nx
                        for c in 0..<3 {
                            out[i * 4 + c] = UInt8(Double(out[j * 4 + c]) * outlineDarkening)
                        }
                        out[i * 4 + 3] = 255
                        break
                    }
                }
            }
        }

        return out.withUnsafeMutableBytes { buffer -> CGImage? in
            CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
                      bytesPerRow: w * 4, space: space, bitmapInfo: bitmapInfo)?.makeImage()
        }
    }

    private static func quantize(_ value: Double) -> UInt8 {
        let clamped = min(255, max(0, value))
        let level = (clamped / 255 * colorLevels).rounded()
        return UInt8(level / colorLevels * 255)
    }

    /// Nakłada kilka obrazków tej samej wielkości jeden na drugi (od tyłu do przodu).
    static func compose(_ layers: [CGImage]) -> CGImage? {
        guard let first = layers.first, let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: first.width, height: first.height, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .none
        let rect = CGRect(x: 0, y: 0, width: first.width, height: first.height)
        for layer in layers { ctx.draw(layer, in: rect) }
        return ctx.makeImage()
    }
}

/// Statyczny podgląd pikselowego smoczka (tak wygląda na pulpicie) — do edytora.
struct PixelDragonPreview: View {
    let appearance: DragonAppearance
    var extras = SeasonalExtras.none
    var mood: DragonPose.Mood = .normal
    var height: CGFloat = 120

    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .aspectRatio(contentMode: .fit)
            } else {
                Color.clear
            }
        }
        .frame(height: height)
        .task(id: RenderKey(appearance: appearance, extras: extras, mood: mood)) {
            image = DragonPixelRenderer.fullDragon(appearance: appearance, extras: extras, mood: mood)
        }
        .accessibilityLabel(tr("Pikselowy smoczek \(appearance.name)", "Pixel dragon \(appearance.name)"))
    }

    private struct RenderKey: Equatable {
        let appearance: DragonAppearance
        let extras: SeasonalExtras
        let mood: DragonPose.Mood
    }
}

/// Rysuje części smoczka (tym samym `DragonPainter` co wersja gładka) w małej rozdzielczości.
@MainActor
enum DragonPixelRenderer {
    /// Płótno części: pole projektowe 100×100 plus margines na rogi i ogon (jak w marionetce).
    static let marginX: CGFloat = 15
    static let marginTop: CGFloat = 15
    static let designWidth: CGFloat = 100 + 2 * marginX
    static let designHeight: CGFloat = 100 + marginTop

    /// Jedna część jako pixel art. `canvasSize` to rozmiar płótna w punktach na ekranie.
    static func part(canvasSize: CGSize, _ draw: @escaping (DragonPainter) -> Void) -> CGImage? {
        let u = canvasSize.width / designWidth
        let canvas = Canvas { context, _ in
            var ctx = context
            ctx.translateBy(x: marginX * u, y: marginTop * u)
            ctx.scaleBy(x: u, y: u)
            draw(DragonPainter(ctx: ctx))
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = PixelArt.gridWidth / canvasSize.width
        guard let raw = renderer.cgImage else { return nil }
        return PixelArt.pixelate(raw)
    }

    /// Cały smoczek w spoczynku, złożony z części tak jak na pulpicie.
    static func fullDragon(appearance: DragonAppearance, extras: SeasonalExtras,
                           mood: DragonPose.Mood) -> CGImage? {
        let g = DragonGeometry(appearance)
        let size = CGSize(width: designWidth, height: designHeight)
        let pose = DragonPose(mood: mood)
        let (leftCenter, rightCenter) = DragonPainter.feetCenters(pose)
        let parts: [(DragonPainter) -> Void] = [
            { $0.drawTailBody(g); $0.drawTailTip(g) },
            { $0.drawWing(g, left: true) },
            { $0.drawWing(g, left: false) },
            { $0.drawHorns(g); $0.drawBody(g, armsUp: pose.armsUp) },
            { $0.drawFoot(g, center: leftCenter, sitting: false) },
            { $0.drawFoot(g, center: rightCenter, sitting: false) },
            { painter in
                if appearance.scarf || extras.winterOutfit {
                    painter.drawScarf(g, winter: extras.winterOutfit && !appearance.scarf)
                }
                painter.drawHead(g, mood: mood)
            },
            { $0.drawEyes(g, mood: mood, blinking: false) },
            { painter in
                painter.drawHeadwear(g, extras: extras)
                if appearance.glasses || extras.sunglasses { painter.drawGlasses(g, sun: extras.sunglasses) }
            }
        ]
        return PixelArt.compose(parts.compactMap { part(canvasSize: size, $0) })
    }
}
