import AppKit
import SwiftUI

struct SettingsView: View {
    // Same key and default as Settings.onlyOnScreen
    @AppStorage(Settings.key) private var onlyOnScreen = true
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var needsApproval = LoginItem.needsApproval
    @State private var loginError: String?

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
