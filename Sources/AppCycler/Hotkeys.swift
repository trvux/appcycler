import AppKit
import Carbon

// Carbon không tự lặp khi đè phím, nên tự lặp: chờ 0.22s rồi chuyển tiếp mỗi 0.06s
// cho tới khi nhả phím mũi tên (hoặc nhả ⌃⌥⌘, lúc đó phiên kết thúc).
var repeatTimer: Timer?

func stopRepeat() { repeatTimer?.invalidate(); repeatTimer = nil }

func startRepeat(step: Int, keyCode: Int) {
    stopRepeat()
    repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.22, repeats: false) { _ in
        repeatTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { t in
            let held = CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(keyCode))
            if held && Cycler.shared.isCycling { Cycler.shared.cycle(step) } else { t.invalidate(); repeatTimer = nil }
        }
    }
}

func registerHotKeys() {
    var specs = [
        EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
        EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
    ]
    InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
        var hk = EventHotKeyID()
        GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                          nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
        if GetEventKind(event) == UInt32(kEventHotKeyReleased) {
            stopRepeat()
        } else {
            let step = hk.id == 1 ? 1 : -1
            Cycler.shared.cycle(step)
            startRepeat(step: step, keyCode: hk.id == 1 ? kVK_RightArrow : kVK_LeftArrow)
        }
        return noErr
    }, 2, &specs, nil, nil)

    let mods = UInt32(controlKey | optionKey | cmdKey)
    for (id, code) in [(1, kVK_RightArrow), (2, kVK_LeftArrow)] {
        var ref: EventHotKeyRef?
        let st = RegisterEventHotKey(UInt32(code), mods,
                                     EventHotKeyID(signature: 0x41434359, id: UInt32(id)),
                                     GetApplicationEventTarget(), 0, &ref)
        if st != noErr { fputs("Không đăng ký được hotkey \(id): \(st) (app khác đang giữ phím này?)\n", stderr) }
    }
}

