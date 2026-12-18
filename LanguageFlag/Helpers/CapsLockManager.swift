import Cocoa
import Combine

final class CapsLockManager {
    private let readState: () -> Bool?
    private let onChange: (Bool) -> Void
    private var confirmed: Bool?
    private var pendingSince: TimeInterval?
    private var enabled = false
    private var preferenceObserver: AnyCancellable?
    private var stateObserver: AnyCancellable?

    convenience init(preferences: UserPreferences = .shared) {
        self.init(readState: Self.systemState, onChange: { enabled in
            NotificationCenter.default.post(name: .capsLockChanged, object: enabled)
        })

        preferenceObserver = preferences.$showCapsLockIndicator
            .removeDuplicates()
            .sink { [weak self] in self?.setEnabled($0) }
    }

    init(readState: @escaping () -> Bool?, onChange: @escaping (Bool) -> Void) {
        self.readState = readState
        self.onChange = onChange
    }

    /// A session-only modifier can be synthesized. Treat disagreement as unknown.
    static func systemState() -> Bool? {
        let session = CGEventSource.flagsState(.combinedSessionState).contains(.maskAlphaShift)
        let hardware = CGEventSource.flagsState(.hidSystemState).contains(.maskAlphaShift)
        return session == hardware ? session : nil
    }

    func setEnabled(_ enabled: Bool) {
        guard self.enabled != enabled else { return }
        self.enabled = enabled
        stateObserver = nil
        pendingSince = nil
        confirmed = enabled ? readState() : nil
        guard enabled else { return }

        // With Caps Lock assigned to input switching, the lock can change
        // after the last flagsChanged event, even without a layout change.
        stateObserver = Timer.publish(every: 0.1, tolerance: 0.015, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.sample(at: ProcessInfo.processInfo.systemUptime)
            }
    }

    /// A layout notification must never consume a pending lock transition.
    func stateForLayoutChange() -> Bool {
        enabled && confirmed == true && pendingSince == nil && readState() == true
    }

    func sample(at now: TimeInterval) {
        guard enabled else { return }
        guard let current = readState() else {
            pendingSince = nil
            return
        }
        // Establish a silent baseline if the initial reading was ambiguous.
        guard let previous = confirmed else {
            confirmed = current
            return
        }
        guard current != previous else {
            pendingSince = nil
            return
        }

        // Ignore short pulses from the layout shortcut. An actual release
        // needs less time to confirm so the marker clears promptly.
        guard let since = pendingSince else {
            pendingSince = now
            return
        }
        guard now - since >= (current ? 0.25 : 0.08) else { return }

        pendingSince = nil
        confirmed = current
        onChange(current)
    }
}
