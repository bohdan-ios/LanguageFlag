import XCTest

final class AnimationPreviewUITests: XCTestCase {
    private var app: XCUIApplication!
    private var preferences: XCUIElement { app.windows["LanguageFlag Preferences"] }
    private var effects: XCUIElement { preferences.popUpButtons["animationStylePicker"] }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
        openPreferences()
    }

    override func tearDownWithError() throws {
        app.terminate()
        app = nil
    }

    func testPreferencesWindowOpens() {
        XCTAssertTrue(preferences.buttons["replayIndicator"].isHittable)
        XCTAssertTrue(preferences.descendants(matching: .any)["capsLockToggle"].exists)
    }

    func testNavigateToAppearanceTab() {
        navigateToAppearance()
        XCTAssertTrue(preferences.buttons["replayIndicator"].isHittable)
        XCTAssertTrue(preferences.sliders["display_duration_slider"].isHittable)
    }

    func testAnimationStyleSelection() throws {
        navigateToAppearance()
        let original = try XCTUnwrap(effects.value as? String)
        defer { chooseEffect(original) }
        for effect in ["Fade", "Bounce", "Flip", "Digital Materialize"] {
            chooseEffect(effect)
            XCTAssertEqual(effects.value as? String, effect)
            XCTAssertTrue(preferences.buttons["replayIndicator"].isEnabled)
        }
    }

    func testPreviewStaysInsidePreferences() throws {
        navigateToAppearance()
        let original = try XCTUnwrap(effects.value as? String)
        defer { chooseEffect(original) }
        chooseEffect(original == "Bounce" ? "Fade" : "Bounce")
        preferences.buttons["replayIndicator"].click()
        XCTAssertFalse(app.windows["LanguageIndicatorWindow"].waitForExistence(timeout: 0.6))
        XCTAssertTrue(preferences.isHittable)
    }

    func testWindowSizeAndPosition() {
        let control = preferences.descendants(matching: .any)["indicatorSize"]
        XCTAssertTrue(control.waitForExistence(timeout: 2))
        for name in ["Small", "Medium", "Large", "Extra Large"] {
            XCTAssertTrue(control.descendants(matching: .any)[name].isHittable)
        }
        for position in ["Top Left", "Center", "Bottom Right"] {
            XCTAssertTrue(preferences.descendants(matching: .any)["position_\(position)"].isHittable)
        }
    }

    func testOpacitySlider() {
        navigateToAppearance()
        checkSlider("opacity")
    }

    func testAnimationDurationSlider() {
        navigateToAppearance()
        checkSlider("animation_duration")
    }

    func testDisplayDurationSlider() {
        navigateToAppearance()
        checkSlider("display_duration")
    }

    func testClosePreferencesWindow() {
        preferences.buttons[XCUIIdentifierCloseWindow].click()
        XCTAssertFalse(preferences.exists)
    }

    func testPreferencesPersistence() throws {
        navigateToAppearance()
        let original = try XCTUnwrap(effects.value as? String)
        let next = original == "Bounce" ? "Flip" : "Bounce"
        chooseEffect(next)
        preferences.buttons[XCUIIdentifierCloseWindow].click()
        openPreferences()
        navigateToAppearance()
        XCTAssertEqual(effects.value as? String, next)
        chooseEffect(original)
    }

    func testAnimationPreviewPerformance() {
        navigateToAppearance()
        let replay = preferences.buttons["replayIndicator"]
        measure { replay.click() }
        XCTAssertTrue(replay.isEnabled)
    }

    private func openPreferences() {
        let statusItem = app.statusItems.firstMatch
        XCTAssertTrue(statusItem.waitForExistence(timeout: 5))
        statusItem.click()
        let item = app.menuItems["Preferences..."]
        XCTAssertTrue(item.waitForExistence(timeout: 3))
        item.click()
        XCTAssertTrue(preferences.waitForExistence(timeout: 5))
    }

    private func navigateToAppearance() {
        preferences.descendants(matching: .any)["Appearance"].click()
        XCTAssertTrue(effects.waitForExistence(timeout: 2))
    }

    private func chooseEffect(_ name: String) {
        effects.click()
        let item = app.menuItems[name]
        XCTAssertTrue(item.waitForExistence(timeout: 2))
        item.click()
    }

    private func checkSlider(_ id: String) {
        let slider = preferences.sliders[id + "_slider"]
        XCTAssertTrue(slider.waitForExistence(timeout: 2))
        let value = preferences.staticTexts[id + "_value"]
        let before = value.value as? String
        let start = slider.normalizedSliderPosition
        slider.adjust(toNormalizedSliderPosition: start > 0.5 ? 0.2 : 0.8)
        XCTAssertNotEqual(before, value.value as? String)
        slider.adjust(toNormalizedSliderPosition: start)
    }
}
