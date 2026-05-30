// Per-theme look for the mascot + its liveness cues. The world themes
// reskin the scenery; this reskins the robot that lives in it — body
// palette, a one-row crest that swaps the antennae, the working "pulse"
// color, and which prop the pet holds while busy.
import SwiftUI

struct ThemeSkin {
    /// `#` body fill when active.
    let body: Color
    /// `#` body fill when dormant/asleep (dimmer, cooler).
    let bodyDim: Color
    /// `Y` accent glyph — the crest / trim color.
    let accent: Color
    /// `-` vent/dash glyph.
    let dash: Color
    /// Row that replaces the default antennae (10 cols, same DSL as the
    /// robot: `#` body, `Y` accent, `O` dark, `-` dash, `.` clear). One
    /// row so the 12-row frame layout is preserved.
    let crest: String
    /// Tint for the liveness pulse (working dot, session-row pulse).
    let pulse: Color
    /// Prop the pet carries while a session is working.
    let workingProp: PropKind
}

extension NotchTheme {
    var skin: ThemeSkin {
        switch self {
        case .overworld:
            return ThemeSkin(
                body:    Color(red: 0.95, green: 0.62, blue: 0.28),  // Claude orange
                bodyDim: Color(red: 0.62, green: 0.66, blue: 0.92),
                accent:  Color(red: 0.99, green: 0.83, blue: 0.20),  // hat yellow
                dash:    Color(red: 0.22, green: 0.16, blue: 0.32),
                crest:   "...#..#...",                                // antennae
                pulse:   Color(red: 0.45, green: 0.95, blue: 0.62),
                workingProp: .spanner
            )
        case .cyberpunk:
            return ThemeSkin(
                body:    Color(red: 0.36, green: 0.30, blue: 0.52),  // dark violet chassis
                bodyDim: Color(red: 0.24, green: 0.22, blue: 0.36),
                accent:  Color(red: 1.00, green: 0.30, blue: 0.78),  // neon magenta crest
                dash:    Color(red: 0.30, green: 0.95, blue: 1.00),  // cyan vents
                crest:   "..YYYYYY..",                                // neon mohawk/visor
                pulse:   Color(red: 0.30, green: 0.95, blue: 1.00),
                workingProp: .lightning
            )
        case .space:
            return ThemeSkin(
                body:    Color(red: 0.86, green: 0.88, blue: 0.94),  // white EVA suit
                bodyDim: Color(red: 0.50, green: 0.54, blue: 0.66),
                accent:  Color(red: 0.55, green: 0.80, blue: 1.00),  // glass helmet blue
                dash:    Color(red: 0.30, green: 0.40, blue: 0.58),
                crest:   "..YYYYYY..",                                // helmet dome
                pulse:   Color(red: 0.55, green: 0.80, blue: 1.00),
                workingProp: .comet
            )
        case .reef:
            return ThemeSkin(
                body:    Color(red: 0.96, green: 0.62, blue: 0.30),  // diver-orange
                bodyDim: Color(red: 0.42, green: 0.62, blue: 0.66),
                accent:  Color(red: 0.40, green: 0.86, blue: 0.92),  // dive-mask glass
                dash:    Color(red: 0.06, green: 0.40, blue: 0.46),
                crest:   "..YYYYYY..",                                // dive mask band
                pulse:   Color(red: 0.40, green: 0.86, blue: 0.92),
                workingProp: .bubble
            )
        }
    }
}
