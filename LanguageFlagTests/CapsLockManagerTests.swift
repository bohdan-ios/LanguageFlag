import Foundation
import Testing
@testable import LanguageFlag

@Suite("Caps Lock during input source changes")
struct CapsLockManagerTests {
    @Test("A hold without any modifier event announces both transitions exactly once")
    func heldKey() {
        var state = CapsLockState()
        #expect(state.sample(false, at: 0) == nil)
        #expect(state.sample(true, at: 0.1) == nil)
        #expect(state.sample(true, at: 0.3) == nil)
        #expect(!state.showMarker)
        #expect(state.sample(true, at: 0.4) == true)
        #expect(state.sample(true, at: 0.5) == nil)
        #expect(state.showMarker)
        #expect(state.sample(false, at: 0.6) == nil)
        #expect(!state.showMarker)
        #expect(state.sample(false, at: 0.7) == false)
        #expect(state.sample(false, at: 0.8) == nil)
    }

    @Test("A short input switch pulse produces no Caps Lock popup")
    func temporaryPulse() {
        var state = CapsLockState()
        #expect(state.sample(false, at: 0) == nil)
        #expect(state.sample(true, at: 0.1) == nil)
        #expect(state.sample(true, at: 0.28) == nil)
        #expect(state.sample(false, at: 0.30) == nil)
        #expect(state.sample(false, at: 0.5) == nil)
        #expect(!state.showMarker)
        #expect(!state.isConfirming)
    }

    @Test("Disagreement restarts confirmation and hides any unverified marker")
    func disagreement() {
        var state = CapsLockState()
        #expect(state.sample(false, at: 0) == nil)
        #expect(state.sample(true, at: 0.1) == nil)
        #expect(state.sample(nil, at: 0.2) == nil)
        #expect(state.sample(true, at: 0.4) == nil)
        #expect(!state.showMarker)
        #expect(state.sample(true, at: 0.7) == true)
        #expect(state.sample(nil, at: 0.8) == nil)
        #expect(!state.showMarker)
        #expect(state.sample(true, at: 1) == nil)
        #expect(state.showMarker)
    }

    @Test("An ambiguous startup establishes a silent baseline and can detect release")
    func unknownInitialState() {
        var state = CapsLockState()
        #expect(state.sample(nil, at: 0) == nil)
        #expect(state.sample(true, at: 0.1) == nil)
        #expect(state.showMarker)
        #expect(state.sample(false, at: 0.6) == nil)
        #expect(!state.showMarker)
        #expect(state.sample(false, at: 0.7) == false)
    }

    private final class Input: @unchecked Sendable {
        private let lock = NSLock()
        private var active = false
        private var count = 0
        private var onMain = false
        var reads: Int { lock.withLock { count } }
        var readOnMain: Bool { lock.withLock { onMain } }
        func set(_ value: Bool) { lock.withLock { active = value } }
        func read() -> Bool? {
            lock.withLock {
                count += 1
                onMain = onMain || Thread.isMainThread
                return active
            }
        }
    }

    @Test("Layouts use a shared snapshot without polling or losing a delayed transition")
    @MainActor
    func monitoring() async throws {
        let input = Input()
        var changes: [Bool] = []
        let manager = CapsLockManager(readState: input.read, onChange: {
            #expect(Thread.isMainThread)
            changes.append($0)
        })
        manager.setEnabled(false)
        #expect(!manager.stateForLayoutChange())
        #expect(input.reads == 0)
        manager.setEnabled(true)
        for _ in 0..<20 {
            if input.reads > 0 { break }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        #expect(input.reads > 0)
        input.set(true)
        for _ in 0..<30 {
            if manager.stateForLayoutChange() { break }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        #expect(manager.stateForLayoutChange())
        #expect(changes == [true])
        let before = input.reads
        for _ in 0..<500 { _ = manager.stateForLayoutChange() }
        #expect(input.reads - before <= 1)
        #expect(!input.readOnMain)
        manager.setEnabled(false)
        #expect(!manager.stateForLayoutChange())
        input.set(false)
        let end = input.reads
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(input.reads == end)
        #expect(changes == [true])
    }
}
