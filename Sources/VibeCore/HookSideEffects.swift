// Side-effects VibeHooks performs in addition to forwarding the hook
// event to the long-running app:
//
//   - afplay a per-event sound, gated on ~/.claude/.sound-disabled
//   - write a tmux-statusline-friendly message to /tmp/claude-notif-msg.txt,
//     gated on ~/.claude/.notif-file-disabled
//
// These mirror the shell hooks elpabl0 used pre-vibe; consolidation lets
// vibe be the only command in ~/.claude/settings.json. All gating is via
// flag files so users can selectively disable any side-effect without
// reinstalling.
import Foundation

public enum HookSideEffects {

    public struct Flags: Sendable {
        public let soundDisabled: Bool
        public let notifFileDisabled: Bool
        public let vibeDisabled: Bool

        public init(soundDisabled: Bool, notifFileDisabled: Bool, vibeDisabled: Bool) {
            self.soundDisabled = soundDisabled
            self.notifFileDisabled = notifFileDisabled
            self.vibeDisabled = vibeDisabled
        }

        public static func loadFromHome() -> Flags {
            let home = URL(fileURLWithPath: NSHomeDirectory())
            return Flags(
                soundDisabled:     fileExists(home.appendingPathComponent(".claude/.sound-disabled")),
                notifFileDisabled: fileExists(home.appendingPathComponent(".claude/.notif-file-disabled")),
                vibeDisabled:      fileExists(home.appendingPathComponent(".claude/.vibe-disabled"))
            )
        }

        private static func fileExists(_ url: URL) -> Bool {
            FileManager.default.fileExists(atPath: url.path)
        }
    }

    /// Per-event sound, resolved against the active theme. Resolution:
    ///   1. per-theme user override: ~/Library/Sounds/vibe-<theme>/<base>.wav
    ///   2. overworld → elpabl0's existing custom ~/Library/Sounds/*.wav
    ///   3. other themes → a distinct macOS system sound so each world
    ///      sounds different out of the box (no audio assets to ship).
    /// Missing files are silently skipped by afplay.
    public static func soundFile(for event: HookEventName, themeKey: String = "overworld") -> URL? {
        let library = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Sounds")

        guard let base = eventBaseName(event) else { return nil }

        // 1. Per-theme user override.
        let override = library.appendingPathComponent("vibe-\(themeKey)/\(base).wav")
        if FileManager.default.fileExists(atPath: override.path) { return override }

        // 2. Overworld keeps the existing custom bank.
        if themeKey == "overworld" {
            switch event {
            case .stop:             return library.appendingPathComponent("task-finished.wav")
            case .notification:     return library.appendingPathComponent("important-notif.wav")
            case .userPromptSubmit: return library.appendingPathComponent("user-send-message.wav")
            case .sessionStart:     return library.appendingPathComponent("session-start-short.wav")
            default:                return nil
            }
        }

        // 3. Other themes → mapped macOS system sound.
        if let name = systemSoundName(for: event, themeKey: themeKey) {
            return URL(fileURLWithPath: "/System/Library/Sounds/\(name).aiff")
        }
        return nil
    }

    private static func eventBaseName(_ event: HookEventName) -> String? {
        switch event {
        case .stop:             return "stop"
        case .notification:     return "notification"
        case .userPromptSubmit: return "send"
        case .sessionStart:     return "session"
        default:                return nil
        }
    }

    /// Distinct stock-sound palette per theme. Names map to files in
    /// /System/Library/Sounds present on every macOS install.
    private static func systemSoundName(for event: HookEventName, themeKey: String) -> String? {
        switch (themeKey, event) {
        case ("cyberpunk", .stop):             return "Funk"
        case ("cyberpunk", .notification):     return "Sosumi"
        case ("cyberpunk", .userPromptSubmit): return "Tink"
        case ("cyberpunk", .sessionStart):     return "Morse"
        case ("space", .stop):                 return "Glass"
        case ("space", .notification):         return "Ping"
        case ("space", .userPromptSubmit):     return "Pop"
        case ("space", .sessionStart):         return "Blow"
        case ("reef", .stop):                  return "Submarine"
        case ("reef", .notification):          return "Purr"
        case ("reef", .userPromptSubmit):      return "Bottle"
        case ("reef", .sessionStart):          return "Frog"
        default:                               return nil
        }
    }

    /// Plays a sound asynchronously via afplay. Returns immediately;
    /// playback continues in the background process.
    public static func playSound(
        for event: HookEventName,
        flags: Flags = .loadFromHome(),
        themeKey: String = "overworld"
    ) {
        guard !flags.soundDisabled, let sound = soundFile(for: event, themeKey: themeKey) else { return }
        afplay(sound)
    }

    /// Single-shot bip from a separate bank, used for nested-invocation
    /// bookends. File: ~/Library/Sounds/vibe-bip/bip.wav. Missing file
    /// -> silent, same convention as the per-event bank.
    public static func bipSoundFile() -> URL {
        URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Sounds/vibe-bip/bip.wav")
    }

    public static func playBipSound(flags: Flags = .loadFromHome()) {
        guard !flags.soundDisabled else { return }
        afplay(bipSoundFile())
    }

    /// Fire-and-forget afplay. Silently skips missing files so callers
    /// don't need to pre-check existence. Spawns and returns; playback
    /// continues in the background process.
    private static func afplay(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/afplay")
        process.arguments = [url.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
    }

    /// Path to the notification message file consumed by the user's
    /// tmux statusline.
    public static let notifFilePath = "/tmp/claude-notif-msg.txt"

    /// Composes the `[<repo> | w<N>] <msg>` line and writes it. Returns
    /// silently on any error so a hook never fails because of this.
    public static func writeNotifFile(
        cwd: String,
        message: String,
        tmuxWindow: String? = currentTmuxWindow(),
        flags: Flags = .loadFromHome()
    ) {
        guard !flags.notifFileDisabled else { return }
        let repo = (cwd as NSString).lastPathComponent
        var prefix = "[\(repo)"
        if let win = tmuxWindow, !win.isEmpty { prefix += " | w\(win)" }
        prefix += "]"
        let line = "\(prefix) \(message)\n"
        try? line.write(
            toFile: notifFilePath,
            atomically: true,
            encoding: .utf8
        )
    }

    /// Looks up the current tmux window index using `$TMUX_PANE` if set
    /// (Claude Code's hook process inherits the tmux env). Returns nil
    /// when the hook isn't running inside tmux.
    public static func currentTmuxWindow() -> String? {
        let env = ProcessInfo.processInfo.environment
        guard let pane = env["TMUX_PANE"], !pane.isEmpty else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["tmux", "display-message", "-t", pane, "-p", "#I"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let str = String(data: data, encoding: .utf8) else { return nil }
        let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Trims an assistant message for the statusline. Same logic as the
    /// user's pre-vibe shell hook: take the last 150 characters, drop
    /// the leading word so we don't show truncated noise.
    public static func trimForStatusline(_ message: String) -> String {
        guard !message.isEmpty else { return "" }
        let suffix = String(message.suffix(150))
        if let firstSpace = suffix.firstIndex(of: " ") {
            return String(suffix[suffix.index(after: firstSpace)...])
        }
        return suffix
    }
}
