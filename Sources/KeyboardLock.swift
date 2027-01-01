import AppKit
import IOKit.hidsystem

/// Sits between the keyboard and every app, and drops the presses KeyFilter says to block.
final class KeyboardLock: ObservableObject {
    static let shared = KeyboardLock()

    @Published private(set) var isLocked = false
    @Published private(set) var isRecording = false
    @Published private(set) var message: String?

    @Published var selected: Set<Int> {
        didSet {
            UserDefaults.standard.set(Array(selected), forKey: "selected")
            updateFilter()
            if isLocked && selected.isEmpty { stop() }
        }
    }
    @Published private(set) var combo: Set<Int> {
        didSet {
            UserDefaults.standard.set(Array(combo), forKey: "combo")
            updateFilter()
        }
    }

    private var filter = KeyFilter()
    private var tap: CFMachPort?
    private var hidSystem: io_connect_t = 0
    private var capsLockWasOn = false

    private static let capsLock = 57
    private static let systemDefined = CGEventType(rawValue: 14)! // volume, brightness and playback keys
    /// Each modifier key's own bit in an event's flags, and the bit it shares with its twin.
    private static let modifiers: [Int: (own: UInt64, shared: CGEventFlags)] = [
        59: (0x1, .maskControl), 62: (0x2000, .maskControl),
        56: (0x2, .maskShift), 60: (0x4, .maskShift),
        55: (0x8, .maskCommand), 54: (0x10, .maskCommand),
        58: (0x20, .maskAlternate), 61: (0x40, .maskAlternate),
    ]

    init() {
        let saved = UserDefaults.standard
        selected = Set(saved.array(forKey: "selected") as? [Int] ?? [])
        // Left Shift + Right Shift + Esc: far apart, so a paw or a cloth is unlikely to hit all three.
        combo = Set(saved.array(forKey: "combo") as? [Int] ?? [56, 60, 53])
        updateFilter()
        IOServiceOpen(IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass)),
                      mach_task_self_, UInt32(kIOHIDParamConnectType), &hidSystem)
    }

    var comboText: String {
        // Modifiers first, in the order people say them.
        let order = [63, 59, 62, 58, 61, 56, 60, 55, 54]
        return combo.sorted {
            (order.firstIndex(of: $0) ?? order.count, $0) < (order.firstIndex(of: $1) ?? order.count, $1)
        }.map(Keyboard.name).joined(separator: " + ")
    }

    func lock() { start(.locked) }
    func record() { start(.recording) }

    func stop() {
        filter.start(.idle)
        modeChanged()
    }

    private func start(_ mode: KeyFilter.Mode) {
        message = nil
        guard startListening() else {
            message = "Keyboard Lock needs your permission first. Turn it on in System Settings > Privacy & Security > Accessibility, then try again."
            AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
            return
        }
        IOHIDGetModifierLockState(hidSystem, Int32(kIOHIDCapsLockState), &capsLockWasOn)
        filter.start(mode)
        modeChanged()
    }

    private func modeChanged() {
        isLocked = filter.mode == .locked
        isRecording = filter.mode == .recording
        stopListeningIfDone()
    }

    private func updateFilter() {
        filter.blocked = Set(Keyboard.keys.filter { selected.contains($0.id) }.flatMap(\.codes))
        filter.blocksEverything = selected.count == Keyboard.keys.count
        filter.combo = combo
    }

    // MARK: - Listening to the keyboard

    private func startListening() -> Bool {
        guard AXIsProcessTrusted() else { return false }
        if tap == nil {
            // Mouse events are here only so a blocked Command key doesn't turn clicks into Command-clicks.
            let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, Self.systemDefined,
                                        .leftMouseDown, .leftMouseUp, .leftMouseDragged,
                                        .rightMouseDown, .rightMouseUp, .scrollWheel]
            tap = CGEvent.tapCreate(
                tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
                eventsOfInterest: types.reduce(0) { $0 | 1 << CGEventMask($1.rawValue) },
                callback: { _, type, event, lock in
                    let lock = Unmanaged<KeyboardLock>.fromOpaque(lock!).takeUnretainedValue()
                    return lock.shouldBlock(type, event) ? nil : Unmanaged.passUnretained(event)
                },
                userInfo: Unmanaged.passUnretained(self).toOpaque())
            guard let tap else { return false }
            CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        }
        CGEvent.tapEnable(tap: tap!, enable: true)
        return true
    }

    /// Keeps listening after unlocking until the blocked keys are let go, so their releases stay blocked.
    private func stopListeningIfDone() {
        guard filter.mode == .idle, filter.swallowed.isEmpty, let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
    }

    private func shouldBlock(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            recoverListening()
            return false
        case .keyDown:
            removeBlockedModifiers(from: event)
            return press(code, isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0)
        case .keyUp:
            removeBlockedModifiers(from: event)
            return release(code)
        case .flagsChanged where code == Self.capsLock:
            return blockCapsLock()
        case .flagsChanged:
            let isDown = Self.modifiers[code].map { event.flags.rawValue & $0.own != 0 }
                ?? event.flags.contains(.maskSecondaryFn)
            let block = isDown ? press(code) : release(code)
            removeBlockedModifiers(from: event)
            return block
        case Self.systemDefined:
            guard let media = NSEvent(cgEvent: event), media.subtype.rawValue == 8 else { return false }
            let code = mediaBase + (media.data1 >> 16) & 0xFFFF
            let isDown = (media.data1 >> 8) & 0xFF == 0xA
            return isDown ? press(code, isRepeat: media.data1 & 1 != 0) : release(code)
        default:
            removeBlockedModifiers(from: event)
            return false
        }
    }

    private func press(_ code: Int, isRepeat: Bool = false) -> Bool {
        let result = filter.press(code, isRepeat: isRepeat)
        if result.outcome == .unlocked { modeChanged() }
        return result.swallow
    }

    private func release(_ code: Int) -> Bool {
        let result = filter.release(code)
        if case .recorded(let keys) = result.outcome {
            if keys.count > 1 {
                combo = keys
            } else {
                message = "Use at least two keys, so one paw can't undo it. Your old keys are unchanged."
            }
            modeChanged()
        }
        stopListeningIfDone()
        return result.swallow
    }

    private func removeBlockedModifiers(from event: CGEvent) {
        var flags = event.flags.rawValue
        for (code, modifier) in Self.modifiers where filter.swallowed.contains(code) {
            flags &= ~modifier.own
            let twins = Self.modifiers.values.filter { $0.shared == modifier.shared }
            if twins.allSatisfy({ flags & $0.own == 0 }) { flags &= ~modifier.shared.rawValue }
        }
        if flags != event.flags.rawValue { event.flags = CGEventFlags(rawValue: flags) }
    }

    /// Caps Lock flips before the event reaches us, so blocking it means flipping it back.
    private func blockCapsLock() -> Bool {
        guard filter.blocks(Self.capsLock) else { return false }
        var isOn = false
        IOHIDGetModifierLockState(hidSystem, Int32(kIOHIDCapsLockState), &isOn)
        if isOn != capsLockWasOn { IOHIDSetModifierLockState(hidSystem, Int32(kIOHIDCapsLockState), capsLockWasOn) }
        return true
    }

    /// macOS pauses a slow listener. Without permission, restarting it could freeze all input, so unlock instead.
    private func recoverListening() {
        guard let tap else { return }
        if AXIsProcessTrusted() {
            if filter.mode != .idle { CGEvent.tapEnable(tap: tap, enable: true) }
        } else {
            CFMachPortInvalidate(tap)
            self.tap = nil
            stop()
        }
    }
}
