// Run by build.sh. Stops the build if the blocking rules break.
func expect(_ condition: Bool, _ what: String) {
    if !condition { fatalError("Check failed: \(what)") }
}

var filter = KeyFilter()
filter.blocked = [0, 56]
filter.combo = [56, 60, 53]
expect(!filter.press(0).swallow, "nothing is blocked before locking")
_ = filter.release(0)

filter.start(.locked)
expect(filter.press(0).swallow, "a chosen key is blocked")
expect(filter.press(0, isRepeat: true).swallow, "its repeats are blocked")
expect(!filter.press(1).swallow, "other keys still work")
expect(!filter.release(1).swallow, "other keys are released normally")

// Key 0 is still held, as if a cat is on it.
expect(filter.press(56).outcome == .none, "one combo key does not unlock")
expect(filter.press(60).outcome == .none, "two combo keys do not unlock")
let last = filter.press(53)
expect(last.outcome == .unlocked && filter.mode == .idle, "the full combo unlocks with a cat on another key")
expect(last.swallow, "the last combo key does not reach the app")
expect(filter.press(0, isRepeat: true).swallow, "a key held through unlocking does not start typing")
expect(filter.release(0).swallow && filter.release(56).swallow && filter.release(53).swallow, "blocked presses have blocked releases")
expect(!filter.release(60).swallow && filter.swallowed.isEmpty, "nothing stays blocked afterwards")
expect(!filter.press(0).swallow, "keys work again")
_ = filter.release(0)

// A key pressed before locking must be released normally, or it would stay stuck down.
_ = filter.press(0)
filter.start(.locked)
expect(!filter.release(0).swallow, "a key held while locking is released")

filter.blocksEverything = true
expect(filter.press(999).swallow, "every key includes ones not in the picture")
_ = filter.release(999)

filter.start(.recording)
_ = filter.press(59)
_ = filter.press(2)
expect(filter.release(59).outcome == .none, "recording waits for every key to be let go")
expect(filter.release(2).outcome == .recorded([59, 2]), "recording keeps the whole combo")
print("Checks passed")
