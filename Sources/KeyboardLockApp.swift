import SwiftUI

@main
struct KeyboardLockApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @StateObject private var lock = KeyboardLock.shared

    var body: some Scene {
        MenuBarExtra("Keyboard Lock", systemImage: lock.isLocked ? "lock.fill" : "keyboard") {
            PanelView(lock: lock)
        }
        .menuBarExtraStyle(.window)
    }
}

/// Opening the app shows a window, because the notch hides menu bar icons when there are too many.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private lazy var window: NSWindow = {
        let window = NSWindow(contentViewController: NSHostingController(rootView: PanelView(lock: .shared)))
        window.title = "Keyboard Lock"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    func applicationDidFinishLaunching(_ notification: Notification) { showWindow() }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { false }

    private func showWindow() {
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless() // macOS can refuse to activate the app, which would leave the window behind others
        NSApp.activate(ignoringOtherApps: true)
    }
}
