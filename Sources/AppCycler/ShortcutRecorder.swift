import AppKit
import SwiftUI

/// A button that records the next key combination the user types.
struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button(recording ? "Type shortcut…" : shortcut.label) {
            recording ? stop() : start()
        }
        .buttonStyle(.bordered)
        .frame(minWidth: 140)
        .onDisappear(perform: stop)
    }

    private func start() {
        recording = true
        HotKeys.suspend() // otherwise the current shortcut would trigger instead of being recorded
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { stop(); return nil } // Esc cancels
            guard let recorded = Shortcut(event: event) else { NSSound.beep(); return nil } // needs a modifier
            shortcut = recorded
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording { recording = false; HotKeys.resume() }
    }
}
