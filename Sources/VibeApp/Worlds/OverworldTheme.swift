// The original 8-bit overworld: blue sky, mountains, hills, a Mario-ish
// foreground of pipes, bushes, mushrooms, and ? blocks, with a full
// day/dusk/night/dawn cycle. The reference world the closed pill was
// first tuned against.
import SwiftUI

struct OverworldTheme: WorldTheme {
    func skyColor(now: Double) -> Color { currentTimeOfDay().sky }
    func isNight(now: Double) -> Bool { currentTimeOfDay().isNight }

    func drawWorld(_ ctx: inout GraphicsContext, now: Double) {
        drawLandscape(&ctx, now: now)
        drawForeground(&ctx, now: now)
    }

    func drawExtraSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double) {
        overworldSkyBand(&ctx, width: width, height: height, now: now, tod: currentTimeOfDay())
    }
}

private let starPositions: [(CGFloat, CGFloat, Double)] = {
    var rng = SplittableRandomNumberGenerator(seed: 7)
    var out: [(CGFloat, CGFloat, Double)] = []
    for _ in 0..<14 {
        let x = CGFloat.random(in: 6..<(worldArtW - 6), using: &rng)
        let y = CGFloat.random(in: 1..<10, using: &rng)
        let phase = Double.random(in: 0..<(.pi * 2), using: &rng)
        out.append((x, y, phase))
    }
    return out
}()

private func pushCloud(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, color: Color) {
    ctx.pushRect(cx,     cy + 1.5, 2.5, 1.5, color)
    ctx.pushRect(cx + 2, cy + 0.5, 3,   2.5, color)
    ctx.pushRect(cx + 5, cy + 1,   2.5, 2,   color)
}

private func pushMountain(_ ctx: inout GraphicsContext, cx: CGFloat, peakY: CGFloat, baseHalf: CGFloat, color: Color) {
    let h = floorArtY - peakY
    var dy: CGFloat = 0
    while dy < h {
        let w = min(baseHalf * 2 + 1, dy * 2 + 1)
        ctx.pushRect(cx - floor(w / 2), peakY + dy, w, 1, color)
        dy += 1
    }
}

private func pushHill(_ ctx: inout GraphicsContext, cx: CGFloat, baseW: CGFloat, color: Color) {
    let h = floor(baseW / 3)
    var dy: CGFloat = 0
    while dy < h {
        let w = max(baseW - dy * 2, 4)
        ctx.pushRect(cx - floor(w / 2), floorArtY - h + dy, w, 1, color)
        dy += 1
    }
}

private func pushTinyTree(_ ctx: inout GraphicsContext, cx: CGFloat, baseY: CGFloat, isNight: Bool, alpha: Double = 1) {
    let trunk = (isNight ? Color(red: 0.16, green: 0.10, blue: 0.04) : Color(red: 0.28, green: 0.16, blue: 0.06)).opacity(alpha)
    let leaf  = (isNight ? Color(red: 0.04, green: 0.16, blue: 0.06) : Color(red: 0.14, green: 0.50, blue: 0.18)).opacity(alpha)
    ctx.pushRect(cx,     baseY - 1, 1, 1, trunk)
    ctx.pushRect(cx - 1, baseY - 3, 3, 2, leaf)
}

private func pushTinyHouse(_ ctx: inout GraphicsContext, cx: CGFloat, baseY: CGFloat, isNight: Bool, alpha: Double = 1) {
    let wall = (isNight ? Color(red: 0.30, green: 0.18, blue: 0.08) : Color(red: 0.70, green: 0.40, blue: 0.16)).opacity(alpha)
    let roof = (isNight ? Color(red: 0.14, green: 0.04, blue: 0.04) : Color(red: 0.44, green: 0.12, blue: 0.08)).opacity(alpha)
    ctx.pushRect(cx - 2, baseY - 2, 4, 2, wall)
    ctx.pushRect(cx - 2, baseY - 3, 4, 1, roof)
}

private func pushBush(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let MAIN  = Color(red: 0.18, green: 0.78, blue: 0.22).opacity(alpha)
    let DARK  = Color(red: 0.04, green: 0.36, blue: 0.10).opacity(alpha)
    let LIGHT = Color(red: 0.50, green: 0.96, blue: 0.36).opacity(alpha)
    let bumpW: CGFloat = 2
    let gap: CGFloat = 1
    let totalW: CGFloat = 3 * bumpW + 2 * gap
    let baseY = floorArtY - 1
    let x = cx - floor(totalW / 2)
    ctx.pushRect(x,                      baseY - 1.5, bumpW, 1, MAIN)
    ctx.pushRect(x + bumpW + gap,        baseY - 1.5, bumpW, 1, MAIN)
    ctx.pushRect(x + 2 * (bumpW + gap),  baseY - 1.5, bumpW, 1, MAIN)
    ctx.pushRect(x, baseY - 0.5, totalW, 1, MAIN)
    ctx.pushRect(x + 1,                      baseY - 1.5, 0.5, 0.5, LIGHT)
    ctx.pushRect(x + bumpW + gap + 1,        baseY - 1.5, 0.5, 0.5, LIGHT)
    ctx.pushRect(x + 2 * (bumpW + gap) + 1,  baseY - 1.5, 0.5, 0.5, LIGHT)
    ctx.pushRect(x, baseY, totalW, 1, DARK)
}

private func pushPipe(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let DARK = Color(red: 0.04, green: 0.32, blue: 0.10).opacity(alpha)
    let MAIN = Color(red: 0.10, green: 0.66, blue: 0.20).opacity(alpha)
    let HIGH = Color(red: 0.50, green: 0.94, blue: 0.32).opacity(alpha)
    let lipW: CGFloat = 5
    let lipH: CGFloat = 1.5
    let shaftW: CGFloat = 3.5
    let shaftH: CGFloat = 3
    let lipX = cx - floor(lipW / 2)
    let shaftX = cx - floor(shaftW / 2)
    let lipY = floorArtY - lipH - shaftH
    let shaftY = floorArtY - shaftH
    ctx.pushRect(shaftX, shaftY, shaftW, shaftH, MAIN)
    ctx.pushRect(shaftX, shaftY, 0.5, shaftH, DARK)
    ctx.pushRect(shaftX + shaftW - 0.5, shaftY, 0.5, shaftH, DARK)
    ctx.pushRect(shaftX + 0.5, shaftY, 0.5, shaftH, HIGH)
    ctx.pushRect(lipX, lipY, lipW, lipH, MAIN)
    ctx.pushRect(lipX, lipY, 0.5, lipH, DARK)
    ctx.pushRect(lipX + lipW - 0.5, lipY, 0.5, lipH, DARK)
    ctx.pushRect(lipX, lipY, lipW, 0.5, DARK)
    ctx.pushRect(lipX + 0.5, lipY + 0.5, 0.5, 0.5, HIGH)
}

private func pushFlower(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let PETAL  = Color(red: 1.00, green: 0.94, blue: 0.28).opacity(alpha)
    let PETAL2 = Color(red: 0.96, green: 0.78, blue: 0.16).opacity(alpha)
    let CENTER = Color(red: 0.96, green: 0.30, blue: 0.16).opacity(alpha)
    let STEM   = Color(red: 0.08, green: 0.52, blue: 0.16).opacity(alpha)
    ctx.pushRect(cx,     floorArtY - 4, 1, 3, STEM)
    ctx.pushRect(cx - 2, floorArtY - 6, 5, 2, PETAL)
    ctx.pushRect(cx - 1, floorArtY - 7, 3, 1, PETAL)
    ctx.pushRect(cx - 1, floorArtY - 4, 3, 1, PETAL2)
    ctx.pushRect(cx,     floorArtY - 5, 1, 1, CENTER)
}

private func pushFencePost(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let WOOD = Color(red: 0.92, green: 0.82, blue: 0.62).opacity(alpha)
    let DARK = Color(red: 0.42, green: 0.28, blue: 0.12).opacity(alpha)
    ctx.pushRect(cx,     floorArtY - 3, 2, 3, WOOD)
    ctx.pushRect(cx,     floorArtY - 3, 0.5, 3, DARK)
    ctx.pushRect(cx + 1.5, floorArtY - 3, 0.5, 3, DARK)
    ctx.pushRect(cx,     floorArtY - 4, 2, 1, WOOD)
}

private func pushRock(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let STONE = Color(red: 0.62, green: 0.60, blue: 0.62).opacity(alpha)
    let DARK  = Color(red: 0.28, green: 0.26, blue: 0.32).opacity(alpha)
    let HI    = Color(red: 0.84, green: 0.82, blue: 0.84).opacity(alpha)
    ctx.pushRect(cx - 2, floorArtY - 2, 4, 2, STONE)
    ctx.pushRect(cx - 1, floorArtY - 3, 2.5, 1, STONE)
    ctx.pushRect(cx - 1, floorArtY - 3, 1, 1, HI)
    ctx.pushRect(cx - 2, floorArtY - 0.5, 4, 0.5, DARK)
}

private func pushLamppost(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let POLE = Color(red: 0.16, green: 0.16, blue: 0.22).opacity(alpha)
    let LAMP = Color(red: 1.00, green: 0.92, blue: 0.40).opacity(alpha)
    let GLOW = Color(red: 1.00, green: 0.86, blue: 0.22).opacity(alpha * 0.55)
    ctx.pushRect(cx,     2,  1, floorArtY - 2, POLE)
    ctx.pushRect(cx - 2, 2,  5, 1.5, POLE)
    ctx.pushRect(cx - 1.5, 2.5, 4, 1, LAMP)
    ctx.pushRect(cx - 2.5, 3.5, 6, 0.5, GLOW)
}

private func pushBarrel(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let WOOD = Color(red: 0.62, green: 0.34, blue: 0.16).opacity(alpha)
    let HOOP = Color(red: 0.20, green: 0.14, blue: 0.08).opacity(alpha)
    let HI   = Color(red: 0.86, green: 0.56, blue: 0.28).opacity(alpha)
    ctx.pushRect(cx - 2, floorArtY - 4, 4, 4, WOOD)
    ctx.pushRect(cx - 2, floorArtY - 4, 4, 0.5, HOOP)
    ctx.pushRect(cx - 2, floorArtY - 2.5, 4, 0.5, HOOP)
    ctx.pushRect(cx - 2, floorArtY - 0.5, 4, 0.5, HOOP)
    ctx.pushRect(cx - 1.5, floorArtY - 3.5, 0.5, 3, HI)
}

private func pushSignpost(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let POST = Color(red: 0.48, green: 0.30, blue: 0.14).opacity(alpha)
    let SIGN = Color(red: 0.86, green: 0.72, blue: 0.40).opacity(alpha)
    let TEXT = Color(red: 0.16, green: 0.10, blue: 0.04).opacity(alpha)
    ctx.pushRect(cx,     floorArtY - 5, 1, 5, POST)
    ctx.pushRect(cx - 2, floorArtY - 6, 5, 3, SIGN)
    ctx.pushRect(cx - 1, floorArtY - 5, 1, 0.5, TEXT)
    ctx.pushRect(cx + 0.5, floorArtY - 5, 1, 0.5, TEXT)
    ctx.pushRect(cx - 1, floorArtY - 4, 2.5, 0.5, TEXT)
}

private func pushMailbox(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1) {
    let POST = Color(red: 0.34, green: 0.22, blue: 0.10).opacity(alpha)
    let BOX  = Color(red: 0.22, green: 0.48, blue: 0.74).opacity(alpha)
    let FLAG = Color(red: 0.92, green: 0.18, blue: 0.18).opacity(alpha)
    ctx.pushRect(cx,     floorArtY - 4, 1, 4, POST)
    ctx.pushRect(cx - 1.5, floorArtY - 6, 4, 2, BOX)
    ctx.pushRect(cx + 2, floorArtY - 7, 1.5, 1, FLAG)
}

private func pushMushroom(_ ctx: inout GraphicsContext, cx: CGFloat, alpha: Double = 1, time t: Double) {
    let CAP  = Color(red: 0.92, green: 0.18, blue: 0.18).opacity(alpha)
    let SPOT = Color(red: 1.00, green: 0.92, blue: 0.86).opacity(alpha)
    let STEM = Color(red: 1.00, green: 0.92, blue: 0.80).opacity(alpha)
    let DARK = Color(red: 0.34, green: 0.04, blue: 0.04).opacity(alpha)
    let EYE  = Color(red: 0.04, green: 0.04, blue: 0.10).opacity(alpha)
    let capW: CGFloat = 3
    let capH: CGFloat = 1.5
    let stemW: CGFloat = 1.5
    let stemH: CGFloat = 1.5
    let capX = cx - floor(capW / 2)
    let capY = floorArtY - stemH - capH
    ctx.pushRect(capX, capY, capW, capH, CAP)
    ctx.pushRect(capX, capY, capW, 0.5, DARK)
    ctx.pushRect(capX, capY, 0.5, capH, DARK)
    ctx.pushRect(capX + capW - 0.5, capY, 0.5, capH, DARK)
    ctx.pushRect(capX + 0.5, capY + 0.5, 0.5, 0.5, SPOT)
    ctx.pushRect(capX + 2,   capY + capH - 0.5, 0.5, 0.5, SPOT)
    let stemX = cx - floor(stemW / 2)
    let stemY = floorArtY - stemH
    ctx.pushRect(stemX, stemY, stemW, stemH, STEM)
    ctx.pushRect(stemX, stemY, 0.5, stemH, DARK)
    ctx.pushRect(stemX + stemW - 0.5, stemY, 0.5, stemH, DARK)
    let phase = (t + Double(cx) * 0.13).truncatingRemainder(dividingBy: 7)
    let blink = phase < 0.15
    if blink {
        ctx.pushRect(stemX + 0.5, stemY + 0.75, 0.5, 0.5, EYE)
        ctx.pushRect(stemX + stemW - 1, stemY + 0.75, 0.5, 0.5, EYE)
    } else {
        ctx.pushRect(stemX + 0.5, stemY + 0.5, 0.5, 1, EYE)
        ctx.pushRect(stemX + stemW - 1, stemY + 0.5, 0.5, 1, EYE)
    }
}

private func pushBrickBlock(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, alpha: Double = 1) {
    let BRICK = Color(red: 0.82, green: 0.42, blue: 0.10).opacity(alpha)
    let DARK  = Color(red: 0.30, green: 0.14, blue: 0.04).opacity(alpha)
    let HI    = Color(red: 1.00, green: 0.66, blue: 0.22).opacity(alpha)
    let w: CGFloat = 2.5
    let h: CGFloat = 2.5
    let x = cx - floor(w / 2)
    ctx.pushRect(x, cy, w, h, BRICK)
    ctx.pushRect(x, cy, w, 0.5, DARK)
    ctx.pushRect(x, cy + h - 0.5, w, 0.5, DARK)
    ctx.pushRect(x, cy, 0.5, h, DARK)
    ctx.pushRect(x + w - 0.5, cy, 0.5, h, DARK)
    ctx.pushRect(x, cy + h / 2 - 0.25, w, 0.5, DARK)
    ctx.pushRect(x + 0.5, cy + 0.5, 0.5, 0.5, HI)
}

private func pushQuestionBlock(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, alpha: Double = 1, time t: Double) {
    let pulse = 0.78 + 0.22 * (0.5 + 0.5 * sin(t * 2.5))
    let MAIN = Color(red: 0.98, green: 0.66, blue: 0.18).opacity(alpha)
    let DARK = Color(red: 0.32, green: 0.16, blue: 0.04).opacity(alpha)
    let HI   = Color(red: 1.00, green: 0.92, blue: 0.40).opacity(alpha * pulse)
    let w: CGFloat = 2.5
    let h: CGFloat = 2.5
    let x = cx - floor(w / 2)
    ctx.pushRect(x, cy, w, h, MAIN)
    ctx.pushRect(x, cy, w, 0.5, DARK)
    ctx.pushRect(x, cy + h - 0.5, w, 0.5, DARK)
    ctx.pushRect(x, cy, 0.5, h, DARK)
    ctx.pushRect(x + w - 0.5, cy, 0.5, h, DARK)
    let qx = x + w / 2
    ctx.pushRect(qx - 0.5, cy + 0.75, 1.5, 0.5, DARK)
    ctx.pushRect(qx + 0.5, cy + 1.25, 0.5, 0.5, DARK)
    ctx.pushRect(qx, cy + 1.75, 0.5, 0.5, DARK)
    ctx.pushRect(x + 0.5, cy + 0.5, 0.5, 0.5, HI)
}

private func pushBird(_ ctx: inout GraphicsContext, cx: CGFloat, cy: CGFloat, color: Color, time t: Double) {
    let frame = Int(t * 5) % 2
    if frame == 0 {
        ctx.pushRect(cx - 1.5, cy - 0.5, 0.5, 0.5, color)
        ctx.pushRect(cx - 0.5, cy,       0.5, 0.5, color)
        ctx.pushRect(cx,       cy + 0.5, 0.5, 0.5, color)
        ctx.pushRect(cx + 0.5, cy,       0.5, 0.5, color)
        ctx.pushRect(cx + 1.5, cy - 0.5, 0.5, 0.5, color)
    } else {
        ctx.pushRect(cx - 1.5, cy + 0.5, 0.5, 0.5, color)
        ctx.pushRect(cx - 0.5, cy,       0.5, 0.5, color)
        ctx.pushRect(cx,       cy - 0.5, 0.5, 0.5, color)
        ctx.pushRect(cx + 0.5, cy,       0.5, 0.5, color)
        ctx.pushRect(cx + 1.5, cy + 0.5, 0.5, 0.5, color)
    }
}

private func pushFgShadow(_ ctx: inout GraphicsContext, cx: CGFloat, w: CGFloat) {
    let sh = Color(red: 0.02, green: 0.01, blue: 0.06).opacity(0.36)
    let x = cx - floor(w / 2)
    ctx.pushRect(x, floorArtY - 0.5, w, 0.5, sh)
}

private struct CloudState { var x: CGFloat; let y: CGFloat; let speed: CGFloat; let depth: CloudDepth }
private enum CloudDepth { case near, mid, far }
private struct BirdState { var x: CGFloat; let y: CGFloat; let speed: CGFloat }

private let cloudSeed: [CloudState] = [
    CloudState(x:  10, y: 1, speed: 0.10, depth: .near),
    CloudState(x:  40, y: 3, speed: 0.03, depth: .far),
    CloudState(x:  75, y: 2, speed: 0.08, depth: .mid),
    CloudState(x: 110, y: 4, speed: 0.05, depth: .mid),
    CloudState(x: 135, y: 1, speed: 0.02, depth: .far),
]

private let birdSeed: [BirdState] = [
    BirdState(x:  30, y: 6, speed: 0.30),
    BirdState(x:  95, y: 8, speed: 0.40),
]

private func overworldSkyBand(
    _ ctx: inout GraphicsContext,
    width: CGFloat,
    height: CGFloat,
    now: Double,
    tod: TimeOfDay
) {
    if tod.isNight {
        for s in starPositions {
            let baseX = s.0 * 1.5
            let starX = baseX.truncatingRemainder(dividingBy: width)
            let starY = (s.1 * 1.5).truncatingRemainder(dividingBy: max(1, height - 2))
            let op = 0.55 + 0.45 * sin(s.2 + now * 0.9)
            if op > 0.15 {
                ctx.fill(
                    Path(CGRect(x: starX, y: starY, width: 1.5, height: 1.5)),
                    with: .color(Color(red: 1, green: 1, blue: 0.92).opacity(op))
                )
            }
        }
    }

    let cloudColor = tod.isNight
        ? Color.white.opacity(0.32)
        : Color.white.opacity(0.85)

    let rows: [(speed: Double, yFrac: Double, scale: CGFloat, count: Int)] = [
        (14, 0.20, 3.0, 4),
        (22, 0.45, 2.2, 5),
        (9,  0.70, 3.6, 3),
    ]
    for (rowIdx, row) in rows.enumerated() {
        let baseY = height * CGFloat(row.yFrac)
        let spacing = width / CGFloat(row.count)
        let drift = CGFloat(now.truncatingRemainder(dividingBy: 100000) * row.speed)
        for i in 0..<row.count {
            let cycleW = width + 60 * row.scale
            let raw = drift + CGFloat(i) * spacing + CGFloat(rowIdx) * 17
            let x = raw.truncatingRemainder(dividingBy: cycleW) - 30 * row.scale
            var sub = ctx
            sub.transform = sub.transform
                .translatedBy(x: x, y: baseY)
                .scaledBy(x: row.scale, y: row.scale)
            pushCloud(&sub, cx: 0, cy: 0, color: cloudColor)
        }
    }
}

private func drawLandscape(_ ctx: inout GraphicsContext, now: Double) {
    let tod = currentTimeOfDay()
    ctx.pushRect(0, 0, worldArtW, worldArtH, tod.sky)

    if tod.isNight {
        for s in starPositions {
            let op = 0.55 + 0.45 * sin(s.2 + now * 0.9)
            if op > 0.15 {
                ctx.pushRect(s.0, s.1, 0.5, 0.5, Color(red: 1, green: 1, blue: 0.92).opacity(op))
            }
        }
    }

    let comps = Calendar.current.dateComponents([.hour, .minute], from: Date())
    let hour = Double(comps.hour ?? 12) + Double(comps.minute ?? 0) / 60.0
    let angle: Double
    if tod.isNight {
        angle = hour >= 18 ? (hour - 18) / 12 : (hour + 6) / 12
    } else {
        angle = (hour - 6) / 12
    }
    let clamped = max(0, min(1, angle))
    let bodyX = 10 + CGFloat(clamped) * (worldArtW - 20)
    let bodyY = 11 - CGFloat(sin(clamped * .pi)) * 8
    let bodyCol = tod.isNight
        ? Color(red: 0.94, green: 0.94, blue: 0.86)
        : Color(red: 1.00, green: 0.92, blue: 0.18)
    ctx.pushRect(bodyX, bodyY, 2.5, 2.5, bodyCol)

    let mtnFar = tod.isNight
        ? Color(red: 0.16, green: 0.18, blue: 0.32).opacity(0.35)
        : Color(red: 0.46, green: 0.56, blue: 0.78).opacity(0.32)
    pushMountain(&ctx, cx: 18, peakY: 5,  baseHalf: 8, color: mtnFar)
    pushMountain(&ctx, cx: 55, peakY: 4,  baseHalf: 9, color: mtnFar)
    pushMountain(&ctx, cx: 95, peakY: 5,  baseHalf: 8, color: mtnFar)
    pushMountain(&ctx, cx: 135, peakY: 6, baseHalf: 7, color: mtnFar)

    let mtn = tod.isNight
        ? Color(red: 0.10, green: 0.10, blue: 0.22).opacity(0.78)
        : Color(red: 0.28, green: 0.40, blue: 0.60).opacity(0.72)
    pushMountain(&ctx, cx: 35,  peakY: 2, baseHalf: 10, color: mtn)
    pushMountain(&ctx, cx: 80,  peakY: 3, baseHalf: 9,  color: mtn)
    pushMountain(&ctx, cx: 120, peakY: 1, baseHalf: 12, color: mtn)

    let farHill = tod.isNight
        ? Color(red: 0.08, green: 0.22, blue: 0.12).opacity(0.58)
        : Color(red: 0.34, green: 0.62, blue: 0.34).opacity(0.55)
    pushHill(&ctx, cx: 8,   baseW: 9,  color: farHill)
    pushHill(&ctx, cx: 22,  baseW: 11, color: farHill)
    pushHill(&ctx, cx: 42,  baseW: 9,  color: farHill)
    pushHill(&ctx, cx: 60,  baseW: 12, color: farHill)
    pushHill(&ctx, cx: 82,  baseW: 11, color: farHill)
    pushHill(&ctx, cx: 105, baseW: 9,  color: farHill)
    pushHill(&ctx, cx: 125, baseW: 11, color: farHill)
    pushHill(&ctx, cx: 144, baseW: 9,  color: farHill)

    pushTinyHouse(&ctx, cx: 10, baseY: floorArtY - 3, isNight: tod.isNight, alpha: 0.62)
    pushTinyTree (&ctx, cx: 25, baseY: floorArtY - 4, isNight: tod.isNight, alpha: 0.62)
    pushTinyTree (&ctx, cx: 45, baseY: floorArtY - 4, isNight: tod.isNight, alpha: 0.62)
    pushTinyHouse(&ctx, cx: 62, baseY: floorArtY - 5, isNight: tod.isNight, alpha: 0.62)
    pushTinyTree (&ctx, cx: 85, baseY: floorArtY - 4, isNight: tod.isNight, alpha: 0.62)
    pushTinyTree (&ctx, cx: 105, baseY: floorArtY - 4, isNight: tod.isNight, alpha: 0.62)
    pushTinyHouse(&ctx, cx: 125, baseY: floorArtY - 4, isNight: tod.isNight, alpha: 0.62)
    pushTinyTree (&ctx, cx: 143, baseY: floorArtY - 3, isNight: tod.isNight, alpha: 0.62)

    let hillCol = tod.isNight
        ? Color(red: 0.05, green: 0.18, blue: 0.08).opacity(0.92)
        : Color(red: 0.16, green: 0.66, blue: 0.22).opacity(0.88)
    pushHill(&ctx, cx: 14, baseW: 14, color: hillCol)
    pushHill(&ctx, cx: 30, baseW: 19, color: hillCol)
    pushHill(&ctx, cx: 50, baseW: 15, color: hillCol)
    pushHill(&ctx, cx: 73, baseW: 22, color: hillCol)
    pushHill(&ctx, cx: 96, baseW: 16, color: hillCol)
    pushHill(&ctx, cx: 116, baseW: 18, color: hillCol)
    pushHill(&ctx, cx: 138, baseW: 14, color: hillCol)

    for c in cloudSeed {
        let x = (c.x + CGFloat(now) * c.speed * 3).truncatingRemainder(dividingBy: worldArtW + 16)
        let depthAlpha: Double = c.depth == .far ? 0.55 : c.depth == .mid ? 0.78 : 0.95
        let cloudCol = tod.isNight
            ? Color(red: 0.65, green: 0.65, blue: 0.78).opacity(depthAlpha * 0.58)
            : Color(red: 1, green: 1, blue: 1).opacity(depthAlpha)
        pushCloud(&ctx, cx: x - 8, cy: c.y, color: cloudCol)
    }

    if !tod.isNight {
        let birdCol = Color(red: 0.04, green: 0.04, blue: 0.18).opacity(0.85)
        for b in birdSeed {
            let x = (b.x + CGFloat(now) * b.speed * 3).truncatingRemainder(dividingBy: worldArtW + 6)
            pushBird(&ctx, cx: x, cy: b.y, color: birdCol, time: now)
        }
    }

    let groundCol = tod.isNight
        ? Color(red: 0.10, green: 0.07, blue: 0.04)
        : Color(red: 0.66, green: 0.32, blue: 0.06)
    ctx.pushRect(0, floorArtY, worldArtW, worldArtH - floorArtY, groundCol)

    let grassCol = tod.isNight
        ? Color(red: 0.04, green: 0.20, blue: 0.06)
        : Color(red: 0.18, green: 0.74, blue: 0.22)
    ctx.pushRect(0, floorArtY - 0.5, worldArtW, 0.5, grassCol)

    var x: CGFloat = 4
    while x < worldArtW - 4 {
        let prn = Int(x * 37) % 11
        if prn < 4 {
            ctx.pushRect(x, floorArtY - 1, 0.5, 0.5, grassCol)
        }
        x += 2
    }
}

private struct FgItem { let render: (inout GraphicsContext, CGFloat, Double) -> Void; let x: CGFloat; let w: CGFloat }

private let fgItems: [FgItem] = [
    FgItem(render: { ctx, cx, _ in pushBush(&ctx, cx: cx) },         x: 10, w: 8),
    FgItem(render: { ctx, cx, _ in pushFlower(&ctx, cx: cx) },       x: 19, w: 2),
    FgItem(render: { ctx, cx, _ in pushBarrel(&ctx, cx: cx) },       x: 23, w: 4),
    FgItem(render: { ctx, cx, _ in pushPipe(&ctx, cx: cx) },         x: 32, w: 6),
    FgItem(render: { ctx, cx, _ in pushFencePost(&ctx, cx: cx) },    x: 40, w: 2),
    FgItem(render: { ctx, cx, _ in pushSignpost(&ctx, cx: cx) },     x: 44, w: 5),
    FgItem(render: { ctx, cx, _ in pushBush(&ctx, cx: cx) },         x: 55, w: 8),
    FgItem(render: { ctx, cx, t in pushMushroom(&ctx, cx: cx, time: t) }, x: 65, w: 4),
    FgItem(render: { ctx, cx, _ in pushFlower(&ctx, cx: cx) },       x: 72, w: 2),
    FgItem(render: { ctx, cx, _ in pushMailbox(&ctx, cx: cx) },      x: 84, w: 4),
    FgItem(render: { ctx, cx, _ in pushRock(&ctx, cx: cx) },         x: 93, w: 4),
    FgItem(render: { ctx, cx, _ in pushBush(&ctx, cx: cx) },         x: 102, w: 8),
    FgItem(render: { ctx, cx, _ in pushPipe(&ctx, cx: cx) },         x: 114, w: 6),
    FgItem(render: { ctx, cx, t in pushMushroom(&ctx, cx: cx, time: t) }, x: 122, w: 4),
    FgItem(render: { ctx, cx, _ in pushBarrel(&ctx, cx: cx) },       x: 130, w: 4),
    FgItem(render: { ctx, cx, _ in pushLamppost(&ctx, cx: cx) },     x: 140, w: 4),
]

private func drawForeground(_ ctx: inout GraphicsContext, now: Double) {
    for it in fgItems {
        pushFgShadow(&ctx, cx: it.x, w: it.w)
    }
    for it in fgItems {
        it.render(&ctx, it.x, now)
    }
    pushBrickBlock(&ctx, cx: 78, cy: 8, alpha: 1)
    pushQuestionBlock(&ctx, cx: 83, cy: 8, alpha: 1, time: now)
    pushBrickBlock(&ctx, cx: 88, cy: 8, alpha: 1)
}
