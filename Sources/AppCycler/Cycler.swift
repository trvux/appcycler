import AppKit

final class Cycler {
    static let shared = Cycler()

    private var mru: [pid_t] = []          // app dùng gần nhất ở đầu
    var isCycling: Bool { list != nil }
    private var list: [pid_t]?             // danh sách đóng băng trong một phiên
    private var idx = 0
    private var sessionMods = Shortcut.defaultModifiers // modifiers that must stay held
    private var timer: Timer?
    private let bar = Bar()
    var testHold: Double = 0 // chỉ dùng khi test bằng SIGUSR1

    init() {
        // khởi tạo MRU từ thứ tự cửa sổ trước → sau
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
        if ProcessInfo.processInfo.environment["AC_DEBUG"] != nil { fputs("cycle \(step), apps=\(candidates().map { $0.localizedName ?? "?" })\n", stderr) }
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

    // Chỉ dựng lại thanh khi cần; còn lại chỉ đổi ô chọn để icon không bị nháy.
    private func render() {
        guard let l = list else { return }
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main!
        let maxN = max(1, Int((screen.frame.width - 60 - Metrics.pad * 2 + Metrics.gap) / (Metrics.cell + Metrics.gap)))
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
        if testHold > 0 { testHold -= 0.03; if testHold <= 0 { endSession() }; return }
        if !f.isSuperset(of: sessionMods) { endSession() }
    }

    private func endSession() {
        timer?.invalidate(); timer = nil
        if let l = list { bringToFront(l[idx]) }
        list = nil
        itemCache.removeAll()
        shownStart = -1; shownCount = -1
        bar.hide()
    }
}

