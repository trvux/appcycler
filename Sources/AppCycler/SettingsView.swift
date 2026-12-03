import AppKit
import SwiftUI

struct SettingsView: View {
    // Same key and default as Settings.onlyOnScreen
    @AppStorage(Settings.key) private var onlyOnScreen = true
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var needsApproval = LoginItem.needsApproval
    @State private var loginError: String?
    @State private var next = Settings.nextShortcut
    @State private var previous = Settings.previousShortcut
    @State private var shortcutError: String?
    @AppStorage(Settings.windowCyclingKey) private var windowCycling = false
    @State private var trusted = WindowList.isTrusted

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

            Section {
                LabeledContent("Next app") {
                    ShortcutRecorder(shortcut: Binding(get: { next }, set: { update(next: $0, previous: previous) }))
                }
                LabeledContent("Previous app") {
                    ShortcutRecorder(shortcut: Binding(get: { previous }, set: { update(next: next, previous: $0) }))
                }
                Text("Click a shortcut, then press the new keys. Hold the modifiers and press again to go further. Esc cancels.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let shortcutError {
                    Text(shortcutError).font(.caption).foregroundStyle(.red)
                }
                Button("Reset to defaults") { update(next: .defaultNext, previous: .defaultPrevious) }
                Toggle("Switch windows with ↑ / ↓ (experimental)", isOn: $windowCycling)
                    .onChange(of: windowCycling) { _, on in
                        HotKeys.resume()
                        if on && !WindowList.isTrusted { WindowList.requestTrust() }
                        trusted = WindowList.isTrusted
                    }
                Text("While the bar is open, ↑ and ↓ move between the windows of the selected app and show the window title. Needs the Accessibility permission.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if windowCycling && !trusted {
                    HStack {
                        Text("Allow AppCycler in System Settings › Privacy & Security › Accessibility.")
                            .font(.caption)
                            .foregroundStyle(.red)
                        Spacer()
                        Button("Open") { WindowList.openAccessibilitySettings() }
                    }
                }
            } header: {
                Text("Shortcuts")
            }

            Section {
                Toggle("Launch at login", isOn: Binding(
                    get: { launchAtLogin },
                    set: { setLaunchAtLogin($0) }
                ))
                if needsApproval {
                    HStack {
                        Text("Allow AppCycler in System Settings › Login Items.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open") { LoginItem.openSystemSettings() }
                    }
                }
                if let loginError {
                    Text(loginError).font(.caption).foregroundStyle(.red)
                }
            } header: {
                Text("General")
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { refreshLogin(); trusted = WindowList.isTrusted }
    }

    private func update(next n: Shortcut, previous p: Shortcut) {
        if let error = HotKeys.apply(next: n, previous: p) {
            shortcutError = error
        } else {
            shortcutError = nil
            next = n
            previous = p
        }
    }

    private func refreshLogin() {
        launchAtLogin = LoginItem.isEnabled
        needsApproval = LoginItem.needsApproval
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            try LoginItem.setEnabled(on)
            loginError = nil
        } catch {
            loginError = "Could not change launch at login: \(error.localizedDescription)"
        }
        refreshLogin()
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
