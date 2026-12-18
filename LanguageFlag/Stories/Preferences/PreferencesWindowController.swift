import Cocoa
import SwiftUI

final class PreferencesWindowController: NSWindowController, NSWindowDelegate {
    private var hasSavedFrame = false

    convenience init(soundManager: SoundManager) {
        let hosting = NSHostingController(rootView: PreferencesView(soundManager: soundManager))
        let window = NSWindow(contentViewController: hosting)
        window.title = "LanguageFlag Preferences"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.contentMinSize = PreferencesView.minimumSize
        window.setContentSize(PreferencesView.defaultSize)

        self.init(window: window)
        window.delegate = self
        let frameName = "LanguageFlag.Preferences"
        hasSavedFrame = window.setFrameUsingName(frameName)
        window.setFrameAutosaveName(frameName)
    }

    func show() {
        guard let window else { return }
        NSApp.setActivationPolicy(.regular)

        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        if !window.isVisible, let screen, !hasSavedFrame || screen != window.screen {
            let area = screen.visibleFrame
            let size = window.frame.size
            let frame = NSRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2,
                               width: size.width, height: size.height)
            window.setFrame(window.constrainFrameRect(frame, to: screen), display: false)
        }
        hasSavedFrame = true
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        if !UserPreferences.shared.showDockIndicator {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}
