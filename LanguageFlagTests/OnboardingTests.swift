import XCTest
@testable import LanguageFlag

final class OnboardingTests: XCTestCase {
    func testOnlyFirstLaunchShowsWelcome() {
        XCTAssertTrue(OnboardingState.shouldShow(in: [:]))
        XCTAssertFalse(OnboardingState.shouldShow(in: ["hasShownWelcome": true]))
        XCTAssertFalse(OnboardingState.shouldShow(in: ["NSQuitAlwaysKeepsWindows": false]))
    }

    func testShowOnboardingOverridesFirstLaunchCheckForThisRunOnly() {
        let stored = ["hasShownWelcome": true, "NSQuitAlwaysKeepsWindows": false]
        let arguments = ["LanguageFlag", "-showOnboarding"]
        XCTAssertTrue(OnboardingState.shouldShow(in: stored, arguments: arguments))
        XCTAssertTrue(OnboardingState.shouldShow(in: ["NSQuitAlwaysKeepsWindows": false], arguments: arguments))
        XCTAssertFalse(OnboardingState.shouldShow(in: stored, arguments: ["LanguageFlag"]))
    }

    func testSingleLayoutCanBeAddedWithoutReportingASwitch() {
        var state = OnboardingState(sourceID: "us", name: "ABC", hasMultipleLayouts: false)
        XCTAssertEqual(state.step, .addLayout)
        state.hasMultipleLayouts = true
        XCTAssertEqual(state.step, .trySwitch)
        state.hasMultipleLayouts = false
        XCTAssertEqual(state.step, .addLayout)
    }

    func testDuplicatesDoNotCountAndTheFlagStaysCurrent() {
        var state = OnboardingState(sourceID: "us", name: "ABC", hasMultipleLayouts: true)
        state.select(sourceID: "us", name: "English")
        state.select(sourceID: "", name: "")
        XCTAssertEqual(state.step, .trySwitch)
        state.select(sourceID: "ua", name: "Ukrainian")
        XCTAssertEqual(state.step, .success)
        XCTAssertEqual(state.name, "Ukrainian")
        state.select(sourceID: "us", name: "ABC")
        XCTAssertEqual(state.step, .success)
        XCTAssertEqual(state.sourceID, "us")
    }

    func testTwoLayoutsWithTheSameLabel() {
        var state = OnboardingState(sourceID: "one", name: "English", hasMultipleLayouts: true)
        state.select(sourceID: "two", name: "English")
        XCTAssertEqual(state.step, .success)
    }

    func testMissingIdentifierUsesName() {
        var state = OnboardingState(sourceID: "", name: "ABC", hasMultipleLayouts: true)
        state.select(sourceID: "", name: "ABC")
        XCTAssertEqual(state.step, .trySwitch)
        state.select(sourceID: "", name: "Spanish")
        XCTAssertEqual(state.step, .success)
    }
}
