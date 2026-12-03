import AppKit

// AppCycler: ⌃⌥⌘→ / ⌃⌥⌘← chuyển app kiểu Cmd+Tab, có thanh Liquid Glass.

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
_ = Cycler.shared
let menuController = MenuController()
registerHotKeys()
var testSource: DispatchSourceSignal?
if ProcessInfo.processInfo.environment["AC_DEBUG"] != nil {
    signal(SIGUSR1, SIG_IGN)
    let src = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
    src.setEventHandler { Cycler.shared.testHold = 2.0; Cycler.shared.cycle(1) }
    src.resume()
    testSource = src
}
app.run()

