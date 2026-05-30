// User-editable configuration for vibe. Persisted as JSON at
// `~/.config/vibe/config.json`. Missing file or missing keys fall back
// to `VibeConfig.default`, so the app never refuses to start because of
// a config issue.
import Foundation

public struct VibeConfig: Codable, Equatable, Sendable {
    /// Which display the notch attaches to: "laptop" (notched only),
    /// "main" (synthetic pill on NSScreen.main), or "auto" (prefer
    /// notched, fall back to main).
    public var display: String

    /// Optional override for the bridge socket path. nil → default
    /// (`~/Library/Application Support/vibe/bridge.sock`).
    public var socketPath: String?

    /// Verbosity for stderr logs: "debug" | "info" | "warn" | "error".
    public var logLevel: String

    /// Show a menu-bar item for quick display switching. Off by default
    /// so users who already get everything they need from the `vibe`
    /// CLI aren't cluttering their menu bar.
    public var menuBarEnabled: Bool

    /// Message written to `/tmp/claude-notif-msg.txt` when a Stop hook
    /// fires without a visible assistant reply. Consumed by tmux
    /// statusline scripts. Truncated to ~60 chars for the one-line pane.
    /// Empty string → derive from `personalName` as "{name}, your turn".
    public var stopFallbackMessage: String

    /// Display name used in the default stop fallback ("{personalName},
    /// your turn"). Only consulted when `stopFallbackMessage` is empty.
    public var personalName: String

    /// Surface the Stop hook as a notch popup (preview/stack). When
    /// false, Stop events still record into the session registry but
    /// never open a UI surface — useful when the assistant text leaks
    /// XML framing or you only want AskUserQuestion + Notification.
    public var stopPopupsEnabled: Bool

    /// Which pixel-art world renders behind the closed pill and the
    /// opened sky: "overworld" | "cyberpunk" | "space" | "reef".
    public var theme: String

    /// Master pause: when true, hook events (Stop previews, Notification
    /// peeks) are recorded into the registry but never open a notch
    /// surface. A "do not disturb" toggle, switchable at runtime.
    public var triggersPaused: Bool

    public static let `default` = VibeConfig(
        display: "main",
        socketPath: nil,
        logLevel: "info",
        menuBarEnabled: false,
        stopFallbackMessage: "",
        personalName: "elpabl0",
        stopPopupsEnabled: true,
        theme: "overworld",
        triggersPaused: false
    )

    public init(
        display: String,
        socketPath: String?,
        logLevel: String,
        menuBarEnabled: Bool = false,
        stopFallbackMessage: String = "",
        personalName: String = "elpabl0",
        stopPopupsEnabled: Bool = true,
        theme: String = "overworld",
        triggersPaused: Bool = false
    ) {
        self.display = display
        self.socketPath = socketPath
        self.logLevel = logLevel
        self.menuBarEnabled = menuBarEnabled
        self.stopFallbackMessage = stopFallbackMessage
        self.personalName = personalName
        self.stopPopupsEnabled = stopPopupsEnabled
        self.theme = theme
        self.triggersPaused = triggersPaused
    }

    /// Resolves the stop fallback: explicit message wins, otherwise
    /// compose from personalName.
    public var effectiveStopFallback: String {
        stopFallbackMessage.isEmpty
            ? "\(personalName), your turn"
            : stopFallbackMessage
    }

    enum CodingKeys: String, CodingKey {
        case display, socketPath, logLevel, menuBarEnabled, stopFallbackMessage, personalName, stopPopupsEnabled, theme, triggersPaused
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        display             = try c.decodeIfPresent(String.self, forKey: .display) ?? "main"
        socketPath          = try c.decodeIfPresent(String.self, forKey: .socketPath)
        logLevel            = try c.decodeIfPresent(String.self, forKey: .logLevel) ?? "info"
        menuBarEnabled      = try c.decodeIfPresent(Bool.self, forKey: .menuBarEnabled) ?? false
        stopFallbackMessage = try c.decodeIfPresent(String.self, forKey: .stopFallbackMessage) ?? ""
        personalName        = try c.decodeIfPresent(String.self, forKey: .personalName) ?? "elpabl0"
        stopPopupsEnabled   = try c.decodeIfPresent(Bool.self, forKey: .stopPopupsEnabled) ?? true
        theme               = try c.decodeIfPresent(String.self, forKey: .theme) ?? "overworld"
        triggersPaused      = try c.decodeIfPresent(Bool.self, forKey: .triggersPaused) ?? false
    }
}

public enum VibeConfigStore {
    /// Default location: `~/.config/vibe/config.json` (XDG-friendly).
    public static func defaultPath() -> URL {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        return home.appendingPathComponent(".config/vibe/config.json")
    }

    public static func load(from url: URL = defaultPath()) -> VibeConfig {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let config = try? JSONDecoder().decode(VibeConfig.self, from: data)
        else { return .default }
        return config
    }

    public static func save(_ config: VibeConfig, to url: URL = defaultPath()) throws {
        let parent = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        try data.write(to: url, options: .atomic)
    }

    /// Read-modify-write helper. Used by `vibe config set`.
    @discardableResult
    public static func update(
        at url: URL = defaultPath(),
        _ mutate: (inout VibeConfig) -> Void
    ) throws -> VibeConfig {
        var current = load(from: url)
        mutate(&current)
        try save(current, to: url)
        return current
    }

    /// Returns the value of a single key as a string, for `vibe config get`.
    public static func value(of key: String, in config: VibeConfig) -> String? {
        switch key {
        case "display":             return config.display
        case "socketPath":          return config.socketPath ?? ""
        case "logLevel":            return config.logLevel
        case "menuBarEnabled":      return config.menuBarEnabled ? "true" : "false"
        case "stopFallbackMessage": return config.stopFallbackMessage
        case "personalName":        return config.personalName
        case "stopPopupsEnabled":   return config.stopPopupsEnabled ? "true" : "false"
        case "theme":               return config.theme
        case "triggersPaused":      return config.triggersPaused ? "true" : "false"
        default:                    return nil
        }
    }

    /// Sets a single key from a string, for `vibe config set`.
    public static func setValue(_ value: String, for key: String, in config: inout VibeConfig) -> Bool {
        switch key {
        case "display":
            guard ["laptop", "main", "auto"].contains(value) else { return false }
            config.display = value
        case "socketPath":
            config.socketPath = value.isEmpty ? nil : value
        case "logLevel":
            guard ["debug", "info", "warn", "error"].contains(value) else { return false }
            config.logLevel = value
        case "menuBarEnabled":
            switch value.lowercased() {
            case "true", "1", "yes", "on":  config.menuBarEnabled = true
            case "false", "0", "no", "off": config.menuBarEnabled = false
            default: return false
            }
        case "stopFallbackMessage":
            // Empty clears the override and reverts to personalName-derived default.
            config.stopFallbackMessage = value
        case "personalName":
            guard !value.isEmpty else { return false }
            config.personalName = value
        case "stopPopupsEnabled":
            switch value.lowercased() {
            case "true", "1", "yes", "on":  config.stopPopupsEnabled = true
            case "false", "0", "no", "off": config.stopPopupsEnabled = false
            default: return false
            }
        case "theme":
            guard ["overworld", "cyberpunk", "space", "reef"].contains(value.lowercased()) else { return false }
            config.theme = value.lowercased()
        case "triggersPaused":
            switch value.lowercased() {
            case "true", "1", "yes", "on":  config.triggersPaused = true
            case "false", "0", "no", "off": config.triggersPaused = false
            default: return false
            }
        default:
            return false
        }
        return true
    }

    public static let validKeys = [
        "display", "socketPath", "logLevel", "menuBarEnabled",
        "stopFallbackMessage", "personalName", "stopPopupsEnabled", "theme", "triggersPaused",
    ]
}
