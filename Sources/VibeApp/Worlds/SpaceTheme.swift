// Orbital void: a deep starfield, a soft nebula band, a ringed planet
// and small moon, a drifting satellite, over a grey regolith surface
// with craters, rocks, a lander and a flag.
import SwiftUI

struct SpaceTheme: WorldTheme {
    func skyColor(now: Double) -> Color { Color(red: 0.02, green: 0.02, blue: 0.07) }
    func isNight(now: Double) -> Bool { true }

    func drawWorld(_ ctx: inout GraphicsContext, now: Double) {
        drawSpace(&ctx, now: now)
    }

    func drawExtraSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
        spaceSkyBand(&ctx, width: width, height: height, now: now)
    }
}

private let spaceStars: [(CGFloat, CGFloat, Double, CGFloat)] = {
    var rng = SplittableRandomNumberGenerator(seed: 23)
    var out: [(CGFloat, CGFloat, Double, CGFloat)] = []
    for _ in 0..<34 {
        out.append((
            CGFloat.random(in: 0..<worldArtW, using: &rng),
            CGFloat.random(in: 0..<(floorArtY - 1), using: &rng),
            Double.random(in: 0..<(.pi * 2), using: &rng),
            CGFloat.random(in: 0.5..<1.0, using: &rng)
        ))
    }
    return out
}()

/// Filled pixel-art disc (rows of varying width) in art space.
private func pushDisc(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, r: CGFloat, _ color: Color) {
    var dy: CGFloat = -r
    while dy <= r {
        let w = (r * r - dy * dy).squareRoot()
        if w > 0 { ctx.pushRect(cx - w, cy + dy, w * 2, 1, color) }
        dy += 1
    }
}

private func pushPlanet(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, now: Double) {
    // Soft glow.
    pushDisc(&ctx, cx: cx, cy: cy, r: 7, Color(red: 0.30, green: 0.22, blue: 0.42).opacity(0.18))
    // Body with banding.
    pushDisc(&ctx, cx: cx, cy: cy, r: 5, Color(red: 0.78, green: 0.46, blue: 0.32))
    ctx.pushRect(cx - 5, cy - 1.5, 10, 1, Color(red: 0.62, green: 0.34, blue: 0.26).opacity(0.7))
    ctx.pushRect(cx - 5, cy + 1.5, 10, 1, Color(red: 0.90, green: 0.60, blue: 0.42).opacity(0.5))
    ctx.pushRect(cx - 3, cy - 3, 4, 1, Color(red: 0.92, green: 0.66, blue: 0.48).opacity(0.6))
    // Ring (drawn as a thin ellipse band crossing the body).
    let ring = Color(red: 0.86, green: 0.82, blue: 0.70).opacity(0.7)
    ctx.pushRect(cx - 8, cy + 0.5, 16, 0.5, ring)
    ctx.pushRect(cx - 7, cy, 14, 0.5, ring.opacity(0.5))
}

private func pushMoon(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat) {
    pushDisc(&ctx, cx: cx, cy: cy, r: 2.5, Color(red: 0.80, green: 0.82, blue: 0.88))
    ctx.pushRect(cx - 1, cy - 0.5, 1, 1, Color(red: 0.62, green: 0.64, blue: 0.72))
    ctx.pushRect(cx + 0.5, cy + 0.5, 0.5, 0.5, Color(red: 0.62, green: 0.64, blue: 0.72))
}

private func pushSatellite(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, now: Double) {
    let body = Color(red: 0.78, green: 0.80, blue: 0.86)
    let panel = Color(red: 0.20, green: 0.42, blue: 0.78)
    let panelHi = Color(red: 0.42, green: 0.66, blue: 0.96)
    ctx.pushRect(cx - 1, cy - 1, 2, 2, body)          // core
    ctx.pushRect(cx - 4, cy - 0.5, 2.5, 1.5, panel)   // left panel
    ctx.pushRect(cx + 1.5, cy - 0.5, 2.5, 1.5, panel) // right panel
    ctx.pushRect(cx - 4, cy - 0.5, 2.5, 0.5, panelHi)
    ctx.pushRect(cx + 1.5, cy - 0.5, 2.5, 0.5, panelHi)
    // Blinking beacon.
    if sin(now * 4) > 0 {
        ctx.pushRect(cx - 0.5, cy - 2, 0.5, 0.5, Color(red: 1, green: 0.3, blue: 0.3))
    }
}

private func pushCrater(_ ctx: inout GraphicsContext, cx: CGFloat, w: CGFloat) {
    let dark = Color(red: 0.20, green: 0.19, blue: 0.23)
    let rim  = Color(red: 0.46, green: 0.44, blue: 0.50)
    ctx.pushRect(cx - w / 2, floorArtY + 0.5, w, 1, dark)
    ctx.pushRect(cx - w / 2, floorArtY + 0.5, w, 0.5, rim.opacity(0.7))
}

private func pushSpaceRock(_ ctx: inout GraphicsContext, cx: CGFloat) {
    let stone = Color(red: 0.40, green: 0.38, blue: 0.44)
    let hi    = Color(red: 0.58, green: 0.56, blue: 0.62)
    ctx.pushRect(cx - 1.5, floorArtY - 1.5, 3, 1.5, stone)
    ctx.pushRect(cx - 0.5, floorArtY - 2, 1.5, 0.5, stone)
    ctx.pushRect(cx - 0.5, floorArtY - 1.5, 0.5, 0.5, hi)
}

private func pushLander(_ ctx: inout GraphicsContext, cx: CGFloat) {
    let metal = Color(red: 0.74, green: 0.72, blue: 0.66)
    let gold  = Color(red: 0.86, green: 0.70, blue: 0.28)
    let leg   = Color(red: 0.50, green: 0.49, blue: 0.46)
    // Foil-wrapped body.
    ctx.pushRect(cx - 2.5, floorArtY - 5, 5, 3, gold)
    ctx.pushRect(cx - 2.5, floorArtY - 5, 5, 0.5, metal)
    ctx.pushRect(cx - 1.5, floorArtY - 6, 3, 1, metal)   // antenna mast base
    ctx.pushRect(cx, floorArtY - 8, 0.5, 2, metal)       // antenna
    // Legs.
    ctx.pushRect(cx - 3, floorArtY - 2, 0.5, 2, leg)
    ctx.pushRect(cx + 2.5, floorArtY - 2, 0.5, 2, leg)
    ctx.pushRect(cx - 3.5, floorArtY - 0.5, 1, 0.5, leg)
    ctx.pushRect(cx + 2.5, floorArtY - 0.5, 1, 0.5, leg)
}

private func pushFlag(_ ctx: inout GraphicsContext, cx: CGFloat, now: Double) {
    let pole = Color(red: 0.80, green: 0.80, blue: 0.84)
    ctx.pushRect(cx, floorArtY - 6, 0.5, 6, pole)
    let wave = sin(now * 2) * 0.5
    let cloth = Color(red: 0.86, green: 0.20, blue: 0.28)
    ctx.pushRect(cx + 0.5, floorArtY - 6, 3, 2, cloth)
    ctx.pushRect(cx + 3, floorArtY - 6 + CGFloat(wave), 0.5, 2, cloth.opacity(0.8))
}

private func drawStarfieldArt(_ ctx: inout GraphicsContext, now: Double) {
    for s in spaceStars {
        let op = 0.35 + 0.5 * (0.5 + 0.5 * sin(s.2 + now * 1.6))
        ctx.pushRect(s.0, s.1, s.3, s.3, Color(red: 0.92, green: 0.95, blue: 1).opacity(op))
    }
}

private func drawSpace(_ ctx: inout GraphicsContext, now: Double) {
    ctx.pushRect(0, 0, worldArtW, worldArtH, Color(red: 0.02, green: 0.02, blue: 0.07))
    // Nebula bands.
    ctx.pushRect(0, 4, worldArtW, 5, Color(red: 0.28, green: 0.16, blue: 0.40).opacity(0.16))
    ctx.pushRect(0, 7, worldArtW, 4, Color(red: 0.12, green: 0.28, blue: 0.42).opacity(0.14))

    drawStarfieldArt(&ctx, now: now)

    pushPlanet(&ctx, cx: 116, cy: 6, now: now)
    pushMoon(&ctx, cx: 36, cy: 4)

    // Drifting satellite.
    let satX = (20 + CGFloat(now * 3)).truncatingRemainder(dividingBy: worldArtW + 20) - 10
    pushSatellite(&ctx, cx: satX, cy: 11, now: now)

    // Regolith surface.
    ctx.pushRect(0, floorArtY, worldArtW, worldArtH - floorArtY, Color(red: 0.30, green: 0.28, blue: 0.33))
    ctx.pushRect(0, floorArtY - 0.5, worldArtW, 0.5, Color(red: 0.50, green: 0.48, blue: 0.54))

    pushCrater(&ctx, cx: 24, w: 8)
    pushCrater(&ctx, cx: 70, w: 6)
    pushCrater(&ctx, cx: 110, w: 9)

    pushSpaceRock(&ctx, cx: 14)
    pushSpaceRock(&ctx, cx: 58)
    pushSpaceRock(&ctx, cx: 96)
    pushSpaceRock(&ctx, cx: 138)
    pushLander(&ctx, cx: 84)
    pushFlag(&ctx, cx: 44, now: now)
}

private func spaceSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
    // Nebula wash.
    ctx.fill(Path(CGRect(x: 0, y: height * 0.3, width: width, height: height * 0.4)),
             with: .color(Color(red: 0.26, green: 0.16, blue: 0.40).opacity(0.12)))
    // Stars tiled across the wide band.
    var rng = SplittableRandomNumberGenerator(seed: 5)
    for _ in 0..<Int(width / 8) {
        let x = CGFloat.random(in: 0..<width, using: &rng)
        let y = CGFloat.random(in: 0..<max(1, height - 2), using: &rng)
        let ph = Double.random(in: 0..<(.pi * 2), using: &rng)
        let sz = CGFloat.random(in: 1..<2, using: &rng)
        let op = 0.35 + 0.5 * (0.5 + 0.5 * sin(ph + now * 1.6))
        ctx.fill(Path(CGRect(x: x, y: y, width: sz, height: sz)),
                 with: .color(Color(red: 0.92, green: 0.95, blue: 1).opacity(op)))
    }
}
