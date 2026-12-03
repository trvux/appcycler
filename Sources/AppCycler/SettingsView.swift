import AppKit
import SwiftUI

struct SettingsView: View {
    // Same key and default as Settings.onlyOnScreen
    @AppStorage(Settings.key) private var onlyOnScreen = true

    var body: some View {
        Form {
            Section {
                Toggle("Only show apps with windows on screen", isOn: $onlyOnScreen)
                Text("Hides apps that run without a visible window, such as menu bar apps.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("App list")
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The Settings window. AppCycler has no Dock icon, so the window has to bring the app forward itself.
final class SettingsWindow {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            w.title = "AppCycler Settings"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
