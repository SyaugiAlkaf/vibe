// Neon night city: layered building silhouettes with lit windows,
// glowing signs, a hazy moon, and drifting rain. Always night — the
// palette is fixed dark so the neon reads.
import SwiftUI

struct CyberpunkTheme: WorldTheme {
    func skyColor(now: Double) -> Color { Color(red: 0.05, green: 0.04, blue: 0.12) }
    func isNight(now: Double) -> Bool { true }

    func drawWorld(_ ctx: inout GraphicsContext, now: Double) {
        drawCity(&ctx, now: now)
    }

    func drawExtraSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
        cyberSkyBand(&ctx, width: width, height: height, now: now)
    }
}

private let neonCyan    = Color(red: 0.30, green: 0.95, blue: 1.00)
private let neonMagenta = Color(red: 1.00, green: 0.30, blue: 0.78)
private let neonYellow  = Color(red: 1.00, green: 0.86, blue: 0.36)
private let neonGreen   = Color(red: 0.46, green: 1.00, blue: 0.62)

private let cyberStars: [(CGFloat, CGFloat, Double)] = {
    var rng = SplittableRandomNumberGenerator(seed: 41)
    var out: [(CGFloat, CGFloat, Double)] = []
    for _ in 0..<10 {
        out.append((
            CGFloat.random(in: 4..<146, using: &rng),
            CGFloat.random(in: 0.5..<7, using: &rng),
            Double.random(in: 0..<(.pi * 2), using: &rng)
        ))
    }
    return out
}()

private struct Building {
    let cx: CGFloat
    let w: CGFloat
    let top: CGFloat       // art-y of the roof
    let body: Color
    let winColor: Color
    let lit: Double        // fraction of windows lit
    let sign: Color?       // optional neon sign color
}

// Back-to-front so nearer buildings overlap farther ones.
private let buildings: [Building] = [
    Building(cx: 16,  w: 18, top: 8,  body: Color(red: 0.10, green: 0.11, blue: 0.24), winColor: neonCyan,    lit: 0.35, sign: nil),
    Building(cx: 40,  w: 14, top: 5,  body: Color(red: 0.09, green: 0.10, blue: 0.22), winColor: neonYellow,  lit: 0.30, sign: neonMagenta),
    Building(cx: 64,  w: 16, top: 9,  body: Color(red: 0.11, green: 0.10, blue: 0.26), winColor: neonCyan,    lit: 0.40, sign: nil),
    Building(cx: 92,  w: 20, top: 3,  body: Color(red: 0.08, green: 0.09, blue: 0.20), winColor: neonYellow,  lit: 0.28, sign: neonCyan),
    Building(cx: 120, w: 15, top: 7,  body: Color(red: 0.10, green: 0.11, blue: 0.24), winColor: neonMagenta, lit: 0.36, sign: nil),
    Building(cx: 140, w: 14, top: 10, body: Color(red: 0.09, green: 0.10, blue: 0.22), winColor: neonCyan,    lit: 0.32, sign: neonYellow),
]

private func pushBuilding(_ ctx: inout GraphicsContext, _ b: Building, now: Double) {
    let x = b.cx - b.w / 2
    let h = floorArtY - b.top
    ctx.pushRect(x, b.top, b.w, h, b.body)
    // Rim light on the left edge (city glow).
    ctx.pushRect(x, b.top, 0.5, h, b.body.opacity(1).blended())
    // Window grid.
    var wy = b.top + 1.5
    var col = 0
    while wy < floorArtY - 1 {
        var wx = x + 1
        col += 1
        while wx < x + b.w - 1 {
            // Deterministic per-window seed for stable lit pattern + flicker.
            let seed = Int((wx * 13 + wy * 7).rounded())
            let baseLit = Double(seed % 100) / 100.0 < b.lit
            let flicker = sin(now * 1.7 + Double(seed)) > 0.92  // rare blink
            if baseLit && !flicker {
                ctx.pushRect(wx, wy, 1, 1, b.winColor.opacity(0.92))
            } else {
                ctx.pushRect(wx, wy, 1, 1, Color(red: 0.04, green: 0.05, blue: 0.12))
            }
            wx += 2
        }
        wy += 2
    }
    // Vertical neon sign down the right side.
    if let sign = b.sign {
        let sx = x + b.w - 1.5
        let pulse = 0.6 + 0.4 * (0.5 + 0.5 * sin(now * 3 + Double(Int(b.cx))))
        ctx.pushRect(sx, b.top + 1, 1, h - 3, sign.opacity(pulse))
        ctx.pushRect(sx - 0.5, b.top + 1, 0.5, h - 3, sign.opacity(pulse * 0.4))
        ctx.pushRect(sx + 1, b.top + 1, 0.5, h - 3, sign.opacity(pulse * 0.4))
    }
}

private extension Color {
    /// Slight brighten for edge rim-light without importing a blend mode.
    func blended() -> Color {
        let c = resolveRGBA()
        return Color(red: min(1, c.0 + 0.12), green: min(1, c.1 + 0.12), blue: min(1, c.2 + 0.18))
    }
}

private func pushMoon(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat) {
    let glow = neonMagenta.opacity(0.16)
    ctx.pushRect(cx - 4, cy - 4, 8, 8, glow)
    ctx.pushRect(cx - 3, cy - 2, 6, 4, glow)
    ctx.pushRect(cx - 2, cy - 3, 4, 6, glow)
    let disc = Color(red: 0.96, green: 0.72, blue: 0.92)
    ctx.pushRect(cx - 2, cy - 1.5, 4, 3, disc)
    ctx.pushRect(cx - 1.5, cy - 2, 3, 4, disc)
    ctx.pushRect(cx - 0.5, cy - 1, 1.5, 1, Color(red: 0.80, green: 0.56, blue: 0.80))
}

/// Rain in art-pixel space (for the strip). Uses pushRect.
private func drawRainArt(_ ctx: inout GraphicsContext, now: Double, density: Int) {
    let drop = Color(red: 0.62, green: 0.82, blue: 1.0).opacity(0.30)
    var rng = SplittableRandomNumberGenerator(seed: 99)
    for _ in 0..<density {
        let baseX = CGFloat.random(in: 0..<worldArtW, using: &rng)
        let speed = CGFloat.random(in: 14..<26, using: &rng)
        let len = CGFloat.random(in: 1.5..<3.0, using: &rng)
        let y = (CGFloat.random(in: 0..<worldArtH, using: &rng) + CGFloat(now) * speed).truncatingRemainder(dividingBy: worldArtH)
        let x = (baseX - y * 0.3).truncatingRemainder(dividingBy: worldArtW)
        ctx.pushRect(x, y, 0.5, len, drop)
    }
}

/// Rain in point space (for the opened sky band). Uses raw fills.
private func drawRainPoints(_ ctx: inout GraphicsContext, now: Double, width: CGFloat, height: CGFloat, density: Int) {
    let drop = Color(red: 0.62, green: 0.82, blue: 1.0).opacity(0.26)
    var rng = SplittableRandomNumberGenerator(seed: 99)
    for _ in 0..<density {
        let baseX = CGFloat.random(in: 0..<width, using: &rng)
        let speed = CGFloat.random(in: 22..<40, using: &rng)
        let len = CGFloat.random(in: 3..<6, using: &rng)
        let y = (CGFloat.random(in: 0..<height, using: &rng) + CGFloat(now) * speed).truncatingRemainder(dividingBy: height)
        let x = (baseX - y * 0.3).truncatingRemainder(dividingBy: width)
        ctx.fill(Path(CGRect(x: x, y: y, width: 0.8, height: len)), with: .color(drop))
    }
}

private func drawCity(_ ctx: inout GraphicsContext, now: Double) {
    // Sky gradient: deep indigo up top, warmer haze near the skyline.
    ctx.pushRect(0, 0, worldArtW, worldArtH, Color(red: 0.05, green: 0.04, blue: 0.12))
    ctx.pushRect(0, floorArtY - 8, worldArtW, 8, Color(red: 0.16, green: 0.07, blue: 0.22).opacity(0.55))
    ctx.pushRect(0, floorArtY - 4, worldArtW, 4, Color(red: 0.30, green: 0.10, blue: 0.30).opacity(0.45))

    for s in cyberStars {
        let op = 0.4 + 0.4 * sin(s.2 + now * 1.3)
        if op > 0.1 {
            ctx.pushRect(s.0, s.1, 0.5, 0.5, Color(red: 0.8, green: 0.9, blue: 1).opacity(op))
        }
    }
    pushMoon(&ctx, cx: 118, cy: 5)

    for b in buildings { pushBuilding(&ctx, b, now: now) }

    // Wet street: dark asphalt with a neon-reflection sheen at the kerb.
    ctx.pushRect(0, floorArtY, worldArtW, worldArtH - floorArtY, Color(red: 0.06, green: 0.06, blue: 0.10))
    ctx.pushRect(0, floorArtY, worldArtW, 0.5, Color(red: 0.20, green: 0.40, blue: 0.55).opacity(0.5))
    // Smeared neon reflections on the wet ground.
    for b in buildings where b.sign != nil {
        let shimmer = 0.18 + 0.12 * sin(now * 2 + Double(Int(b.cx)))
        ctx.pushRect(b.cx - 2, floorArtY + 0.5, 4, 1, (b.sign ?? neonCyan).opacity(shimmer))
    }

    // Foreground street furniture.
    pushStreetLamp(&ctx, cx: 30, now: now)
    pushVent(&ctx, cx: 74, now: now)
    pushStreetLamp(&ctx, cx: 108, now: now)
    pushHydrantPole(&ctx, cx: 50)
    pushHydrantPole(&ctx, cx: 134)

    drawRainArt(&ctx, now: now, density: 34)
}

private func pushStreetLamp(_ ctx: inout GraphicsContext, cx: CGFloat, now: Double) {
    let pole = Color(red: 0.10, green: 0.12, blue: 0.18)
    ctx.pushRect(cx, floorArtY - 7, 1, 7, pole)
    ctx.pushRect(cx - 1.5, floorArtY - 7, 3, 1, pole)
    let glow = 0.55 + 0.25 * sin(now * 4 + Double(Int(cx)))
    ctx.pushRect(cx - 2, floorArtY - 7.5, 4, 1, neonCyan.opacity(glow))
    ctx.pushRect(cx - 3, floorArtY - 7, 6, 0.5, neonCyan.opacity(glow * 0.4))
}

private func pushVent(_ ctx: inout GraphicsContext, cx: CGFloat, now: Double) {
    let metal = Color(red: 0.16, green: 0.17, blue: 0.22)
    ctx.pushRect(cx - 3, floorArtY - 3, 6, 3, metal)
    ctx.pushRect(cx - 3, floorArtY - 3, 6, 0.5, Color(red: 0.28, green: 0.30, blue: 0.36))
    // Rising steam.
    let s = 0.10 + 0.10 * sin(now * 1.5)
    ctx.pushRect(cx - 1, floorArtY - 5 - CGFloat(s * 6), 2, 2, Color.white.opacity(s + 0.05))
}

private func pushHydrantPole(_ ctx: inout GraphicsContext, cx: CGFloat) {
    ctx.pushRect(cx, floorArtY - 3, 1.5, 3, Color(red: 0.40, green: 0.10, blue: 0.14))
    ctx.pushRect(cx - 0.5, floorArtY - 3.5, 2.5, 1, Color(red: 0.52, green: 0.14, blue: 0.18))
}

private func cyberSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
    // Stars tiled across the wide band (point space).
    var rng = SplittableRandomNumberGenerator(seed: 7)
    for _ in 0..<Int(width / 14) {
        let x = CGFloat.random(in: 0..<width, using: &rng)
        let y = CGFloat.random(in: 0..<max(1, height - 2), using: &rng)
        let ph = Double.random(in: 0..<(.pi * 2), using: &rng)
        let op = 0.4 + 0.4 * sin(ph + now * 1.2)
        if op > 0.12 {
            ctx.fill(Path(CGRect(x: x, y: y, width: 1.5, height: 1.5)),
                     with: .color(Color(red: 0.8, green: 0.9, blue: 1).opacity(op)))
        }
    }
    // A couple of high neon haze blooms drifting.
    for (i, color) in [neonMagenta, neonCyan].enumerated() {
        let x = (CGFloat(now * 6) + CGFloat(i) * width / 2).truncatingRemainder(dividingBy: width + 40) - 20
        ctx.fill(Path(CGRect(x: x, y: height * 0.4, width: 30, height: 6)),
                 with: .color(color.opacity(0.06)))
    }
    drawRainPoints(&ctx, now: now, width: width, height: height, density: Int(width / 18))
}
