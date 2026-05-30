// Notch-scale pixel-art stage. Hosts whichever NotchTheme world is
// active and renders it into a Canvas. World is 150 art-pixels wide ×
// 22 tall, rendered at pixelSize=1.5pt → 225×33pt; the robot composites
// on top. Theme-specific scenery lives in Worlds/.
import SwiftUI

struct RobotStage: View {
    /// Active world. Drives which renderer paints the scene.
    var theme: NotchTheme
    /// Target width in points. Default matches the native render
    /// (150 art-pixels × 1.5pt) used by the closed pill. Larger widths
    /// trigger a crisp art-pixel scale (no bilinear blur).
    var width: CGFloat
    /// Total render height. When greater than the natural strip height,
    /// the extra space above the strip is filled by the theme's sky band.
    var fillHeight: CGFloat?

    init(theme: NotchTheme = .overworld, width: CGFloat = worldArtW * pixelSize, fillHeight: CGFloat? = nil) {
        self.theme = theme
        self.width = width
        self.fillHeight = fillHeight
    }

    static let stageWidth: CGFloat = worldArtW * pixelSize
    static let stageHeight: CGFloat = worldArtH * pixelSize
    static let floorY: CGFloat = floorArtY * pixelSize

    /// Flat backdrop hue for `theme` right now — the expanded notch paints
    /// its upper area with this so the strip and the void read as one scene.
    static func skyColor(for theme: NotchTheme) -> Color {
        worldRenderer(for: theme).skyColor(now: Date().timeIntervalSinceReferenceDate)
    }

    static func isNight(for theme: NotchTheme) -> Bool {
        worldRenderer(for: theme).isNight(now: Date().timeIntervalSinceReferenceDate)
    }

    var body: some View {
        let renderer = worldRenderer(for: theme)
        let targetWidth = width
        let scale = targetWidth / Self.stageWidth
        let stripHeight = Self.stageHeight * scale
        let totalHeight = max(stripHeight, fillHeight ?? stripHeight)
        let extraTop = totalHeight - stripHeight
        return TimelineView(.animation(minimumInterval: 1.0 / 6.0, paused: false)) { ctx in
            let now = ctx.date.timeIntervalSinceReferenceDate
            Canvas { gc, _ in
                renderStage(
                    ctx: &gc,
                    renderer: renderer,
                    now: now,
                    targetWidth: targetWidth,
                    totalHeight: totalHeight,
                    extraTop: extraTop,
                    scale: scale
                )
            }
            .frame(width: targetWidth, height: totalHeight)
        }
    }
}

private func renderStage(
    ctx g: inout GraphicsContext,
    renderer: WorldTheme,
    now: Double,
    targetWidth: CGFloat,
    totalHeight: CGFloat,
    extraTop: CGFloat,
    scale: CGFloat
) {
    g.fill(
        Path(CGRect(x: 0, y: 0, width: targetWidth, height: totalHeight)),
        with: .color(renderer.skyColor(now: now))
    )
    if extraTop > 0 {
        renderer.drawExtraSkyBand(&g, width: targetWidth, height: extraTop, now: now)
    }
    g.transform = g.transform.translatedBy(x: 0, y: extraTop)
    if scale != 1.0 {
        g.transform = g.transform.scaledBy(x: scale, y: scale)
    }
    renderer.drawWorld(&g, now: now)
}
