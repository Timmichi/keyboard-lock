/// Decides which key presses to block. Knows nothing about macOS, so check/main.swift can test it.
struct KeyFilter {
    enum Mode { case idle, locked, recording }
    enum Outcome: Equatable { case none, unlocked, recorded(Set<Int>) }

    private(set) var mode = Mode.idle
    var blocked: Set<Int> = []
    /// Also blocks keys the picture doesn't show, such as a number pad.
    var blocksEverything = false
    var combo: Set<Int> = []

    private var held: Set<Int> = []
    private var mostHeld: Set<Int> = []
    /// Keys whose press was blocked. Their release is blocked too, so no app sees half a press.
    private(set) var swallowed: Set<Int> = []

    mutating func start(_ newMode: Mode) {
        mode = newMode
        held = []
        mostHeld = []
    }

    func blocks(_ code: Int) -> Bool {
        switch mode {
        case .idle: false
        case .recording: true
        case .locked: blocksEverything || blocked.contains(code)
        }
    }

    mutating func press(_ code: Int, isRepeat: Bool = false) -> (swallow: Bool, outcome: Outcome) {
        if isRepeat { return (blocks(code) || swallowed.contains(code), .none) }

        held.insert(code)
        if held.count > mostHeld.count { mostHeld = held }

        // Extra held keys are fine: a cat may still be sitting on some.
        let unlocks = mode == .locked && !combo.isEmpty && combo.isSubset(of: held)
        let swallow = blocks(code) || unlocks
        if swallow { swallowed.insert(code) } else { swallowed.remove(code) }
        if unlocks { mode = .idle }
        return (swallow, unlocks ? .unlocked : .none)
    }

    mutating func release(_ code: Int) -> (swallow: Bool, outcome: Outcome) {
        held.remove(code)
        let swallow = swallowed.remove(code) != nil
        guard mode == .recording, held.isEmpty, !mostHeld.isEmpty else { return (swallow, .none) }
        mode = .idle
        return (swallow, .recorded(mostHeld))
    }
}
