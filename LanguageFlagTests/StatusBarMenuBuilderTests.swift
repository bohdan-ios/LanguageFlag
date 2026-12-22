import AppKit
import Testing
@testable import LanguageFlag

@Suite("Menu bar")
@MainActor
struct StatusBarMenuBuilderTests {

    typealias Layout = StatusBarMenuBuilder.Layout

    @Test("Two sources with the same name have distinct labels, selection and action IDs")
    func sameName() throws {
        let menu = NSMenu()
        let target = NSObject()
        let flag = NSImage(size: NSSize(width: 18, height: 18))
        let layouts = [
            Layout(id: "vendor.B", name: "English", image: nil),
            Layout(id: "vendor.A", name: "English", image: flag)
        ]
        StatusBarMenuBuilder().update(menu, target: target, layouts: layouts, currentID: "vendor.B", paused: false)
        let first = try #require(menu.item(at: 0))
        let second = try #require(menu.item(at: 1))
        #expect(first.title != second.title)
        #expect(first.representedObject as? String == "vendor.A")
        #expect(second.representedObject as? String == "vendor.B")
        #expect(first.state == .off)
        #expect(second.state == .on)
        #expect(first.image != nil)
        #expect(second.image != nil)
        #expect(second.action == #selector(StatusBarManager.switchToLayout(_:)))
    }

    @Test("Reopening reflects the active source and pause state without duplicating items")
    func refresh() {
        let builder = StatusBarMenuBuilder()
        let menu = NSMenu()
        let target = NSObject()
        let layouts = [
            Layout(id: "one.ABC", name: "ABC", image: nil),
            Layout(id: "two.ABC", name: "ABC", image: nil)
        ]
        builder.update(menu, target: target, layouts: layouts, currentID: "one.ABC", paused: false)
        #expect(menu.item(at: 0)?.title != menu.item(at: 1)?.title)
        #expect(menu.item(withTitle: "Pause Indicator for 1 Hour") != nil)
        let count = menu.numberOfItems
        builder.update(menu, target: target, layouts: layouts, currentID: "two.ABC", paused: true)
        #expect(menu.numberOfItems == count)
        #expect(menu.item(at: 0)?.state == .off)
        #expect(menu.item(at: 1)?.state == .on)
        #expect(menu.item(withTitle: "Resume Indicator") != nil)
        #expect(menu.item(withTitle: "Launch at login") == nil)
        #expect(menu.item(withTitle: "Preferences...")?.keyEquivalent == ",")
        #expect(menu.item(withTitle: "Quit LanguageFlag")?.keyEquivalent == "q")
        #if DIRECT_DISTRIBUTION
        let updates = menu.items.filter { $0.title == "Check for Updates…" }
        #expect(updates.count == 1)
        #expect(updates.first?.target != nil)
        #expect(updates.first?.action == NSSelectorFromString("checkForUpdates:"))
        #else
        #expect(menu.item(withTitle: "Check for Updates…") == nil)
        #endif
    }

    @Test("The pause expires after one hour or can be cancelled early")
    func pause() {
        var pause = IndicatorPause()
        let now = Date(timeIntervalSince1970: 10)
        #expect(!pause.isActive(at: now))
        pause.toggle(at: now)
        #expect(pause.isActive(at: now.addingTimeInterval(3599)))
        #expect(!pause.isActive(at: now.addingTimeInterval(3600)))
        pause.toggle(at: now.addingTimeInterval(3601))
        #expect(pause.isActive(at: now.addingTimeInterval(3602)))
        pause.toggle(at: now.addingTimeInterval(3603))
        #expect(!pause.isActive(at: now.addingTimeInterval(3604)))
    }
}
