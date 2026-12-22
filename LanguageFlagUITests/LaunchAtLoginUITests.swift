import XCTest

final class LaunchAtLoginUITests: XCTestCase {

    func testLaunchAtLoginIsInGeneralPreferences() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
        defer { app.terminate() }

        let statusItem = app.statusItems.firstMatch
        XCTAssertTrue(statusItem.waitForExistence(timeout: 5))
        statusItem.click()

        let preferences = app.menuItems["Preferences..."]
        XCTAssertTrue(preferences.waitForExistence(timeout: 3))
        XCTAssertFalse(app.menuItems["Launch at login"].exists)
        XCTAssertTrue(app.menuItems["Quit LanguageFlag"].exists)
        preferences.click()

        let general = app.descendants(matching: .any)["General"]
        if general.waitForExistence(timeout: 3) { general.click() }
        let toggle = app.descendants(matching: .any)["launchAtLoginToggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertTrue(toggle.isEnabled)
    }
}
