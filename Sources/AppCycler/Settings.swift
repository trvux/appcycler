import AppKit

enum BarPosition: String, CaseIterable, Identifiable {
    case bottom, top, left, right, center
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    /// Left and right show a vertical column; the others a horizontal row.
    var isVertical: Bool { self == .left || self == .right }
}

enum Settings {
    static let key = "onlyOnScreen"
    static var onlyOnScreen: Bool {
        get { UserDefaults.standard.object(forKey: key) == nil ? true : UserDefaults.standard.bool(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    // Appearance
    static let glassStyleKey = "glassStyle"       // "clear" or "regular" (frosted)
    static let glassDarknessKey = "glassDarkness" // 0...0.6, strength of a dark tint behind the bar
    static let iconSizeKey = "iconSize"           // points
    static let defaultIconSize: Double = 38
    static var iconSize: Double {
        let v = UserDefaults.standard.double(forKey: iconSizeKey)
        return v == 0 ? defaultIconSize : v
    }

    // Bar position. Left and right use a vertical column, so they get their own shortcut pair (↓/↑).
    static let barPositionKey = "barPosition"
    static var barPosition: BarPosition {
        get { BarPosition(rawValue: UserDefaults.standard.string(forKey: barPositionKey) ?? "") ?? .bottom }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: barPositionKey) }
    }

    private static func load(_ key: String, default d: Shortcut) -> Shortcut {
        guard let data = UserDefaults.standard.data(forKey: key),
              let s = try? JSONDecoder().decode(Shortcut.self, from: data) else { return d }
        return s
    }
    private static func save(_ s: Shortcut, key: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(s), forKey: key)
    }
    // The active pair is the one for the current bar orientation; the other pair is kept untouched.
    private static var nextKey: String { barPosition.isVertical ? "shortcutNextVertical" : "shortcutNext" }
    private static var previousKey: String { barPosition.isVertical ? "shortcutPreviousVertical" : "shortcutPrevious" }
    static var defaultNext: Shortcut { barPosition.isVertical ? .defaultNextVertical : .defaultNext }
    static var defaultPrevious: Shortcut { barPosition.isVertical ? .defaultPreviousVertical : .defaultPrevious }
    static var nextShortcut: Shortcut {
        get { load(nextKey, default: defaultNext) }
        set { save(newValue, key: nextKey) }
    }
    static var previousShortcut: Shortcut {
        get { load(previousKey, default: defaultPrevious) }
        set { save(newValue, key: previousKey) }
    }

    /// PIDs of apps that have a real window on screen (minimized windows and background apps do not count)
    static func pidsWithOnScreenWindows() -> Set<pid_t> {
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                              kCGNullWindowID) as? [[String: Any]] ?? []
        var out = Set<pid_t>()
        for w in info {
            guard (w[kCGWindowLayer as String] as? Int) == 0,
                  (w[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let pid = w[kCGWindowOwnerPID as String] as? pid_t,
                  let b = w[kCGWindowBounds as String] as? [String: Any],
                  (b["Width"] as? Double ?? 0) >= 50, (b["Height"] as? Double ?? 0) >= 50
            else { continue }
            out.insert(pid)
        }
        return out
    }
}

