import SwiftUI

/// Draws a `PixelBuffer` as a dotted LCD: every pixel is a little square with a hairline gap,
/// and unlit pixels show faintly, like the real thing.
public struct PixelScreen: View {
    let buffer: PixelBuffer
    let palette: Palette

    public init(_ buffer: PixelBuffer, palette: Palette = .pastel) {
        self.buffer = buffer
        self.palette = palette
    }

    public var body: some View {
        Canvas { ctx, size in
            let b = buffer
            let s = min(size.width / CGFloat(b.w), size.height / CGFloat(b.h))
            let ox = (size.width - s * CGFloat(b.w)) / 2, oy = (size.height - s * CGFloat(b.h)) / 2
            let gap = max(0.5, (s * 0.12).rounded())
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(b.night ? palette.night : palette.bg))
            var paths = Array(repeating: Path(), count: 6)
            for y in 0..<b.h {
                for x in 0..<b.w {
                    let r = CGRect(x: ox + CGFloat(x) * s, y: oy + CGFloat(y) * s, width: s - gap, height: s - gap)
                    paths[Int(b.code(x, y).rawValue)].addRect(r)
                }
            }
            for (i, p) in paths.enumerated() {
                ctx.fill(p, with: .color(color(PixelBuffer.Code(rawValue: UInt8(i)) ?? .unlit, night: b.night)))
            }
        }
        .aspectRatio(CGFloat(buffer.w) / CGFloat(buffer.h), contentMode: .fit)
    }

    func color(_ c: PixelBuffer.Code, night: Bool) -> Color {
        switch c {
        case .unlit, .off: night ? palette.nightOff : palette.off
        case .fill: night ? palette.night : palette.bg
        case .light: night ? palette.mid : palette.light
        case .mid: palette.mid
        case .dark: palette.dark
        }
    }
}

/// A sprite drawn as solid blocks (no LCD grid) for buttons and icons.
public struct SpriteIcon: View {
    let sprite: Sprite
    let scale: CGFloat
    let palette: Palette

    public init(_ sprite: Sprite, scale: CGFloat = 3, palette: Palette = .pastel) {
        self.sprite = sprite; self.scale = scale; self.palette = palette
    }

    public var body: some View {
        Canvas { ctx, _ in
            for (y, row) in sprite.rows.enumerated() {
                for (x, ch) in row.enumerated() where ch != "." {
                    let c: Color = ch == "k" ? palette.dark : ch == "m" ? palette.mid : palette.light
                    ctx.fill(Path(CGRect(x: CGFloat(x) * scale, y: CGFloat(y) * scale, width: scale, height: scale)), with: .color(c))
                }
            }
        }
        .frame(width: CGFloat(sprite.w) * scale, height: CGFloat(sprite.h) * scale)
    }
}
