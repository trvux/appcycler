import AppKit

enum Settings {
    static let key = "onlyOnScreen"
    static var onlyOnScreen: Bool {
        get { UserDefaults.standard.object(forKey: key) == nil ? true : UserDefaults.standard.bool(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    /// pid của các app đang có cửa sổ thật sự hiện trên màn hình (không tính minimize, app chạy ngầm)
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

