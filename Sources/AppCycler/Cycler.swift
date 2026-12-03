import AppKit

final class Cycler {
    static let shared = Cycler()

    private var mru: [pid_t] = []          // most recently used first
    var isCycling: Bool { list != nil }

    // Windows of the selected app, captured the first time ↑/↓ is used for that app in a session.
    private var windows: [WindowList.Entry] = []
    private var windowIdx = 0
    private var windowsFor: pid_t = 0
    private var list: [pid_t]?             // frozen for the duration of one session
    private var idx = 0
    private var sessionMods = Shortcut.defaultModifiers // modifiers that must stay held
    private var timer: Timer?
    private let bar = Bar()

    init() {
        // seed the MRU list from the current window order, front to back
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                              kCGNullWindowID) as? [[String: Any]] ?? []
        for w in info where (w[kCGWindowLayer as String] as? Int) == 0 {
            if let pid = w[kCGWindowOwnerPID as String] as? pid_t, !mru.contains(pid) { mru.append(pid) }
        }
        if let f = NSWorkspace.shared.frontmostApplication { bringToFront(f.processIdentifier) }

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let self, self.list == nil,
                  let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            else { return }
            self.bringToFront(app.processIdentifier)
        }
    }

    private func bringToFront(_ pid: pid_t) {
        mru.removeAll { $0 == pid }
        mru.insert(pid, at: 0)
    }

    private func candidates() -> [NSRunningApplication] {
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
        let byPid = Dictionary(uniqueKeysWithValues: apps.map { ($0.processIdentifier, $0) })
        var out: [NSRunningApplication] = []
        for pid in mru { if let a = byPid[pid] { out.append(a) } }
        for a in apps where !mru.contains(a.processIdentifier) { out.append(a) }
        if Settings.onlyOnScreen {
            let visible = Settings.pidsWithOnScreenWindows()
            let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
            out = out.filter { visible.contains($0.processIdentifier) || $0.processIdentifier == front }
        }
        return out
    }

    func cycle(_ step: Int, mods: NSEvent.ModifierFlags = Shortcut.defaultModifiers) {
        if list == nil {
            var apps = candidates()
            guard apps.count > 1 else { return }
            if let f = NSWorkspace.shared.frontmostApplication,
               let i = apps.firstIndex(where: { $0.processIdentifier == f.processIdentifier }) {
                apps.insert(apps.remove(at: i), at: 0)
            }
            list = apps.map { $0.processIdentifier }
            idx = 0
            sessionMods = mods
            timer = Timer(timeInterval: 0.03, repeats: true) { [weak self] _ in self?.pollModifiers() }
            RunLoop.main.add(timer!, forMode: .common)
        }
        guard let l = list else { return }
        idx = ((idx + step) % l.count + l.count) % l.count
        activate(l[idx])
        render()
        if windowsFor != 0 { windowsFor = 0; bar.setTitle(nil) } // moved to another app
    }

    /// ↓/↑ while the bar is open: raise the next/previous window of the selected app.
    func cycleWindow(_ step: Int, mods: NSEvent.ModifierFlags = Shortcut.defaultModifiers) {
        if list == nil { cycle(0, mods: mods) } // start a session on the current app
        guard let l = list else { return }
        let pid = l[idx]
        if windowsFor != pid {
            windows = WindowList.windows(of: pid)
            windowIdx = 0
            windowsFor = pid
        }
        guard !windows.isEmpty else {
            bar.setTitle(WindowList.isTrusted ? "No windows on this Space" : "Allow Accessibility in Settings")
            return
        }
        windowIdx = ((windowIdx + step) % windows.count + windows.count) % windows.count
        WindowList.raise(windows[windowIdx])
        bar.setTitle("\(windows[windowIdx].title)  \(windowIdx + 1)/\(windows.count)")
    }

    private func activate(_ pid: pid_t) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        if let url = app.bundleURL {
            let cfg = NSWorkspace.OpenConfiguration()
            cfg.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: cfg, completionHandler: nil)
        } else {
            app.activate()
        }
    }

    private var itemCache: [pid_t: Item] = [:]
    private var shownStart = -1, shownCount = -1

    private func item(_ pid: pid_t) -> Item? {
        if let i = itemCache[pid] { return i }
        guard let app = NSRunningApplication(processIdentifier: pid) else { return nil }
        let icon = app.icon ?? NSImage(named: NSImage.applicationIconName)!
        let i = Item(id: pid, name: app.localizedName ?? "", icon: icon)
        itemCache[pid] = i
        return i
    }

    // Rebuild the bar only when needed; otherwise just move the selection so icons do not flicker.
    private func render() {
        guard let l = list else { return }
        let screenWidth = Screens.underMouse()?.frame.width ?? 1440
        let maxN = max(1, Int((screenWidth - 60 - Metrics.pad * 2 + Metrics.gap) / (Metrics.cell + Metrics.gap)))
        let n = min(l.count, maxN)
        var start = 0
        if l.count > n { start = max(0, min(idx - n / 2, l.count - n)) }
        if start == shownStart && n == shownCount {
            bar.model.selected = idx - start
        } else {
            let items = l[start..<(start + n)].compactMap { item($0) }
            bar.show(items: items, selected: idx - start)
            shownStart = start; shownCount = n
        }
    }

    private func pollModifiers() {
        let f = NSEvent.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if !f.isSuperset(of: sessionMods) { endSession() }
    }

    private func endSession() {
        timer?.invalidate(); timer = nil
        if let l = list { bringToFront(l[idx]) }
        list = nil
        itemCache.removeAll()
        windows = []; windowsFor = 0
        shownStart = -1; shownCount = -1
        bar.hide()
    }
}

