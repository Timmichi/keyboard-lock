import SwiftUI

struct PanelView: View {
    @ObservedObject var lock: KeyboardLock
    /// While dragging across keys: true adds them, false removes them.
    @State private var dragAdds: Bool?

    private let unit: CGFloat = 38
    private static let offColor = Color(red: 0.80, green: 0.22, blue: 0.14)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            status

            HStack {
                Text("Choose keys: click or drag across them.")
                Spacer()
                Button("All") { lock.selected = Set(Keyboard.keys.map(\.id)) }
                Button("Sound") { lock.selected = Keyboard.soundKeys }
                Button("None") { lock.selected = [] }
            }

            keyboard

            HStack {
                Text("Turn back on with")
                Text(lock.isRecording ? "Hold the keys, then let go" : lock.comboText).bold()
                Spacer()
                if lock.isRecording {
                    Button("Cancel") { lock.stop() }
                } else {
                    Button("Change") { lock.record() }.disabled(lock.isLocked)
                }
            }

            if let message = lock.message {
                Text(message).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Button(lock.isLocked ? "Turn keys back on" : "Turn off \(countText)") {
                    lock.isLocked ? lock.stop() : lock.lock()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!lock.isLocked && (lock.selected.isEmpty || lock.isRecording))
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(16)
        .frame(width: Keyboard.size.width * unit + 32)
        .onDisappear { if lock.isRecording { lock.stop() } }
    }

    /// Same height either way, so the keyboard doesn't move when keys go off.
    private var status: some View {
        HStack(spacing: 12) {
            Image(systemName: lock.isLocked ? "lock.fill" : "checkmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(lock.isLocked ? Color.white : Color.green)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(statusTitle).font(.headline)
                Text(statusDetail).font(.callout)
            }
            Spacer()
        }
        .foregroundStyle(lock.isLocked ? Color.white : Color.primary)
        .padding(12)
        .background(lock.isLocked ? Self.offColor : Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }

    private var statusTitle: String {
        guard lock.isLocked else { return "All keys are on" }
        return switch lock.selected.count {
        case 1: "1 key is off"
        case Keyboard.keys.count: "Every key is off"
        default: "\(lock.selected.count) keys are off"
        }
    }

    private var statusDetail: String {
        if lock.isLocked { return "Hold \(lock.comboText) to turn your keys back on." }
        if lock.selected.isEmpty { return "Choose the keys you want to turn off." }
        return "You've chosen \(countText). Nothing is off until you click the button below."
    }

    private var countText: String {
        switch lock.selected.count {
        case 0: "keys"
        case 1: "1 key"
        case Keyboard.keys.count: "every key"
        default: "\(lock.selected.count) keys"
        }
    }

    private var keyboard: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Keyboard.keys) { key in
                let isSelected = lock.selected.contains(key.id)
                cap(key, isSelected: isSelected)
                    .frame(width: key.frame.width * unit - 4, height: key.frame.height * unit - 4)
                    .offset(x: key.frame.minX * unit + 2, y: key.frame.minY * unit + 2)
                    .accessibilityElement()
                    .accessibilityLabel(key.name)
                    .accessibilityValue(isSelected && lock.isLocked ? "Off" : "On")
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { set(key.id, on: !isSelected) }
            }
        }
        .frame(width: Keyboard.size.width * unit, height: Keyboard.size.height * unit, alignment: .topLeading)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged(drag).onEnded { _ in dragAdds = nil })
    }

    /// Chosen keys get a blue outline. Keys that are off turn solid red.
    private func cap(_ key: Key, isSelected: Bool) -> some View {
        let isOff = isSelected && lock.isLocked
        return RoundedRectangle(cornerRadius: 5)
            .fill(isOff ? Self.offColor : isSelected ? Color.accentColor.opacity(0.15) : Color.primary.opacity(0.1))
            .strokeBorder(isSelected && !isOff ? Color.accentColor : Color.clear, lineWidth: 2)
            .overlay {
                VStack(spacing: 2) {
                    if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: 10)) }
                    Text(key.label).font(.system(size: key.symbol == nil && key.label.count == 1 ? 13 : 9))
                }
                .foregroundStyle(isOff ? Color.white : Color.primary)
            }
    }

    private func drag(_ value: DragGesture.Value) {
        let point = CGPoint(x: value.location.x / unit, y: value.location.y / unit)
        guard let key = Keyboard.keys.first(where: { $0.frame.contains(point) }) else { return }
        let adds = dragAdds ?? !lock.selected.contains(key.id)
        dragAdds = adds
        set(key.id, on: adds)
    }

    private func set(_ id: Int, on: Bool) {
        guard lock.selected.contains(id) != on else { return }
        if on { lock.selected.insert(id) } else { lock.selected.remove(id) }
    }
}
