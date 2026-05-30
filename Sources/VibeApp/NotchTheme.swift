// The pixel-art world that renders behind the pill (closed) and as the
// sky scene (opened). Selectable at runtime via the robot-tap menu or
// the ⌃⌥⇧T hotkey, and persisted in VibeConfig.theme.
import Foundation

enum NotchTheme: String, CaseIterable, Sendable {
    case overworld, cyberpunk, space, reef

    var label: String {
        switch self {
        case .overworld: return "Overworld"
        case .cyberpunk: return "Cyberpunk"
        case .space:     return "Space"
        case .reef:      return "Reef"
        }
    }

    func next() -> NotchTheme {
        let all = NotchTheme.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }

    /// Parses a config string; unknown values fall back to overworld.
    static func parse(_ raw: String) -> NotchTheme {
        NotchTheme(rawValue: raw.lowercased()) ?? .overworld
    }
}
