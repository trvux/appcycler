import AppKit

enum Settings {
    static let key = "onlyOnScreen"
    static var onlyOnScreen: Bool {
        get { UserDefaults.standard.object(forKey: key) == nil ? true : UserDefaults.standard.bool(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static let windowCyclingKey = "windowCycling"
    /// ↑/↓ move between the windows of the selected app. Off by default: it needs Accessibility.
    static var windowCycling: Bool {
        get { UserDefaults.standard.bool(forKey: windowCyclingKey) }
        set { UserDefaults.standard.set(newValue, forKey: windowCyclingKey) }
    }

    private static func load(_ key: String, default d: Shortcut) -> Shortcut {
        guard let data = UserDefaults.standard.data(forKey: key),
              let s = try? JSONDecoder().decode(Shortcut.self, from: data) else { return d }
        return s
    }
    private static func save(_ s: Shortcut, key: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(s), forKey: key)
    }
    static var nextShortcut: Shortcut {
        get { load("shortcutNext", default: .defaultNext) }
        set { save(newValue, key: "shortcutNext") }
    }
    static var previousShortcut: Shortcut {
        get { load("shortcutPrevious", default: .defaultPrevious) }
        set { save(newValue, key: "shortcutPrevious") }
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

