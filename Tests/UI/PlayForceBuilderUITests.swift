import XCTest

/// Build a force outside a game: name, a typed 350 PV budget, one unit, save. The row shows the budget.
final class PlayForceBuilderUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testBuildACustomPointForce() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-reset_state", "-skip_onboarding"]
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20))
        app.tabBars.firstMatch.buttons["Play"].tap()
        let saved = app.buttons["as.play.savedForces"]
        var tries = 0
        while !saved.isHittable && tries < 8 { app.swipeUp(); tries += 1 }
        tap(saved)
        tap(app.buttons["as.play.forces.saved.build"])

        let name = app.textFields["as.play.forces.builder.name"]
        tap(name)
        name.typeText("Quick 50")
        tap(app.buttons["as.play.forces.builder.budget.500"])
        let budget = app.textFields["as.play.forces.builder.budget"]
        tap(budget)
        budget.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "350")
        tap(app.buttons["as.play.forces.builder.budget.done"])
        tap(app.buttons["as.play.setup.forces.add.A"])
        let search = app.textFields["as.play.setup.unitPicker.search"]
        tap(search)
        search.typeText("Locust")
        tap(app.buttons["as.play.setup.unitPicker.card.locust-lct-7v"])
        tap(app.buttons["as.play.setup.unitPicker.done"])
        tap(app.buttons["as.play.forces.builder.save"])

        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH 'as.play.forces.saved.row.'")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let detail = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'of 350 PV'")).firstMatch
        XCTAssertTrue(detail.waitForExistence(timeout: 5), "Budget missing from the saved row")
    }

    @MainActor
    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 5), "Missing \(element)", file: file, line: line)
        element.tap()
    }
}
