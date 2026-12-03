import AppKit

// AppCycler: ⌃⌥⌘→ / ⌃⌥⌘← chuyển app kiểu Cmd+Tab, có thanh Liquid Glass.

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
_ = Cycler.shared
let menuController = MenuController()
registerHotKeys()
var testSource: DispatchSourceSignal?
var testSource2: DispatchSourceSignal?
if ProcessInfo.processInfo.environment["AC_DEBUG"] == "login" {
    do { try LoginItem.setEnabled(true); print("enabled:", LoginItem.status.rawValue) } catch { print("error:", error) }
    do { try LoginItem.setEnabled(false); print("disabled:", LoginItem.status.rawValue) } catch { print("error:", error) }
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

