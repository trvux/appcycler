import AppKit

// AppCycler: cycle apps like Cmd+Tab, with a Liquid Glass bar. Shortcuts are set in Settings.

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
_ = Cycler.shared
let menuController = MenuController()
HotKeys.start()
DispatchQueue.main.async { Cycler.shared.warmUp() }
app.run()

