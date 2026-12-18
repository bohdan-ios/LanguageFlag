import CoreGraphics
import Combine
import Foundation

/// All screens share one observation. Only changes cross to the UI thread.
final class CapsLockManager {
    private let readState: () -> Bool?
    private let onChange: (Bool) -> Void
    private var preferenceObserver: AnyCancellable?
    private var monitor: Task<Void, Never>?
    private var showMarker = false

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

    deinit {
        monitor?.cancel()
    }

    /// A session-only modifier can be synthesized. Treat disagreement as unknown.
    private static func systemState() -> Bool? {
        let session = CGEventSource.flagsState(.combinedSessionState).contains(.maskAlphaShift)
        let hardware = CGEventSource.flagsState(.hidSystemState).contains(.maskAlphaShift)
        return session == hardware ? session : nil
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != (monitor != nil) else { return }
        guard enabled else {
            monitor?.cancel()
            monitor = nil
            updateMarker(false)
            return
        }

        // macOS can change the lock after the last shortcut event. Check at
        // low frequency while stable and only speed up during confirmation.
        monitor = Task.detached(priority: .utility) { [weak self, readState] in
            var state = CapsLockState()
            while !Task.isCancelled {
                let wasVisible = state.showMarker
                let change = state.sample(readState(), at: ProcessInfo.processInfo.systemUptime)
                let visible = state.showMarker
                if visible != wasVisible || change != nil {
                    await MainActor.run { [weak self] in
                        guard !Task.isCancelled, let self else { return }
                        self.updateMarker(visible)
                        if let change { self.onChange(change) }
                    }
                }
                let delay: UInt64 = state.isConfirming ? 90_000_000 : 200_000_000
                do { try await Task.sleep(nanoseconds: delay) } catch { return }
            }
        }
    }

    private func updateMarker(_ visible: Bool) {
        guard visible != showMarker else { return }
        showMarker = visible
        NotificationCenter.default.post(name: .capsLockMarkerChanged, object: visible)
    }

    func stateForLayoutChange() -> Bool { showMarker }
}

/// Keep the displayed marker separate from the last announced transition.
/// A brief disagreement hides ⇪ without replaying the indicator animation.
struct CapsLockState {
    private var confirmed: Bool?
    private var pendingSince: TimeInterval?
    private(set) var showMarker = false
    var isConfirming: Bool { pendingSince != nil }

    mutating func sample(_ current: Bool?, at now: TimeInterval) -> Bool? {
        guard let current else {
            pendingSince = nil
            showMarker = false
            return nil
        }
        guard let previous = confirmed, current != previous else {
            confirmed = current
            pendingSince = nil
            showMarker = current
            return nil
        }

        showMarker = false
        guard let since = pendingSince else {
            pendingSince = now
            return nil
        }
        guard now - since >= (current ? 0.25 : 0.08) else { return nil }
        pendingSince = nil
        confirmed = current
        showMarker = current
        return current
    }
}
