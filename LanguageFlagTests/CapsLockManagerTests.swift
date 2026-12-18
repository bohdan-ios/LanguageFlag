import Testing
@testable import LanguageFlag

@Suite("Caps Lock during input source changes")
@MainActor
struct CapsLockManagerTests {
    private final class Session {
        var state: Bool? = false
        var reads = 0
        var changes: [Bool] = []

        func makeManager(optedIn: Bool = true) -> CapsLockManager {
            let manager = CapsLockManager(readState: {
                self.reads += 1
                return self.state
            }, onChange: { self.changes.append($0) })
            manager.setEnabled(optedIn)
            return manager
        }
    }

    @Test("Opt-out never reads flags or schedules an indicator")
    func disabled() {
        let session = Session()
        let manager = session.makeManager(optedIn: false)
        session.state = true
        manager.sample(at: 0)
        #expect(!manager.stateForLayoutChange())
        #expect(session.reads == 0)
        #expect(session.changes.isEmpty)
    }

    @Test("Disabling cancels the pending transition and re-enabling takes a fresh baseline")
    func cancelPress() {
        let session = Session()
        let manager = session.makeManager()
        session.state = true
        manager.sample(at: 0)
        manager.setEnabled(false)
        manager.sample(at: 0.4)
        #expect(!manager.stateForLayoutChange())
        #expect(session.reads == 2)
        manager.setEnabled(true)
        manager.sample(at: 1)
        #expect(manager.stateForLayoutChange())
        #expect(session.changes.isEmpty)
    }

    @Test("Holding Caps Lock without a modifier event announces both transitions exactly once",
          arguments: [true, false])
    func heldKey(layoutSwitch: Bool) {
        let session = Session()
        let manager = session.makeManager()
        if layoutSwitch { #expect(!manager.stateForLayoutChange()) }
        manager.sample(at: 0)
        session.state = true
        manager.sample(at: 0.1)
        if layoutSwitch { #expect(!manager.stateForLayoutChange()) }
        manager.sample(at: 0.3)
        #expect(session.changes.isEmpty)
        manager.sample(at: 0.4)
        manager.sample(at: 0.5)
        #expect(session.changes == [true])
        #expect(manager.stateForLayoutChange())

        session.state = false
        if layoutSwitch { #expect(!manager.stateForLayoutChange()) }
        manager.sample(at: 0.6)
        if layoutSwitch { #expect(!manager.stateForLayoutChange()) }
        manager.sample(at: 0.7)
        manager.sample(at: 0.8)
        #expect(session.changes == [true, false])
        #expect(!manager.stateForLayoutChange())
    }

    @Test("The main run loop detects a held key without input events and stops after opt-out")
    func monitoring() async throws {
        let session = Session()
        let manager = session.makeManager()
        session.state = true
        for _ in 0..<20 {
            if !session.changes.isEmpty { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        #expect(session.changes == [true])
        manager.setEnabled(false)
        let reads = session.reads
        session.state = false
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(session.reads == reads)
        #expect(session.changes == [true])
    }

    @Test("A short shortcut pulse never produces a Caps Lock popup in either event order",
          arguments: [true, false])
    func temporaryPulse(layoutFirst: Bool) {
        let session = Session()
        let manager = session.makeManager()
        session.state = true
        if layoutFirst { #expect(!manager.stateForLayoutChange()) }
        manager.sample(at: 0)
        if !layoutFirst { #expect(!manager.stateForLayoutChange()) }
        manager.sample(at: 0.18)
        session.state = false
        manager.sample(at: 0.2)
        manager.sample(at: 0.5)
        #expect(session.changes.isEmpty)
        #expect(!manager.stateForLayoutChange())
    }

    @Test("Hardware and session disagreement restarts the confirmation interval")
    func disagreement() {
        let session = Session()
        let manager = session.makeManager()
        session.state = true
        manager.sample(at: 0)
        session.state = nil
        manager.sample(at: 0.2)
        session.state = true
        manager.sample(at: 0.3)
        #expect(session.changes.isEmpty)
        #expect(!manager.stateForLayoutChange())
        manager.sample(at: 0.6)
        #expect(session.changes == [true])
    }

    @Test("An ambiguous startup establishes a silent baseline and can still detect a release")
    func unknownInitialState() {
        let session = Session()
        session.state = nil
        let manager = session.makeManager()
        manager.sample(at: 0)
        session.state = true
        manager.sample(at: 0.1)
        manager.sample(at: 0.5)
        #expect(manager.stateForLayoutChange())
        #expect(session.changes.isEmpty)
        session.state = false
        manager.sample(at: 0.6)
        manager.sample(at: 0.7)
        #expect(session.changes == [false])
    }

    @Test("Rapid switches never reuse an old on state while release is pending")
    func releaseDuringSwitch() {
        let session = Session()
        session.state = true
        let manager = session.makeManager()
        session.state = false
        manager.sample(at: 0)
        #expect(!manager.stateForLayoutChange())
        session.state = true
        #expect(!manager.stateForLayoutChange())
        manager.sample(at: 0.1)
        #expect(session.changes.isEmpty)
        #expect(manager.stateForLayoutChange())
    }
}
