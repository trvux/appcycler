import AppKit
import ApplicationServices

/// Windows of another app, read through the Accessibility API (needs the Accessibility permission).
enum WindowList {
    struct Entry {
        let element: AXUIElement
        let title: String
    }

    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt that sends the user to Privacy & Security › Accessibility.
    static func requestTrust() {
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Standard, non-minimized windows of the app, in the order the system reports them.
    /// Only windows on the current Space are visible to the Accessibility API.
    static func windows(of pid: pid_t) -> [Entry] {
        guard isTrusted else { return [] }
        let app = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let windows = value as? [AXUIElement] else { return [] }
        return windows.compactMap { w in
            guard string(w, kAXSubroleAttribute) == kAXStandardWindowSubrole as String,
                  bool(w, kAXMinimizedAttribute) != true else { return nil }
            let title = string(w, kAXTitleAttribute) ?? ""
            return Entry(element: w, title: title.isEmpty ? "Untitled" : title)
        }
    }

    static func raise(_ entry: Entry) {
        AXUIElementSetAttributeValue(entry.element, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(entry.element, kAXRaiseAction as CFString)
    }

    private static func string(_ el: AXUIElement, _ attr: String) -> String? {
        var v: CFTypeRef?
        AXUIElementCopyAttributeValue(el, attr as CFString, &v)
        return v as? String
    }

    private static func bool(_ el: AXUIElement, _ attr: String) -> Bool? {
        var v: CFTypeRef?
        AXUIElementCopyAttributeValue(el, attr as CFString, &v)
        return v as? Bool
    }
}
