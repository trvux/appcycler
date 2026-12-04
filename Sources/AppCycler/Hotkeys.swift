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

    static func startRepeat(step: Int, keyCode: Int) {
        stopRepeat()
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: false) { _ in
            repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { t in
                let held = CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(keyCode))
                if held && Cycler.shared.isCycling { Cycler.shared.cycle(step) } else { t.invalidate(); repeatTimer = nil }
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

    /// Registers the pair for the current bar orientation. Returns an error message, or nil on success.
    static func reload() -> String? {
        stopRepeat()
        if register(next: Settings.nextShortcut, previous: Settings.previousShortcut) != noErr {
            return "That shortcut could not be registered. Try another one."
        }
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
    } else if HotKeys.shortcuts.indices.contains(Int(hk.id)) {
        let s = HotKeys.shortcuts[Int(hk.id)]
        let step = hk.id == 0 ? 1 : -1
        Cycler.shared.cycle(step, mods: s.flags)
        HotKeys.startRepeat(step: step, keyCode: s.keyCode)
    }
    return noErr
}
