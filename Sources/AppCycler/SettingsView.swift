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
    @AppStorage(Settings.glassStyleKey) private var glassStyle = "clear"
    @AppStorage(Settings.glassDarknessKey) private var glassDarkness = 0.0
    @AppStorage(Settings.iconSizeKey) private var iconSize = Settings.defaultIconSize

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
                Picker("Glass", selection: $glassStyle) {
                    Text("Clear").tag("clear")
                    Text("Frosted").tag("regular")
                }
                .pickerStyle(.segmented)
                LabeledContent("Darkness") {
                    Slider(value: $glassDarkness, in: 0...0.6)
                        .frame(width: 200)
                }
                LabeledContent("Icon size") {
                    HStack {
                        Slider(value: $iconSize, in: 28...64, step: 2)
                            .frame(width: 200)
                        Text("\(Int(iconSize))")
                            .monospacedDigit()
                            .frame(width: 26, alignment: .trailing)
                    }
                }
                Button("Reset appearance") {
                    glassStyle = "clear"
                    glassDarkness = 0
                    iconSize = Settings.defaultIconSize
                }
            } header: {
                Text("Appearance")
            }
            .onChange(of: glassStyle) { _, _ in Cycler.shared.preview() }
            .onChange(of: glassDarkness) { _, _ in Cycler.shared.preview() }
            .onChange(of: iconSize) { _, _ in Cycler.shared.preview() }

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
        .onAppear(perform: refreshLogin)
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
