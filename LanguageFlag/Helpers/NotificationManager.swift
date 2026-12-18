import Foundation
import Carbon
import Combine

class NotificationManager {

    private let capsLockManager: CapsLockManager

    // MARK: - Init
    init(capsLockManager: CapsLockManager) {
        self.capsLockManager = capsLockManager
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
        let isCapsLockOn = capsLockManager.stateForLayoutChange()
        let model = KeyboardLayoutNotification(keyboardLayout: currentLayout.name,
                                               keyboardLayoutID: currentLayout.id,
                                               isCapsLockEnabled: isCapsLockOn,
                                               iconRef: currentLayout.iconRef)
        NotificationCenter.default.post(name: .keyboardLayoutChanged, object: model)
    }
}
