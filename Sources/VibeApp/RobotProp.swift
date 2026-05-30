// Pixel-art "support sprites" that float next to the robot based on its
// current activity — Z's while sleeping, question mark while awaiting
// input, sparkles when celebrating, a hammer/spanner while working.
// Same row-string DSL as Robot (`#` = filled, `.` = transparent) but
// per-prop palette so each glyph has its own accent color.
import SwiftUI

enum PropKind {
    case none
    case zzz
    case question
    case sparkle
    case spanner    // overworld working prop
    case lightning  // cyberpunk working prop
    case comet      // space working prop
    case bubble     // reef working prop
    case heart   // shown during idle so the prop slot is never empty
}

private struct PropFrame {
    let rows: [String]
    let cols: Int
    let height: Int
    init(_ rows: [String]) {
        self.rows = rows
        self.cols = rows.first?.count ?? 0
        self.height = rows.count
    }
}

private enum PropFrames {
    // Drifting Z's. Each frame moves the Z up + fades.
    static let zzz: [PropFrame] = [
        PropFrame([
            "......",
            "......",
            ".####.",
            "...#..",
            "..#...",
            ".####.",
            "......",
        ]),
        PropFrame([
            "......",
            ".####.",
            "...#..",
            "..#...",
            ".####.",
            "......",
            "......",
        ]),
    ]

    // Pulsing question mark while waiting on user input.
    static let question: [PropFrame] = [
        PropFrame([
            ".##...",
            "#..#..",
            "...#..",
            "..#...",
            "..#...",
            "......",
            "..#...",
        ]),
        PropFrame([
            ".##...",
            "#..#..",
            "...#..",
            "..#...",
            "..#...",
            "......",
            "..#...",
        ]),
    ]

    // Sparkle / four-point star, twinkles by alternating big and small.
    static let sparkle: [PropFrame] = [
        PropFrame([
            "..#...",
            "..#...",
            ".###..",
            "#####.",
            ".###..",
            "..#...",
            "..#...",
        ]),
        PropFrame([
            "......",
            "..#...",
            "..#...",
            ".###..",
            "..#...",
            "..#...",
            "......",
        ]),
    ]

    // Spanner/hammer — robot is busy. Two frames, slight rotation feel.
    static let spanner: [PropFrame] = [
        PropFrame([
            "##....",
            "###...",
            ".###..",
            "..###.",
            "...##.",
            "......",
            "......",
        ]),
        PropFrame([
            ".##...",
            "###...",
            ".####.",
            "..###.",
            "...##.",
            "......",
            "......",
        ]),
    ]

    // Lightning bolt — cyberpunk "working" prop. Flickers between a full
    // bolt and a smaller spark.
    static let lightning: [PropFrame] = [
        PropFrame([
            "..##..",
            ".##...",
            "####..",
            ".##...",
            "##....",
            ".#....",
            "......",
        ]),
        PropFrame([
            "...#..",
            "..##..",
            ".###..",
            "..##..",
            ".#....",
            "......",
            "......",
        ]),
    ]

    // Comet — space "working" prop. Head with a streaking tail that
    // lengthens then snaps short.
    static let comet: [PropFrame] = [
        PropFrame([
            ".....#",
            "....##",
            "..###.",
            ".###..",
            "##....",
            "#.....",
            "......",
        ]),
        PropFrame([
            ".....#",
            "...##.",
            "..##..",
            ".##...",
            "#.....",
            "......",
            "......",
        ]),
    ]

    // Bubble — reef "working" prop. Two rising bubbles at staggered
    // heights so they read as drifting upward.
    static let bubble: [PropFrame] = [
        PropFrame([
            "..##..",
            ".#..#.",
            "..##..",
            "......",
            "....#.",
            "...#..",
            "......",
        ]),
        PropFrame([
            "......",
            "..#...",
            ".#.#..",
            "..#...",
            "...##.",
            "..#..#",
            "......",
        ]),
    ]

    // Small pulsing heart shown when truly idle so the slot is always
    // populated and the robot feels like it has a companion.
    static let heart: [PropFrame] = [
        PropFrame([
            "......",
            ".#.#..",
            "#####.",
            "#####.",
            ".###..",
            "..#...",
            "......",
        ]),
        PropFrame([
            "......",
            "......",
            ".#.#..",
            ".###..",
            "..#...",
            "......",
            "......",
        ]),
    ]
}

/// SwiftUI view rendering the per-activity prop next to the robot. Sizes
/// itself to the same cellSize the robot uses so the pixel art reads as
/// one cohesive set instead of mixed scales.
struct RobotProp: View {
    let kind: PropKind
    let cell: CGFloat
    /// Fill color — typically a translucent white so the prop reads on
    /// both the dark closed pill and the bright sky behind the opened
    /// notch.
    let tint: Color
    var fps: Double = 3.0

    var body: some View {
        if kind == .none {
            // Reserve no space when there's nothing to draw.
            EmptyView()
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / fps, paused: false)) { ctx in
                let frames = framesFor(kind)
                let idx = Int(ctx.date.timeIntervalSinceReferenceDate * fps)
                    .quotientAndRemainder(dividingBy: frames.count).remainder
                let frame = frames[abs(idx)]
                Canvas { g, _ in
                    var path = Path()
                    for (r, row) in frame.rows.enumerated() {
                        for (c, ch) in row.enumerated() {
                            if ch == "#" {
                                path.addRect(CGRect(
                                    x: CGFloat(c) * cell,
                                    y: CGFloat(r) * cell,
                                    width: cell, height: cell
                                ))
                            }
                        }
                    }
                    g.fill(path, with: .color(tint))
                }
                .frame(width: CGFloat(frame.cols) * cell, height: CGFloat(frame.height) * cell)
            }
        }
    }

    private func framesFor(_ kind: PropKind) -> [PropFrame] {
        switch kind {
        case .none:      return []
        case .zzz:       return PropFrames.zzz
        case .question:  return PropFrames.question
        case .sparkle:   return PropFrames.sparkle
        case .spanner:   return PropFrames.spanner
        case .lightning: return PropFrames.lightning
        case .comet:     return PropFrames.comet
        case .bubble:    return PropFrames.bubble
        case .heart:     return PropFrames.heart
        }
    }
}

extension PropKind {
    /// Resolves the right prop for the model's current activity state.
    /// Celebrating wins over everything; otherwise it follows the same
    /// state→activity mapping the robot uses.
    static func resolve(
        state: ShapeState,
        celebrating: Bool,
        anySessionWorking: Bool,
        workingProp: PropKind = .spanner
    ) -> PropKind {
        if celebrating { return .sparkle }
        switch state {
        case .question: return .question
        case .sleep:    return .zzz
        case .dormant:  return .none
        default:
            return anySessionWorking ? workingProp : .heart
        }
    }
}
