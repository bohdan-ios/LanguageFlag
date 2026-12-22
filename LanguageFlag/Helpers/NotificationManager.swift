import Foundation
import Carbon

class NotificationManager {

    private let capsLockManager: CapsLockManager
    private var lastLayoutID: String?

    // MARK: - Init
    init(capsLockManager: CapsLockManager) {
        self.capsLockManager = capsLockManager
        // An initial repeat of the active layout is not a switch.
        lastLayoutID = TISCopyCurrentKeyboardInputSource().takeRetainedValue().id
        setupObservers()
    }
}

// MARK: - Private
extension NotificationManager {

    /// Sets up all required notifications.
    private func setupObservers() {
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleInputSourceChange),
            name: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
    }

    /// Handles input source changes.
    @objc
    private func handleInputSourceChange() {
        let currentLayout = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        // macOS can post several notifications for one input source change.
        // Do not replay the sound and indicator on every display for duplicates.
        let id = currentLayout.id
        guard id.isEmpty || id != lastLayoutID else { return }
        lastLayoutID = id
        let isCapsLockOn = capsLockManager.stateForLayoutChange()
        let model = KeyboardLayoutNotification(keyboardLayout: currentLayout.name,
                                               keyboardLayoutID: id,
                                               isCapsLockEnabled: isCapsLockOn,
                                               iconRef: currentLayout.iconRef)
        NotificationCenter.default.post(name: .keyboardLayoutChanged, object: model)
    }
}
