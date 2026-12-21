import AppKit
import SwiftUI

final class OnboardingWindowController: NSWindowController, NSWindowDelegate {

    var onClose: (() -> Void)?

    convenience init(openPreferences: @escaping () -> Void) {
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: true
        )
        self.init(window: window)
        window.title = "Welcome to LanguageFlag"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.delegate = self

        let view = OnboardingView(openPreferences: openPreferences) { [weak self] in self?.close() }
        let hosting = NSHostingController(rootView: view)
        window.contentViewController = hosting
        window.setContentSize(hosting.view.fittingSize)
        window.center()
    }

    func present() {
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }
}
