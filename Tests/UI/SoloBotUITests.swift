import XCTest

/// Solo bot [HOUSE] (next-phase plan § 3): Side B is the bot. Its 'Mech gets a written move order with one-tap Done,
/// and its shot opens on the bot's target with the app rolling.
final class SoloBotUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testBotSideGetsOrdersAndTheAppRollsItsShot() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-reset_state", "-skip_onboarding", "-enable_full_product_surface"]
        app.launch()
        let tabs = app.tabBars.firstMatch
        XCTAssertTrue(tabs.waitForExistence(timeout: 20))
        tabs.buttons["Play"].tap()
        tap(app.buttons["as.play.new"])

        XCTAssertTrue(element(app, "as.play.setup.sides").waitForExistence(timeout: 5))
        let bot = app.switches["as.play.setup.side.B.bot"]
        if !bot.waitForExistence(timeout: 5) || !bot.isHittable { app.swipeUp() }
        bot.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        XCTAssertEqual(bot.value as? String, "1")
        XCTAssertFalse(element(app, "as.play.setup.side.B.player.1").exists, "A bot side has no player name")
        XCTAssertFalse(app.switches["as.play.setup.side.A.bot"].isEnabled, "The last human side can't become a bot")
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.size").waitForExistence(timeout: 5))
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.forces").waitForExistence(timeout: 5))
        addCard(app, side: "A", card: "locust-lct-7v", search: "Locust")
        tap(app.buttons["as.play.setup.forces.side.B"])
        addCard(app, side: "B", card: "wasp-wsp-5a", search: "Wasp")
        for step in ["as.play.setup.map", "as.play.setup.rules"] {
            tap(app.buttons["as.play.setup.continue"])
            XCTAssertTrue(element(app, step).waitForExistence(timeout: 5))
        }
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.review").waitForExistence(timeout: 5))
        tap(app.buttons["as.play.setup.start"])
        XCTAssertTrue(element(app, "as.ridge.tablePrep").waitForExistence(timeout: 10))

        // Human moves stand still; stop at the bot's order.
        let order = element(app, "as.battle.bot.order")
        XCTAssertTrue(drive(app, until: order), "The bot's move order never appeared")
        snap(app, "bot-move-order")
        tap(app.buttons["as.battle.bot.move.done"])

        let shoot = app.buttons.matching(NSPredicate(format: "label == 'Shoot with Wasp WSP-5A'")).firstMatch
        XCTAssertTrue(drive(app, until: shoot), "The bot's Shoot button never appeared")
        if !shoot.isHittable { app.swipeUp() }
        shoot.tap()
        XCTAssertTrue(element(app, "as.sator.bot.note").waitForExistence(timeout: 5), "Shot didn't open on the bot's pick")
        XCTAssertTrue(app.buttons["as.sator.autoRoll"].exists, "The app should roll for the bot")
        snap(app, "bot-shot")
    }

    @MainActor
    private func snap(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Advances the battle until `target` shows. Human 'Mechs stand still.
    @MainActor
    private func drive(_ app: XCUIApplication, until target: XCUIElement) -> Bool {
        for _ in 0..<40 {
            if target.waitForExistence(timeout: 1) { return true }
            for id in ["as.ridge.tableReady", "as.initiative.agree", "as.battle.move.standstill", "as.battle.primary"] {
                let button = element(app, id)
                if button.exists {
                    if !button.isHittable { app.swipeUp() }
                    if button.isHittable { button.tap(); break }
                }
            }
            let sideA = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Side A moves first'")).firstMatch
            if sideA.exists, sideA.isHittable { sideA.tap() }
        }
        return target.exists
    }

    @MainActor
    private func addCard(_ app: XCUIApplication, side: String, card: String, search: String) {
        tap(app.buttons["as.play.setup.forces.add.\(side)"])
        let field = app.textFields["as.play.setup.unitPicker.search"]
        tap(field)
        field.typeText(search)
        let row = app.buttons["as.play.setup.unitPicker.card.\(card)"]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Card \(card) missing")
        var tries = 0
        while !row.isHittable && tries < 6 {
            app.swipeUp()
            tries += 1
        }
        row.tap()
        tap(app.buttons["as.play.setup.unitPicker.done"])
    }

    @MainActor
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    @MainActor
    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 5), "Missing \(element)", file: file, line: line)
        element.tap()
    }
}
