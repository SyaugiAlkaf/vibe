// Color tokens that shift with state. Palette mirrors the 8-bit robot:
// Claude orange when working, sleep-blue when dormant, hat-yellow on input.
import SwiftUI

enum ScoutTint {
    static let running   = Color(red: 0.95, green: 0.62, blue: 0.28)   // robot body orange
    static let idle      = Color(red: 0.72, green: 0.88, blue: 0.55)   // calm robot-friendly green
    static let inactive  = Color(red: 0.62, green: 0.66, blue: 0.92).opacity(0.55)  // robot sleep blue, faded
    static let inputGreen = Color(red: 0.99, green: 0.83, blue: 0.20)  // robot hat yellow — input signal

    static func forState(_ state: ShapeState) -> Color {
        switch state {
        case .dormant, .sleep: return inactive
        case .working, .peek:  return running
        case .question:        return inputGreen
        default:               return idle
        }
    }
}
