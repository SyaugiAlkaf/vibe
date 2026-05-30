// 8-bit Claude robot for the notch. Ported from ~/.hammerspoon/claude-anim.lua.
// 10x12 row-string DSL. Palette: # body, Y hat, O rivet/pupil, - dash/vent, . transparent.
import SwiftUI

enum RobotActivity {
    case offline, sleep, await_, idle, walk, think, do_
}

enum EyeMode {
    case open, blink, lookLeft, lookRight, focus, sleep
}

struct RobotFrame {
    let rows: [String]
    static let cols = 10
    static let height = 12
}

enum RobotRows {
    static let antennae  = "...#..#..."
    static let blank     = ".........."
    static let hatTop    = "..YYYYYY.."
    static let hatBrim   = ".YYYYYYYY."
    static let headTop   = "..######.."
    static let neck      = "...####..."
    static let shoulders = ".########."
    static let chestBar  = "##########"
    static let chestDot  = "###O##O###"
    static let chestVent = "###----###"
    static let waist     = ".########."

    static let eyeOpen   = "..#O##O#.."
    static let eyeBlink  = "..#-##-#.."
    static let eyeSleep  = "..#----#.."
    static let eyeLeft   = "..#OO###.."
    static let eyeRight  = "..###OO#.."
    static let eyeFocus  = "..#O##O#.."

    static let mouthNormal = "..######.."
    static let mouthYawn   = "..##..##.."
    static let mouthSmile  = "..#----#.."
    static let mouthO      = "..###O###."
    static let mouthHappy  = "..#OOOO#.."
    static let mouthFocus  = "..##OO##.."

    static let legsRest:  [String] = ["..##..##..", "..##..##.."]
    static let legsStepA: [String] = ["..##...#..", "..##..##.."]
    static let legsStepB: [String] = ["...#..##..", "..##..##.."]
    static let legsTuck:  [String] = ["..######..", ".########."]
}

enum RobotFrames {
    static let walkLegs: [[String]] = [
        RobotRows.legsStepA, RobotRows.legsRest,
        RobotRows.legsStepB, RobotRows.legsRest,
    ]

    static func compose(
        activity: RobotActivity,
        walkPhase: Int,
        isAgent: Bool,
        eyeMode: EyeMode,
        crest: String = RobotRows.antennae
    ) -> RobotFrame {
        var out: [String] = []

        if isAgent {
            out.append(RobotRows.hatTop)
            out.append(RobotRows.hatBrim)
        } else {
            let atContact = (activity == .walk) && (walkPhase % 2 == 1)
            out.append(atContact ? RobotRows.blank : crest)
            out.append(RobotRows.headTop)
        }

        out.append(eyeRow(for: activity, mode: eyeMode))
        out.append(mouthRow(for: activity, mode: eyeMode))

        out.append(RobotRows.neck)
        out.append(RobotRows.shoulders)
        out.append(RobotRows.chestBar)
        out.append(RobotRows.chestDot)
        out.append(RobotRows.chestBar)
        out.append(RobotRows.waist)

        let legs: [String]
        switch activity {
        case .sleep:   legs = RobotRows.legsTuck
        case .walk:    legs = walkLegs[walkPhase % walkLegs.count]
        default:       legs = RobotRows.legsRest
        }
        out.append(legs[0])
        out.append(legs[1])

        return RobotFrame(rows: out)
    }

    private static func eyeRow(for activity: RobotActivity, mode: EyeMode) -> String {
        switch activity {
        case .sleep:  return RobotRows.eyeSleep
        case .think:  return RobotRows.eyeBlink
        case .do_:    return RobotRows.eyeFocus
        case .await_: return RobotRows.eyeOpen
        default:
            switch mode {
            case .blink:     return RobotRows.eyeBlink
            case .lookLeft:  return RobotRows.eyeLeft
            case .lookRight: return RobotRows.eyeRight
            case .focus:     return RobotRows.eyeFocus
            case .sleep:     return RobotRows.eyeSleep
            case .open:      return RobotRows.eyeOpen
            }
        }
    }

    private static func mouthRow(for activity: RobotActivity, mode: EyeMode) -> String {
        if case .blink = mode, activity == .idle { return RobotRows.mouthYawn }
        switch activity {
        case .sleep:  return RobotRows.mouthSmile
        case .await_: return RobotRows.mouthO
        case .do_:    return RobotRows.mouthFocus
        case .think:  return RobotRows.mouthHappy
        case .walk:   return RobotRows.mouthHappy
        default:      return RobotRows.mouthNormal
        }
    }
}

private struct RobotFrameView: View {
    let frame: RobotFrame
    let cell: CGFloat
    let bodyTint: Color
    let accent: Color
    let dash: Color

    var body: some View {
        Canvas { context, _ in
            var pathsByChar: [Character: Path] = [:]
            for (r, row) in frame.rows.enumerated() {
                for (c, ch) in row.enumerated() {
                    guard fill(for: ch) != nil else { continue }
                    let rect = CGRect(
                        x: CGFloat(c) * cell, y: CGFloat(r) * cell,
                        width: cell, height: cell
                    )
                    pathsByChar[ch, default: Path()].addRect(rect)
                }
            }
            for (ch, path) in pathsByChar {
                if let color = fill(for: ch) {
                    context.fill(path, with: .color(color))
                }
            }
        }
    }

    private func fill(for ch: Character) -> Color? {
        switch ch {
        case "#": return bodyTint
        case "Y": return accent
        case "O": return Color(red: 0.10, green: 0.06, blue: 0.18)
        case "-": return dash
        default:  return nil
        }
    }
}

struct Robot: View {
    var state: ShapeState
    var isCelebrating: Bool = false
    var anySessionWorking: Bool = false
    var workingStoppedAt: Date? = nil
    var isAgent: Bool = false
    var theme: NotchTheme = .overworld
    var width: CGFloat = 15
    var walkRange: CGFloat = 0
    var walkSpeed: CGFloat = 45
    var walkFPS: Double = 10.0
    var edgeDwell: Double = 2.0
    var isAnimating: Bool = true

    private var cellSize: CGFloat { width / CGFloat(RobotFrame.cols) }
    private var boxHeight: CGFloat { cellSize * CGFloat(RobotFrame.height) }
    private var skin: ThemeSkin { theme.skin }

    private var bodyTint: Color {
        switch effectiveActivity {
        case .sleep, .offline: return skin.bodyDim
        default: return skin.body
        }
    }

    private var effectiveState: ShapeState {
        guard anySessionWorking else { return state }
        switch state {
        case .idle, .preview, .expand, .peek, .stack, .sessions: return .working
        default: return state
        }
    }

    private var effectiveActivity: RobotActivity {
        if isCelebrating { return .do_ }
        switch effectiveState {
        case .dormant:   return .offline
        case .sleep:     return .sleep
        case .question:  return .await_
        case .working:   return .walk
        default:         return .idle
        }
    }

    private var frameRate: Double {
        effectiveActivity == .walk ? walkFPS : 4.0
    }

    @State private var walkStart: Date = Date()
    @State private var lastWalkRange: CGFloat = 0
    @State private var entryOpacity: Double = 1.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / frameRate, paused: !isAnimating)) { ctx in
            let phase = walkPhaseIndex(at: ctx.date)
            let pose = RobotFrames.compose(
                activity: effectiveActivity,
                walkPhase: phase,
                isAgent: isAgent,
                eyeMode: eyeMode(at: ctx.date),
                crest: skin.crest
            )
            let (walkX, facingRight) = resolveTraversal(at: ctx.date)
            // Vertical bob — small sine wave on walk phase so the robot
            // visibly bounces even when the walkRange is zero. Idle gets
            // a slower breathe. Other activities stay anchored.
            let bobY: CGFloat = {
                switch effectiveActivity {
                case .walk:
                    return sin(Double(phase) * .pi) * cellSize * 0.55
                case .idle:
                    return sin(ctx.date.timeIntervalSinceReferenceDate * 1.8) * cellSize * 0.18
                default:
                    return 0
                }
            }()
            RobotFrameView(frame: pose, cell: cellSize, bodyTint: bodyTint, accent: skin.accent, dash: skin.dash)
                .frame(width: width, height: boxHeight)
                .scaleEffect(x: facingRight ? 1 : -1, y: 1, anchor: .center)
                .offset(x: walkX, y: bobY)
                .opacity(entryOpacity)
        }
        .frame(width: width + walkRange, height: boxHeight, alignment: .leading)
        .onAppear {
            lastWalkRange = walkRange
            walkStart = Date()
            if walkRange > 0 { fadeInEntry() }
        }
        .onChange(of: walkRange) { _, newRange in
            if lastWalkRange == 0 && newRange > 0 {
                walkStart = Date()
                fadeInEntry()
            }
            lastWalkRange = newRange
        }
    }

    private func fadeInEntry() {
        entryOpacity = 0
        withAnimation(.easeInOut(duration: 0.55).delay(0.35)) {
            entryOpacity = 1
        }
    }

    private func walkPhaseIndex(at date: Date) -> Int {
        let t = date.timeIntervalSinceReferenceDate
        return Int(t * frameRate) % 4
    }

    private func eyeMode(at date: Date) -> EyeMode {
        let t = date.timeIntervalSinceReferenceDate
        let blinkWindow = t.truncatingRemainder(dividingBy: 3.5)
        if blinkWindow < 0.15 { return .blink }
        return .open
    }

    private func resolveTraversal(at date: Date) -> (CGFloat, Bool) {
        guard walkRange > 0, effectiveActivity == .walk else { return (0, true) }
        let elapsed = date.timeIntervalSince(walkStart)
        let oneWay = Double(walkRange) / Double(walkSpeed)
        let cycle = (oneWay + edgeDwell) * 2
        let t = elapsed.truncatingRemainder(dividingBy: cycle)
        if t < oneWay {
            return (CGFloat(t / oneWay) * walkRange, true)
        } else if t < oneWay + edgeDwell {
            return (walkRange, true)
        } else if t < oneWay * 2 + edgeDwell {
            let back = t - (oneWay + edgeDwell)
            return (walkRange - CGFloat(back / oneWay) * walkRange, false)
        } else {
            return (0, false)
        }
    }
}
