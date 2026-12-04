import AppKit

final class Cycler {
    static let shared = Cycler()

    private var mru: [pid_t] = []          // most recently used first
    var isCycling: Bool { list != nil }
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
            guard let self else { return }
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if let app, app.processIdentifier == self.inFlight { self.activationDone() }
            guard self.list == nil, let app else { return }
            self.bringToFront(app.processIdentifier)
        }
    }

    /// Pays the one-time setup costs at launch (window list, SwiftUI, glass) instead of on the first press.
    func warmUp() {
        guard list == nil else { return }
        for a in candidates().prefix(8) { _ = item(a.processIdentifier) }
        let icon = NSImage(named: NSImage.applicationIconName) ?? NSImage()
        bar.warmUp(items: (1...3).map { Item(id: pid_t(-$0), name: "", icon: icon) })
    }

    private func bringToFront(_ pid: pid_t) {
        mru.removeAll { $0 == pid }
        mru.insert(pid, at: 0)
    }

    private func candidates() -> [NSRunningApplication] {
        if Settings.onlyOnScreen {
            // Fast path: ask only about apps that own an on-screen window. `NSWorkspace.runningApplications`
            // costs ~6 ms whenever LaunchServices has changed since the last call, which is nearly every press.
            let visible = Settings.pidsWithOnScreenWindows()
            var pids = mru.filter { visible.contains($0) }
            pids += visible.subtracting(pids).sorted()
            if let f = NSWorkspace.shared.frontmostApplication?.processIdentifier, !pids.contains(f) { pids.append(f) }
            return pids.compactMap { NSRunningApplication(processIdentifier: $0) }
                .filter { $0.activationPolicy == .regular && !$0.isTerminated }
        }
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
        let byPid = Dictionary(uniqueKeysWithValues: apps.map { ($0.processIdentifier, $0) })
        var out: [NSRunningApplication] = []
        for pid in mru { if let a = byPid[pid] { out.append(a) } }
        for a in apps where !mru.contains(a.processIdentifier) { out.append(a) }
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
        requestActivation(l[idx])
        render()
    }

    // One activation in flight at a time; while it is pending, only the newest target is kept.
    // Overlapping requests during a fast burst made the system focus apps out of order for a moment.
    private var inFlight: pid_t?
    private var pending: pid_t?
    private var inFlightTimeout: DispatchWorkItem?

    private func requestActivation(_ pid: pid_t) {
        guard inFlight == nil else { pending = pid; return }
        inFlight = pid
        activate(pid)
        // Not every activation posts a notification (app already frontmost, app refuses), so never wait forever.
        let work = DispatchWorkItem { [weak self] in self?.activationDone() }
        inFlightTimeout = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: work)
    }

    private func activationDone() {
        inFlightTimeout?.cancel(); inFlightTimeout = nil
        inFlight = nil
        if let next = pending { pending = nil; requestActivation(next) }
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

    private var previewTimer: Timer?

    /// Shows the bar for a moment with the current apps, so appearance changes in Settings are visible.
    func preview() {
        guard list == nil else { return }
        let items = candidates().prefix(6).compactMap { item($0.processIdentifier) }
        guard !items.isEmpty else { return }
        shownStart = -1; shownCount = -1
        bar.show(items: items, selected: min(1, items.count - 1))
        previewTimer?.invalidate()
        previewTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
            guard let self, self.list == nil else { return }
            self.bar.hide()
        }
    }

    /// Icons stay cached between sessions (loading them is the slow part of the first press); only quit apps are dropped.
    private func pruneItemCache() {
        itemCache = itemCache.filter { NSRunningApplication(processIdentifier: $0.key)?.isTerminated == false }
    }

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
        pruneItemCache()
        shownStart = -1; shownCount = -1
        bar.hide()
    }
}
