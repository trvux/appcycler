import AppKit
import Carbon

/// Global hotkeys through Carbon, which needs no Accessibility permission.
enum HotKeys {
    private static var refs: [EventHotKeyRef] = []
    static var shortcuts: [Shortcut] = []
    private static var installed = false

    // Carbon does not repeat a held hotkey, so repeat by hand: wait 0.22s, then step every 0.06s
    // until the arrow is released or the session ends.
    private static var repeatTimer: Timer?

    static func stopRepeat() { repeatTimer?.invalidate(); repeatTimer = nil }

    static func startRepeat(keyCode: Int, action: @escaping () -> Void) {
        stopRepeat()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: false) { _ in
            repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { t in
                let held = CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(keyCode))
                if held && Cycler.shared.isCycling { action() } else { t.invalidate(); repeatTimer = nil }
            }
        }
    }

    private static func install() {
        guard !installed else { return }
        installed = true
        var specs = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        InstallEventHandler(GetApplicationEventTarget(), hotKeyHandler, 2, &specs, nil, nil)
    }

    /// Shortcuts are stored by registration order, but ids 2 and 3 may be missing; look up by key code.
    static func shortcut(forID id: UInt32) -> Shortcut? {
        switch id {
        case 0: return shortcuts.indices.contains(0) ? shortcuts[0] : nil
        case 1: return shortcuts.indices.contains(1) ? shortcuts[1] : nil
        case 2: return shortcuts.first { $0.keyCode == kVK_DownArrow }
        case 3: return shortcuts.first { $0.keyCode == kVK_UpArrow }
        default: return nil
        }
    }

    private static func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs.removeAll()
    }

    /// Registers next (id 0) and previous (id 1). Returns the first failing status, or noErr.
    @discardableResult
    static func register(next: Shortcut, previous: Shortcut) -> OSStatus {
        install()
        unregisterAll()
        shortcuts = [next, previous]
        for (id, s) in shortcuts.enumerated() {
            var ref: EventHotKeyRef?
            let st = RegisterEventHotKey(UInt32(s.keyCode), s.carbonModifiers,
                                         EventHotKeyID(signature: 0x41434359, id: UInt32(id)),
                                         GetApplicationEventTarget(), 0, &ref)
            if st != noErr { unregisterAll(); return st }
            if let ref { refs.append(ref) }
        }
        // ↓ (id 2) and ↑ (id 3) move between windows, with the same modifiers as "next".
        // A failure here is ignored: the main shortcuts still work.
        if Settings.windowCycling {
            for (id, key) in [(2, kVK_DownArrow), (3, kVK_UpArrow)] {
                let s = Shortcut(keyCode: key, modifiers: next.modifiers, label: "")
                var ref: EventHotKeyRef?
                if RegisterEventHotKey(UInt32(s.keyCode), s.carbonModifiers,
                                       EventHotKeyID(signature: 0x41434359, id: UInt32(id)),
                                       GetApplicationEventTarget(), 0, &ref) == noErr, let ref {
                    refs.append(ref)
                    shortcuts.append(s)
                }
            }
        }
        return noErr
    }

    /// Registers the saved shortcuts. Call once at launch.
    static func start() {
        let st = register(next: Settings.nextShortcut, previous: Settings.previousShortcut)
        if st != noErr { fputs("Could not register hotkeys: \(st)\n", stderr) }
    }

    /// Saves and registers new shortcuts. Returns an error message, or nil on success.
    static func apply(next: Shortcut, previous: Shortcut) -> String? {
        if next.keyCode == previous.keyCode && next.modifiers == previous.modifiers {
            return "Next and previous need different shortcuts."
        }
        if register(next: next, previous: previous) != noErr {
            register(next: Settings.nextShortcut, previous: Settings.previousShortcut)
            return "That shortcut could not be registered. Try another one."
        }
        Settings.nextShortcut = next
        Settings.previousShortcut = previous
        return nil
    }

    /// Pause while a shortcut is being recorded, so the key press reaches the recorder.
    static func suspend() { unregisterAll() }
    static func resume() { register(next: Settings.nextShortcut, previous: Settings.previousShortcut) }
}

/// Carbon callback. A plain function, because a C function pointer cannot capture context.
private func hotKeyHandler(_: EventHandlerCallRef?, _ event: EventRef?, _: UnsafeMutableRawPointer?) -> OSStatus {
    var hk = EventHotKeyID()
    GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                      nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
    if GetEventKind(event) == UInt32(kEventHotKeyReleased) {
        HotKeys.stopRepeat()
    } else if let s = HotKeys.shortcut(forID: hk.id) {
        let step = (hk.id == 0 || hk.id == 2) ? 1 : -1
        let action: () -> Void = hk.id < 2
            ? { Cycler.shared.cycle(step, mods: s.flags) }
            : { Cycler.shared.cycleWindow(step, mods: s.flags) }
        action()
        HotKeys.startRepeat(keyCode: s.keyCode, action: action)
    }
    return noErr
}
