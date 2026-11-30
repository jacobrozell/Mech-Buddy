import XCTest

/// PM10: `performAccessibilityAudit` on the Play-mode and new screens (iOS 17+), in the default text size, in dark
/// mode, at the largest accessibility text size (portrait and landscape).
///
/// Issue filter, in one place (`isKnownFalsePositive`). Every entry says why. Anything not listed fails the test:
///  - `.dynamicType` on the board canvas: the canvas is a drawing in inches, not text. Its pieces have labels and
///    VoiceOver actions, and the list editor ("Pieces") is the text-size-friendly twin.
///  - `.elementDetection` / `.hitRegion` / `.sufficientElementDescription` on the board canvas and the sheet
///    handles inside it: same reason; the canvas is one accessibility container whose children are the pieces.
///  - `.contrast` on `as.board.canvas`: terrain colours are a map legend, each piece also carries a text label.
///  - `.textClipped` on an element whose frame is the system's navigation or tab bar: the system truncates titles.
///
/// The audit runs through `PM10_AUDIT_STRICT=0` as a report-only mode: set it to collect and attach every issue without
/// failing, which is how new screens are triaged.
final class AccessibilityAuditUITests: XCTestCase {
    private let largest = "UICTContentSizeCategoryAccessibilityXXXL"

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Issue filter

    private var strict: Bool { ProcessInfo.processInfo.environment["PM10_AUDIT_STRICT"] != "0" }

    private func isKnownFalsePositive(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        let id = issue.element?.identifier ?? ""
        let onCanvas = id.hasPrefix("as.board.canvas") || id.hasPrefix("as.board.handle") || id.hasPrefix("as.board.piece")
        switch issue.auditType {
        case .dynamicType, .elementDetection, .hitRegion, .sufficientElementDescription, .contrast:
            return onCanvas
        default:
            return false
        }
    }

    @MainActor
    private func audit(_ app: XCUIApplication, _ name: String) {
        var found: [String] = []
        do {
            try app.performAccessibilityAudit(for: .all) { [self] issue in
                if isKnownFalsePositive(issue) { return true }
                let el = issue.element
                found.append("[\(issue.auditType.rawValue)] \(issue.compactDescription) | id=\(el?.identifier ?? "-") label=\(el?.label ?? "-") frame=\(el?.frame ?? .zero)")
                return true
            }
        } catch {
            found.append("audit threw: \(error)")
        }
        let attachment = XCTAttachment(string: "\(name): \(found.count) issue(s)\n" + found.joined(separator: "\n"))
        attachment.lifetime = .keepAlways
        attachment.name = "audit-\(name)"
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["PM10_AUDIT_DIR"] {
            let line = "== \(name): \(found.count)\n" + found.joined(separator: "\n") + "\n"
            let url = URL(fileURLWithPath: dir).appendingPathComponent("audit.txt")
            if let data = line.data(using: .utf8) {
                if let handle = try? FileHandle(forWritingTo: url) {
                    handle.seekToEndOfFile(); handle.write(data); try? handle.close()
                } else {
                    try? data.write(to: url)
                }
            }
        }
        if strict, !found.isEmpty {
            XCTFail("\(name): \(found.count) accessibility issue(s)\n" + found.joined(separator: "\n"))
        }
    }

    // MARK: Launch

    @MainActor
    private func launch(extra: [String] = [], reset: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-skip_onboarding", "-enable_full_product_surface"] + (reset ? ["-reset_state"] : []) + extra
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 20))
        return app
    }

    private var largestText: [String] { ["-UIPreferredContentSizeCategoryName", largest] }
    private var dark: [String] { ["-AppleInterfaceStyle", "Dark"] }

    // MARK: Play setup (steps 1 to 6)

    @MainActor
    func testSetupStepsDefault() throws { try auditSetupSteps(launch(), tag: "default") }

    @MainActor
    func testSetupStepsDark() throws { try auditSetupSteps(launch(extra: dark), tag: "dark") }

    @MainActor
    func testSetupStepsLargestTextPortrait() throws { try auditSetupSteps(launch(extra: largestText), tag: "ax5-portrait") }

    /// The known problem: in landscape at the largest text the chrome (nav bar, step strip, Continue dock) left about
    /// one line of content. The content area must stay at least a quarter of the screen.
    @MainActor
    func testSetupStepsLargestTextLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launch(extra: largestText)
        try auditSetupSteps(app, tag: "ax5-landscape")
    }

    @MainActor
    private func auditSetupSteps(_ app: XCUIApplication, tag: String) throws {
        app.tabBars.firstMatch.buttons["Play"].tap()
        tap(app.buttons["as.play.new"])
        audit(app, "play-home-\(tag)")
        XCTAssertTrue(element(app, "as.play.setup.sides").waitForExistence(timeout: 10))
        assertContentRoom(app, tag: tag, step: "sides")
        audit(app, "setup-1-sides-\(tag)")
        tap(app.buttons["as.play.setup.preset.1v1v1v1"].exists ? app.buttons["as.play.setup.preset.1v1v1v1"] : app.buttons["as.play.setup.preset.1v1"])
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.size").waitForExistence(timeout: 10))
        audit(app, "setup-2-size-\(tag)")
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.forces").waitForExistence(timeout: 10))
        audit(app, "setup-3-forces-empty-\(tag)")
        for (index, letter) in ["A", "B", "C", "D"].enumerated() {
            if index > 0 { tap(app.buttons["as.play.setup.forces.side.\(letter)"]) }
            addCard(app, side: letter, card: "locust-lct-7v", search: "Locust", auditName: index == 0 ? "setup-3-unit-picker-\(tag)" : nil)
        }
        audit(app, "setup-3-forces-\(tag)")
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.map").waitForExistence(timeout: 10))
        audit(app, "setup-4-map-\(tag)")
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.rules").waitForExistence(timeout: 10))
        audit(app, "setup-5-rules-\(tag)")
        let dice = app.segmentedControls["as.play.setup.dice"].buttons["Let the app roll"]
        scrollUntilHittable(app, dice)
        dice.tap()
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.review").waitForExistence(timeout: 10))
        audit(app, "setup-6-review-\(tag)")
    }

    /// The scroll view must keep room for content: the step strip, nav bar and dock may not eat the screen.
    @MainActor
    private func assertContentRoom(_ app: XCUIApplication, tag: String, step: String) {
        let window = app.windows.firstMatch.frame
        let content = app.scrollViews.firstMatch.frame
        XCTAssertGreaterThanOrEqual(content.height, window.height * 0.25, "\(tag) \(step): content area is only \(content.height) pt of \(window.height)")
    }

    // MARK: Battle, 4 sides with objectives and score step

    @MainActor
    func testBattleFourSidesObjectivesAndScore() throws {
        let app = launch()
        app.tabBars.firstMatch.buttons["Play"].tap()
        tap(app.buttons["as.play.new"])
        tap(app.buttons["as.play.setup.preset.1v1v1v1"])
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.forces").waitForExistence(timeout: 12))
        for (index, letter) in ["A", "B", "C", "D"].enumerated() {
            if index > 0 { tap(app.buttons["as.play.setup.forces.side.\(letter)"]) }
            addCard(app, side: letter, card: "locust-lct-7v", search: "Locust")
        }
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.rules").waitForExistence(timeout: 12))
        scrollUntilHittable(app, app.buttons["as.play.setup.objective.controlTheField"])
        tap(app.buttons["as.play.setup.objective.controlTheField"])
        let dice = app.segmentedControls["as.play.setup.dice"].buttons["Let the app roll"]
        scrollUntilHittable(app, dice)
        dice.tap()
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.start"])
        XCTAssertTrue(element(app, "as.ridge.tablePrep").waitForExistence(timeout: 12))
        audit(app, "battle-table-setup")
        var taps: [String] = []
        advance(app, until: { self.element(app, "as.battle.shooters.lanceA").exists }, taps: &taps)
        XCTAssertTrue(element(app, "as.battle.shooters.lanceA").exists, "Never reached Combat: \(taps)")
        XCTAssertTrue(element(app, "as.battle.vp").exists)
        audit(app, "battle-combat-4-sides-vp-strip")
        advance(app, until: { app.buttons["as.battle.objective.lanceA.inPosition.0"].exists }, taps: &taps)
        audit(app, "battle-score-step")
    }

    @MainActor
    func testBattleTwoSidesDark() throws {
        let app = launch(extra: dark)
        app.tabBars.firstMatch.buttons["Play"].tap()
        tap(app.buttons["as.play.new"])
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.forces").waitForExistence(timeout: 12))
        addCard(app, side: "A", card: "locust-lct-7v", search: "Locust")
        tap(app.buttons["as.play.setup.forces.side.B"])
        addCard(app, side: "B", card: "wasp-wsp-5a", search: "Wasp")
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.continue"])
        let dice = app.segmentedControls["as.play.setup.dice"].buttons["Let the app roll"]
        scrollUntilHittable(app, dice)
        dice.tap()
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.start"])
        XCTAssertTrue(element(app, "as.ridge.tablePrep").waitForExistence(timeout: 12))
        var taps: [String] = []
        advance(app, until: { self.element(app, "as.battle.shooters.lanceA").exists }, taps: &taps)
        audit(app, "battle-combat-2-sides-dark")
    }

    // MARK: Boards, saved forces, card entry, Force tab, Lore

    @MainActor
    func testBoardsListAndEditor() throws {
        let app = launch()
        app.tabBars.firstMatch.buttons["Play"].tap()
        tap(app.buttons["as.play.boards"])
        XCTAssertTrue(element(app, "as.play.board.list").waitForExistence(timeout: 10))
        audit(app, "boards-list")
        app.navigationBars.buttons.firstMatch.tap()
        // Editor: through setup, Battlefield step, Build a board.
        tap(app.buttons["as.play.new"])
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.forces").waitForExistence(timeout: 12))
        addCard(app, side: "A", card: "locust-lct-7v", search: "Locust")
        tap(app.buttons["as.play.setup.forces.side.B"])
        addCard(app, side: "B", card: "wasp-wsp-5a", search: "Wasp")
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.map").waitForExistence(timeout: 12))
        let build = app.buttons["as.play.setup.board.build"]
        scrollUntilHittable(app, build)
        audit(app, "setup-4-map-boards-section")
        build.tap()
        XCTAssertTrue(element(app, "as.board.canvas").waitForExistence(timeout: 10))
        audit(app, "board-editor")
        tap(app.buttons["as.board.list"])
        Thread.sleep(forTimeInterval: 1)
        audit(app, "board-editor-pieces-list")
    }

    @MainActor
    func testBoardEditorLargestTextLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launch(extra: largestText)
        app.tabBars.firstMatch.buttons["Play"].tap()
        tap(app.buttons["as.play.boards"])
        XCTAssertTrue(element(app, "as.play.board.list").waitForExistence(timeout: 10))
        audit(app, "boards-list-ax5-landscape")
    }

    @MainActor
    func testSavedForcesCardEntryForceTabAndLore() throws {
        let app = launch()
        app.tabBars.firstMatch.buttons["Play"].tap()
        tap(app.buttons["as.play.new"])
        tap(app.buttons["as.play.setup.continue"])
        tap(app.buttons["as.play.setup.continue"])
        XCTAssertTrue(element(app, "as.play.setup.forces").waitForExistence(timeout: 12))
        tap(app.buttons["as.play.setup.forces.add.A"])
        let enter = app.buttons["as.play.setup.cardEntry"]
        scrollUntilHittable(app, enter)
        tap(enter)
        XCTAssertTrue(element(app, "as.card.entry.save").waitForExistence(timeout: 10))
        audit(app, "card-entry")
        tap(app.buttons["Cancel"].exists ? app.buttons["Cancel"] : app.navigationBars.buttons.firstMatch)
        tap(app.buttons["as.play.setup.unitPicker.done"])
        // Saved forces sheet.
        let load = app.buttons["as.play.forces.saved.load"]
        if load.waitForExistence(timeout: 5) {
            load.tap()
            Thread.sleep(forTimeInterval: 1)
            audit(app, "saved-forces-sheet")
        }
        // Force tab with collection.
        let app2 = launch(reset: false)
        app2.tabBars.firstMatch.buttons["Force"].tap()
        Thread.sleep(forTimeInterval: 1)
        audit(app2, "force-tab")
        app2.terminate()
        // Lore.
        let rules = launch(extra: ["-open_rules"])
        XCTAssertTrue(element(rules, "rules.home").waitForExistence(timeout: 20))
        audit(rules, "rules-home")
        let entry = element(rules, "as.lore.entry")
        var tries = 0
        while (!entry.exists || !entry.isHittable) && tries < 8 { rules.swipeUp(); tries += 1 }
        tap(entry)
        XCTAssertTrue(element(rules, "as.lore.overview").waitForExistence(timeout: 10))
        audit(rules, "lore-overview")
    }

    // MARK: Helpers

    @MainActor
    private func advance(_ app: XCUIApplication, until done: () -> Bool, taps: inout [String]) {
        let deadline = Date().addingTimeInterval(90)
        while Date() < deadline, !done() {
            for title in ["Start shooting anyway", "Done shooting anyway"] where app.buttons[title].exists && app.buttons[title].isHittable {
                taps.append(title)
                app.buttons[title].tap()
            }
            let tableReady = app.buttons["as.ridge.tableReady"]
            let skip = app.buttons["as.battle.skipRemaining"]
            let primary = app.buttons["as.battle.primary"]
            let doneShooting = app.buttons["as.battle.doneShooting"]
            if tableReady.exists, tableReady.isHittable {
                taps.append("tableReady"); tableReady.tap()
            } else if skip.exists, skip.isHittable {
                taps.append("skip"); skip.tap()
            } else if element(app, "as.battle.shooters.lanceA").exists {
                if done() { return }
                if doneShooting.exists, doneShooting.isHittable { taps.append("doneShooting"); doneShooting.tap() } else { Thread.sleep(forTimeInterval: 0.5) }
            } else if primary.exists, primary.isHittable, primary.label != "Solve a shot", primary.label != "Score and next turn" {
                taps.append(primary.label); primary.tap()
            } else {
                Thread.sleep(forTimeInterval: 0.5)
            }
        }
    }

    @MainActor
    private func scrollUntilHittable(_ app: XCUIApplication, _ element: XCUIElement) {
        var tries = 0
        while !(element.exists && element.isHittable) && tries < 12 { app.swipeUp(); tries += 1 }
    }

    @MainActor
    private func addCard(_ app: XCUIApplication, side: String, card: String, search: String, auditName: String? = nil) {
        tap(app.buttons["as.play.setup.forces.add.\(side)"])
        let field = app.textFields["as.play.setup.unitPicker.search"]
        tap(field)
        field.typeText(search)
        let row = app.buttons["as.play.setup.unitPicker.card.\(card)"]
        XCTAssertTrue(row.waitForExistence(timeout: 12), "Card \(card) missing")
        if let auditName { audit(app, auditName) }
        scrollUntilHittable(app, row)
        row.tap()
        tap(app.buttons["as.play.setup.unitPicker.done"])
    }

    @MainActor
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    @MainActor
    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 12), "Missing \(element)", file: file, line: line)
        element.tap()
    }
}
