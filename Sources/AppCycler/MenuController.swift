import AppKit

/// Menu bar icon with a standard menu: Settings… and Quit.
final class MenuController: NSObject {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    override init() {
        super.init()
        item.button?.image = NSImage(systemSymbolName: "square.stack", accessibilityDescription: "AppCycler")
        let menu = NSMenu()
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit AppCycler", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        item.menu = menu
    }

    @objc func openSettings() { SettingsWindow.shared.show() }
    @objc func quitApp() { NSApp.terminate(nil) }
}
