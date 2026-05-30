// Underwater reef: layered blue water with slanted light rays, rising
// bubbles, drifting fish schools, swaying kelp, coral clusters, and a
// sandy seabed with shells, a starfish, and a little treasure chest.
import SwiftUI

struct ReefTheme: WorldTheme {
    func skyColor(now: Double) -> Color { Color(red: 0.06, green: 0.36, blue: 0.56) }
    func isNight(now: Double) -> Bool { false }

    func drawWorld(_ ctx: inout GraphicsContext, now: Double) {
        drawReef(&ctx, now: now)
    }

    func drawExtraSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
        reefSkyBand(&ctx, width: width, height: height, now: now)
    }
}

private let bubbleSeed: [(CGFloat, Double, CGFloat)] = {
    var rng = SplittableRandomNumberGenerator(seed: 17)
    var out: [(CGFloat, Double, CGFloat)] = []
    for _ in 0..<16 {
        out.append((
            CGFloat.random(in: 4..<146, using: &rng),  // x
            Double.random(in: 1.0..<2.6, using: &rng),  // speed
            CGFloat.random(in: 0.5..<1.0, using: &rng)  // size
        ))
    }
    return out
}()

private struct FishLane { let y: CGFloat; let speed: CGFloat; let color: Color; let count: Int; let dir: CGFloat }
private let fishLanes: [FishLane] = [
    FishLane(y: 5,  speed: 4.0, color: Color(red: 1.00, green: 0.62, blue: 0.22), count: 4, dir: 1),
    FishLane(y: 9,  speed: 2.6, color: Color(red: 0.96, green: 0.84, blue: 0.30), count: 5, dir: -1),
    FishLane(y: 13, speed: 3.3, color: Color(red: 0.46, green: 0.82, blue: 0.96), count: 3, dir: 1),
]

private func pushLightRays(_ ctx: inout GraphicsContext, now: Double) {
    // Soft slanted beams from the surface; gently brighten/dim.
    let cols: [CGFloat] = [20, 58, 96, 130]
    for (i, c) in cols.enumerated() {
        let pulse = 0.06 + 0.05 * (0.5 + 0.5 * sin(now * 0.6 + Double(i)))
        var dy: CGFloat = 0
        while dy < floorArtY {
            let x = c + dy * 0.35
            ctx.pushRect(x, dy, 3, 1, Color(red: 0.70, green: 0.92, blue: 1.0).opacity(pulse))
            dy += 1
        }
    }
}

private func pushFish(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, color: Color, dir: CGFloat) {
    // Body + tail; tail points opposite the travel direction.
    ctx.pushRect(cx - 1, cy, 2.5, 1, color)
    ctx.pushRect(cx - 0.5, cy - 0.5, 1.5, 2, color)
    let tailX = dir > 0 ? cx - 1.5 : cx + 1
    ctx.pushRect(tailX, cy - 0.5, 0.5, 2, color.opacity(0.85))
    // Eye.
    let eyeX = dir > 0 ? cx + 0.5 : cx - 0.5
    ctx.pushRect(eyeX, cy, 0.5, 0.5, Color.black.opacity(0.6))
}

private func pushKelp(_ ctx: inout GraphicsContext, cx: CGFloat, height: CGFloat, now: Double, phase: Double) {
    let dark = Color(red: 0.06, green: 0.40, blue: 0.20)
    let main = Color(red: 0.12, green: 0.58, blue: 0.26)
    var dy: CGFloat = 0
    while dy < height {
        let sway = sin(now * 1.2 + phase + Double(dy) * 0.4) * Double(dy / height) * 2
        let x = cx + CGFloat(sway)
        ctx.pushRect(x, floorArtY - dy, 1, 1, dy.truncatingRemainder(dividingBy: 2) < 1 ? main : dark)
        dy += 1
    }
}

private func pushCoral(_ ctx: inout GraphicsContext, cx: CGFloat, color: Color, tip: Color) {
    // Branching coral on the seabed.
    ctx.pushRect(cx - 0.5, floorArtY - 3, 1.5, 3, color)
    ctx.pushRect(cx - 2.5, floorArtY - 4, 1.5, 2, color)
    ctx.pushRect(cx + 1, floorArtY - 5, 1.5, 3, color)
    ctx.pushRect(cx - 2.5, floorArtY - 5, 1, 1, tip)
    ctx.pushRect(cx + 1.5, floorArtY - 6, 1, 1, tip)
    ctx.pushRect(cx - 0.5, floorArtY - 4, 1, 1, tip)
}

private func pushAnemone(_ ctx: inout GraphicsContext, cx: CGFloat, now: Double) {
    let base = Color(red: 0.86, green: 0.36, blue: 0.62)
    let tip  = Color(red: 1.0, green: 0.66, blue: 0.82)
    ctx.pushRect(cx - 1.5, floorArtY - 1.5, 3, 1.5, base)
    for i in -1...1 {
        let sway = sin(now * 2 + Double(i)) * 0.4
        let x = cx + CGFloat(i) + CGFloat(sway)
        ctx.pushRect(x, floorArtY - 3, 0.5, 1.5, tip)
    }
}

private func pushStarfish(_ ctx: inout GraphicsContext, cx: CGFloat) {
    let c = Color(red: 0.98, green: 0.52, blue: 0.20)
    ctx.pushRect(cx - 1.5, floorArtY - 0.5, 3, 0.5, c)
    ctx.pushRect(cx - 0.5, floorArtY - 1.5, 1, 1.5, c)
    ctx.pushRect(cx - 1, floorArtY - 1, 2, 0.5, c)
}

private func pushShell(_ ctx: inout GraphicsContext, cx: CGFloat) {
    let c = Color(red: 0.94, green: 0.84, blue: 0.78)
    let line = Color(red: 0.78, green: 0.58, blue: 0.56)
    ctx.pushRect(cx - 1, floorArtY - 1, 2, 1, c)
    ctx.pushRect(cx - 0.5, floorArtY - 1.5, 1, 0.5, c)
    ctx.pushRect(cx, floorArtY - 1, 0.5, 1, line)
}

private func pushChest(_ ctx: inout GraphicsContext, cx: CGFloat, now: Double) {
    let wood = Color(red: 0.42, green: 0.26, blue: 0.12)
    let band = Color(red: 0.86, green: 0.70, blue: 0.28)
    ctx.pushRect(cx - 2.5, floorArtY - 2.5, 5, 2.5, wood)
    ctx.pushRect(cx - 2.5, floorArtY - 3.5, 5, 1, wood)
    ctx.pushRect(cx - 2.5, floorArtY - 2.5, 5, 0.5, band)
    ctx.pushRect(cx - 0.5, floorArtY - 3, 1, 1, band)
    // Sparkle.
    if sin(now * 3) > 0.6 {
        ctx.pushRect(cx + 1.5, floorArtY - 4, 0.5, 0.5, Color.white)
    }
}

private func drawBubbles(_ ctx: inout GraphicsContext, now: Double) {
    let bub = Color(red: 0.78, green: 0.94, blue: 1.0).opacity(0.5)
    for b in bubbleSeed {
        let y = floorArtY - CGFloat((now * b.1).truncatingRemainder(dividingBy: Double(floorArtY)))
        let wobble = sin(now * 2 + Double(b.0)) * 0.6
        ctx.pushRect(b.0 + CGFloat(wobble), y, b.2, b.2, bub)
    }
}

private func drawReef(_ ctx: inout GraphicsContext, now: Double) {
    // Water column: lighter near the surface, deeper blue toward the bed.
    ctx.pushRect(0, 0, worldArtW, worldArtH, Color(red: 0.08, green: 0.42, blue: 0.62))
    ctx.pushRect(0, 0, worldArtW, 6, Color(red: 0.16, green: 0.56, blue: 0.74).opacity(0.6))
    ctx.pushRect(0, floorArtY - 6, worldArtW, 6, Color(red: 0.04, green: 0.26, blue: 0.44).opacity(0.5))

    pushLightRays(&ctx, now: now)

    // Fish schools.
    for lane in fishLanes {
        let spacing = worldArtW / CGFloat(lane.count)
        for i in 0..<lane.count {
            let raw = CGFloat(i) * spacing + lane.dir * CGFloat(now) * lane.speed
            let x = ((raw.truncatingRemainder(dividingBy: worldArtW + 8)) + worldArtW + 8).truncatingRemainder(dividingBy: worldArtW + 8) - 4
            let bob = sin(now * 2 + Double(i)) * 0.6
            pushFish(&ctx, cx: x, cy: lane.y + CGFloat(bob), color: lane.color, dir: lane.dir)
        }
    }

    drawBubbles(&ctx, now: now)

    // Swaying kelp behind the seabed props.
    pushKelp(&ctx, cx: 12, height: 12, now: now, phase: 0)
    pushKelp(&ctx, cx: 16, height: 9,  now: now, phase: 1.2)
    pushKelp(&ctx, cx: 132, height: 11, now: now, phase: 0.6)
    pushKelp(&ctx, cx: 137, height: 8,  now: now, phase: 2.0)

    // Sandy seabed.
    ctx.pushRect(0, floorArtY, worldArtW, worldArtH - floorArtY, Color(red: 0.86, green: 0.78, blue: 0.54))
    ctx.pushRect(0, floorArtY - 0.5, worldArtW, 0.5, Color(red: 0.92, green: 0.86, blue: 0.64))

    // Seabed life.
    pushCoral(&ctx, cx: 34, color: Color(red: 0.92, green: 0.38, blue: 0.52), tip: Color(red: 1.0, green: 0.66, blue: 0.74))
    pushCoral(&ctx, cx: 64, color: Color(red: 0.62, green: 0.36, blue: 0.86), tip: Color(red: 0.82, green: 0.62, blue: 1.0))
    pushCoral(&ctx, cx: 104, color: Color(red: 0.98, green: 0.56, blue: 0.24), tip: Color(red: 1.0, green: 0.78, blue: 0.40))
    pushAnemone(&ctx, cx: 50, now: now)
    pushAnemone(&ctx, cx: 118, now: now)
    pushChest(&ctx, cx: 84, now: now)
    pushStarfish(&ctx, cx: 26)
    pushStarfish(&ctx, cx: 96)
    pushShell(&ctx, cx: 74)
    pushShell(&ctx, cx: 128)
}

private func reefSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
    // Toward the surface: brighter, with slanted light shafts and bubbles.
    ctx.fill(Path(CGRect(x: 0, y: 0, width: width, height: height)),
             with: .color(Color(red: 0.14, green: 0.52, blue: 0.72).opacity(0.5)))
    let cols = Int(width / 60)
    for i in 0...max(1, cols) {
        let pulse = 0.05 + 0.05 * (0.5 + 0.5 * sin(now * 0.6 + Double(i)))
        let baseX = CGFloat(i) * 60 + 10
        var y: CGFloat = 0
        while y < height {
            ctx.fill(Path(CGRect(x: baseX + y * 0.35, y: y, width: 5, height: 2)),
                     with: .color(Color(red: 0.74, green: 0.94, blue: 1.0).opacity(pulse)))
            y += 2
        }
    }
    // Bubbles rising through the band.
    var rng = SplittableRandomNumberGenerator(seed: 31)
    for _ in 0..<Int(width / 24) {
        let bx = CGFloat.random(in: 0..<width, using: &rng)
        let spd = Double.random(in: 6..<14, using: &rng)
        let y = height - CGFloat((now * spd).truncatingRemainder(dividingBy: Double(max(1, height))))
        ctx.fill(Path(CGRect(x: bx, y: y, width: 2, height: 2)),
                 with: .color(Color(red: 0.78, green: 0.94, blue: 1.0).opacity(0.4)))
    }
}
