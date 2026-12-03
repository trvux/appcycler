import AppKit

// AppCycler: ⌃⌥⌘→ / ⌃⌥⌘← chuyển app kiểu Cmd+Tab, có thanh Liquid Glass.

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
_ = Cycler.shared
let menuController = MenuController()
HotKeys.start()
var testSource: DispatchSourceSignal?
var testSource2: DispatchSourceSignal?
if ProcessInfo.processInfo.environment["AC_DEBUG"] == "login" {
    do { try LoginItem.setEnabled(true); print("enabled:", LoginItem.status.rawValue) } catch { print("error:", error) }
    do { try LoginItem.setEnabled(false); print("disabled:", LoginItem.status.rawValue) } catch { print("error:", error) }
    exit(0)
}
if ProcessInfo.processInfo.environment["AC_DEBUG"] == "shortcut" {
    let n = Shortcut(keyCode: 40, modifiers: Shortcut.defaultModifiers.rawValue, label: "⌃⌥⌘K")
    let p = Shortcut(keyCode: 38, modifiers: Shortcut.defaultModifiers.rawValue, label: "⌃⌥⌘J")
    print("apply new:", HotKeys.apply(next: n, previous: p) ?? "ok")
    print("saved:", Settings.nextShortcut.label, Settings.previousShortcut.label)
    print("apply duplicate:", HotKeys.apply(next: n, previous: n) ?? "ok")
    print("saved after reject:", Settings.nextShortcut.label, Settings.previousShortcut.label)
    print("apply no-modifier shortcut from event: n/a")
    print("reset:", HotKeys.apply(next: .defaultNext, previous: .defaultPrevious) ?? "ok", Settings.nextShortcut.label, Settings.previousShortcut.label)
    exit(0)
}
if ProcessInfo.processInfo.environment["AC_DEBUG"] != nil {
    signal(SIGUSR1, SIG_IGN)
    let src = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
    src.setEventHandler { Cycler.shared.testHold = 2.0; Cycler.shared.cycle(1) }
    src.resume()
    testSource = src
    signal(SIGUSR2, SIG_IGN)
    let src2 = DispatchSource.makeSignalSource(signal: SIGUSR2, queue: .main)
    src2.setEventHandler { SettingsWindow.shared.show() }
    src2.resume()
    testSource2 = src2
}
app.run()

