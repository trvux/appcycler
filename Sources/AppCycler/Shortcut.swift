import AppKit
import Carbon

/// A global shortcut: one key plus at least one modifier.
struct Shortcut: Codable, Equatable {
    var keyCode: Int
    var modifiers: UInt        // NSEvent.ModifierFlags raw value, limited to ⌃⌥⇧⌘
    var label: String          // what the user sees, e.g. "⌃⌥⌘→"

    static let allowedModifiers: NSEvent.ModifierFlags = [.control, .option, .shift, .command]

    static let defaultNext = Shortcut(keyCode: kVK_RightArrow, modifiers: defaultModifiers.rawValue, label: "⌃⌥⌘→")
    static let defaultPrevious = Shortcut(keyCode: kVK_LeftArrow, modifiers: defaultModifiers.rawValue, label: "⌃⌥⌘←")
    static let defaultNextVertical = Shortcut(keyCode: kVK_DownArrow, modifiers: defaultModifiers.rawValue, label: "⌃⌥⌘↓")
    static let defaultPreviousVertical = Shortcut(keyCode: kVK_UpArrow, modifiers: defaultModifiers.rawValue, label: "⌃⌥⌘↑")
    static let defaultModifiers: NSEvent.ModifierFlags = [.control, .option, .command]

    var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers) }

    /// Modifier mask in the form Carbon's RegisterEventHotKey expects.
    var carbonModifiers: UInt32 {
        var m = 0
        if flags.contains(.control) { m |= controlKey }
        if flags.contains(.option) { m |= optionKey }
        if flags.contains(.shift) { m |= shiftKey }
        if flags.contains(.command) { m |= cmdKey }
        return UInt32(m)
    }

    init(keyCode: Int, modifiers: UInt, label: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.label = label
    }

    /// Builds a shortcut from a key press, or nil when it has no modifier.
    init?(event: NSEvent) {
        let mods = event.modifierFlags.intersection(Shortcut.allowedModifiers)
        guard !mods.isEmpty else { return nil }
        self.keyCode = Int(event.keyCode)
        self.modifiers = mods.rawValue
        self.label = Shortcut.symbols(for: mods) + Shortcut.keyName(keyCode: Int(event.keyCode),
                                                                     characters: event.charactersIgnoringModifiers)
    }

    private static func symbols(for mods: NSEvent.ModifierFlags) -> String {
        var s = ""
        if mods.contains(.control) { s += "⌃" }
        if mods.contains(.option) { s += "⌥" }
        if mods.contains(.shift) { s += "⇧" }
        if mods.contains(.command) { s += "⌘" }
        return s
    }

    private static let named: [Int: String] = [
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    private static func keyName(keyCode: Int, characters: String?) -> String {
        if let n = named[keyCode] { return n }
        return characters?.uppercased() ?? "Key \(keyCode)"
    }
}
