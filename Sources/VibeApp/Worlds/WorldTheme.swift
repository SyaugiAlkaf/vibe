// Shared pixel-art foundation for the notch worlds. Each NotchTheme
// resolves to a WorldTheme renderer that paints onto a 150×22 art-pixel
// grid (scaled up by the caller). Primitives here are theme-agnostic;
// theme-specific scenery lives in the per-theme files.
import SwiftUI

// World dimensions in art-pixels. Rendered at pixelSize pt each, so the
// natural strip is 225×33pt — the size the closed pill was tuned for.
let pixelSize: CGFloat = 1.5
let worldArtW: CGFloat = 150
let worldArtH: CGFloat = 22
let floorArtY: CGFloat = 20

extension GraphicsContext {
    /// Fills an axis-aligned rect in art-pixel coordinates.
    mutating func pushRect(_ ax: CGFloat, _ ay: CGFloat, _ aw: CGFloat, _ ah: CGFloat, _ color: Color) {
        let rect = CGRect(x: ax * pixelSize, y: ay * pixelSize, width: aw * pixelSize, height: ah * pixelSize)
        self.fill(Path(rect), with: .color(color))
    }
}

func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

func lerpColor(_ a: Color, _ b: Color, _ t: Double) -> Color {
    let ac = a.resolveRGBA(); let bc = b.resolveRGBA()
    return Color(red: lerp(ac.0, bc.0, t), green: lerp(ac.1, bc.1, t), blue: lerp(ac.2, bc.2, t))
}

extension Color {
    func resolveRGBA() -> (Double, Double, Double, Double) {
        let ns = NSColor(self).usingColorSpace(.sRGB) ?? .black
        return (Double(ns.redComponent), Double(ns.greenComponent), Double(ns.blueComponent), Double(ns.alphaComponent))
    }
}

/// Deterministic RNG so star/decoration layouts are stable across frames.
struct SplittableRandomNumberGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 &+ 1 }
    mutating func next() -> UInt64 {
        state = state &* 0x9E3779B97F4A7C15 &+ 0xBF58476D1CE4E5B9
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

// MARK: - Time of day (shared by day/night themes)

struct TimeOfDay {
    let sky: Color
    let isNight: Bool
}

func currentTimeOfDay(at date: Date = Date()) -> TimeOfDay {
    let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
    let hour = Double(comps.hour ?? 12) + Double(comps.minute ?? 0) / 60.0
    let DAY   = Color(red: 0.36, green: 0.62, blue: 0.99)
    let DUSK  = Color(red: 0.96, green: 0.42, blue: 0.20)
    let NIGHT = Color(red: 0.04, green: 0.04, blue: 0.18)
    let DAWN  = Color(red: 0.99, green: 0.66, blue: 0.50)
    switch hour {
    case ..<5:    return TimeOfDay(sky: NIGHT, isNight: true)
    case 5..<7:   return TimeOfDay(sky: lerpColor(NIGHT, DAWN, (hour - 5) / 2), isNight: hour < 6)
    case 7..<9:   return TimeOfDay(sky: lerpColor(DAWN, DAY, (hour - 7) / 2), isNight: false)
    case 9..<17:  return TimeOfDay(sky: DAY, isNight: false)
    case 17..<19: return TimeOfDay(sky: lerpColor(DAY, DUSK, (hour - 17) / 2), isNight: false)
    case 19..<21: return TimeOfDay(sky: lerpColor(DUSK, NIGHT, (hour - 19) / 2), isNight: hour >= 20)
    default:      return TimeOfDay(sky: NIGHT, isNight: true)
    }
}

// MARK: - Theme renderer

/// A pixel-art world. `drawWorld` paints the full scene on the art-pixel
/// grid (caller has already applied the scale transform). `skyColor` is
/// the flat backdrop the strip and the expanded sky band share.
protocol WorldTheme {
    func skyColor(now: Double) -> Color
    func isNight(now: Double) -> Bool
    func drawWorld(_ ctx: inout GraphicsContext, now: Double)
    /// Fills the extra vertical space above the strip (opened state) in
    /// point coordinates — `width`×`height` is the band over the strip.
    func drawExtraSkyBand(_ ctx: inout GraphicsContext, width: CGFloat, height: CGFloat, now: Double)
}

func worldRenderer(for theme: NotchTheme) -> WorldTheme {
    switch theme {
    case .overworld: return OverworldTheme()
    case .cyberpunk: return CyberpunkTheme()
    case .space:     return SpaceTheme()
    case .reef:      return ReefTheme()
    }
}
