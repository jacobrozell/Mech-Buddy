import XCTest

/// The Force tab's collection screen holds the full catalog, grouped, with search.
final class OnboardingCollectionUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    func testForceCollectionSheetListsSectionsAndSearches() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-reset_state", "-skip_onboarding", "-enable_full_product_surface"]
        app.launch()
        app.tabBars.firstMatch.buttons["Force"].tap()
        let start = el(app, "force.collection.start")
        XCTAssertTrue(start.waitForExistence(timeout: 8))
        start.tap()
        XCTAssertTrue(el(app, "force.collection.sheet").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["A Game of Armored Combat"].waitForExistence(timeout: 5))
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        search.typeText("Dire Wolf")
        XCTAssertTrue(app.staticTexts["Clan Command Star"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["A Game of Armored Combat"].exists)
    }
}
