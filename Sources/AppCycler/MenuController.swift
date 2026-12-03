import AppKit

final class MenuController: NSObject {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let toggle = NSMenuItem(title: "Chỉ hiện app đang có cửa sổ trên màn hình", action: #selector(flip), keyEquivalent: "")

    override init() {
        super.init()
        item.button?.image = NSImage(systemSymbolName: "square.stack", accessibilityDescription: "AppCycler")
        toggle.target = self
        toggle.state = Settings.onlyOnScreen ? .on : .off
        let menu = NSMenu()
        menu.addItem(toggle)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Thoát AppCycler", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        item.menu = menu
    }

    @objc func flip() {
        Settings.onlyOnScreen.toggle()
        toggle.state = Settings.onlyOnScreen ? .on : .off
    }
    @objc func quitApp() { NSApp.terminate(nil) }
}

