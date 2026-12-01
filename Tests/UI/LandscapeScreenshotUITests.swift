import XCTest

/// Landscape pass (docs/landscape-checklist.md). Drives the new Play screens in iPhone landscape and writes one PNG
/// per screen. Skipped unless `LANDSCAPE_DIR` is set, so the normal UI run isn't slowed:
///   TEST_RUNNER_LANDSCAPE_DIR=/tmp/shots xcodebuild ... test -only-testing:MechBuddyUITests/LandscapeScreenshotUITests
/// Nothing here fails on a missing control: a screen that can't be reached is written to `misses.txt` in the same folder.
final class LandscapeScreenshotUITests: XCTestCase {
    private var dir: String?

    override func setUpWithError() throws {
        continueAfterFailure = true
        dir = ProcessInfo.processInfo.environment["LANDSCAPE_DIR"]
        try XCTSkipIf(dir == nil, "Set TEST_RUNNER_LANDSCAPE_DIR to take landscape screenshots")
        try? FileManager.default.createDirectory(atPath: dir!, withIntermediateDirectories: true)
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Scenarios

    @MainActor
    func testSetupSteps() throws {
        let app = launch()
        shot(app, "play-home")
        go(app.buttons["as.play.new"])
        shot(app, "setup-1-sides")
        go(app.buttons["as.play.setup.preset.1v1v1v1"])
        shot(app, "setup-1-sides-four")
        go(app.buttons["as.play.setup.continue"])
        shot(app, "setup-2-size")
        go(app.buttons["as.play.setup.continue"])
        shot(app, "setup-3-forces-empty")
        add(app, side: "A", card: "locust-lct-7v", search: "Locust", shotName: "unit-picker")
        shot(app, "setup-3-forces")
        // Card entry, with the keyboard up on a lower field.
        go(app.buttons["as.play.setup.forces.add.A"])
        scrollInto(app, app.buttons["as.play.setup.cardEntry"])
        go(app.buttons["as.play.setup.cardEntry"])
        shot(app, "card-entry")
        let pv = app.textFields["as.card.entry.long"]
        scrollInto(app, pv)
        go(pv)
        pv.typeText("1")
        shot(app, "card-entry-keyboard")
        app.buttons["as.card.entry.cancel"].firstMatchTap()
        go(app.buttons["as.play.setup.unitPicker.done"])
        // Save, load.
        go(app.buttons["as.play.forces.saved.save"])
        shot(app, "save-force-alert")
        app.alerts.buttons["Cancel"].firstMatchTap()
        go(app.buttons["as.play.forces.saved.load"])
        shot(app, "saved-forces-sheet")
        go(app.buttons["as.play.forces.saved.done"])
        // Rules first, to turn the MechWarrior card and buildings on.
        go(app.buttons["as.play.setup.continue"])
        shot(app, "setup-4-battlefield")
        scrollInto(app, app.buttons["as.play.setup.board.build"])
        shot(app, "setup-4-battlefield-board")
        go(app.buttons["as.play.setup.continue"])
        shot(app, "setup-5-rules-top")
        scrollInto(app, element(app, "as.play.setup.objective.controlTheField"))
        shot(app, "setup-5-rules-objectives")
        go(app.buttons["as.play.setup.objective.perSide"].coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)))
        shot(app, "setup-5-rules-perside")
        scrollInto(app, element(app, "as.play.setup.rules.mechWarriorCards"))
        shot(app, "setup-5-rules-optional")
        element(app, "as.play.setup.rules.mechWarriorCards").coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        app.buttons["as.play.setup.back"].firstMatchTap()
        app.buttons["as.play.setup.back"].firstMatchTap()
        shot(app, "setup-3-forces-mechwarrior")
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier ENDSWITH '.card'")).firstMatch
        scrollInto(app, card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        shot(app, "mechwarrior-card-controls")
        let pilot = app.descendants(matching: .any).matching(NSPredicate(format: "identifier ENDSWITH '.pilot'")).firstMatch
        if pilot.waitForExistence(timeout: 3) {
            scrollInto(app, pilot)
            pilot.tap()
            pilot.typeText("Kai")
            shot(app, "mechwarrior-card-keyboard")
        }
    }

    @MainActor
    func testBattle() throws {
        let app = launch()
        go(app.buttons["as.play.new"])
        go(app.buttons["as.play.setup.preset.1v1v1v1"])
        go(app.buttons["as.play.setup.continue"])
        go(app.buttons["as.play.setup.continue"])
        for (index, letter) in ["A", "B", "C", "D"].enumerated() {
            if index > 0 { go(app.buttons["as.play.setup.forces.side.\(letter)"]) }
            add(app, side: letter, card: "locust-lct-7v", search: "Locust", shotName: nil)
            add(app, side: letter, card: "wasp-wsp-5a", search: "Wasp", shotName: nil)
        }
        go(app.buttons["as.play.setup.continue"])
        go(app.buttons["as.play.setup.continue"])
        let cotf = element(app, "as.play.setup.objective.controlTheField")
        scrollInto(app, cotf)
        go(cotf)
        // Buildings, so the Battlefield Support / building controls exist in battle.
        let buildings = element(app, "as.play.setup.buildings")
        scrollInto(app, buildings)
        buildings.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        scrollInto(app, app.segmentedControls["as.play.setup.dice"].buttons["Let the app roll"])
        go(app.segmentedControls["as.play.setup.dice"].buttons["Let the app roll"])
        go(app.buttons["as.play.setup.continue"])
        shot(app, "setup-6-review")
        scrollInto(app, app.buttons["as.play.setup.start"])
        shot(app, "setup-6-review-bottom")
        go(app.buttons["as.play.setup.start"])
        XCTAssertTrue(element(app, "as.ridge.tablePrep").waitForExistence(timeout: 12))
        shot(app, "table-setup")
        scrollInto(app, app.buttons["as.ridge.tableReady"])
        shot(app, "table-setup-bottom")
        var seen = Set<String>()
        let deadline = Date().addingTimeInterval(150)
        var turn = 0
        while Date() < deadline {
            let tableReady = app.buttons["as.ridge.tableReady"]
            let skip = app.buttons["as.battle.skipRemaining"]
            let primary = app.buttons["as.battle.primary"]
            for title in ["Start shooting anyway", "Done shooting anyway"] where app.buttons[title].exists && app.buttons[title].isHittable { app.buttons[title].tap() }
            if tableReady.exists, tableReady.isHittable {
                tableReady.tap()
            } else if skip.exists, skip.isHittable {
                if seen.insert("movement").inserted { shot(app, "battle-movement-dense"); scrollInto(app, skip); shot(app, "battle-movement-dense-bottom") }
                skip.tap()
            } else if element(app, "as.battle.shooters.lanceA").exists {
                if seen.insert("combat").inserted {
                    shot(app, "battle-combat")
                    shot(app, "battle-vp-strip")
                }
                let done = app.buttons["as.battle.doneShooting"]
                if done.exists, done.isHittable { done.tap() } else { Thread.sleep(forTimeInterval: 0.5) }
            } else if app.buttons["as.battle.objective.lanceA.inPosition.0"].exists {
                if seen.insert("score").inserted { shot(app, "battle-score-card"); scrollInto(app, app.buttons["as.battle.primary"]); shot(app, "battle-score-card-bottom") }
                break
            } else if primary.exists, primary.isHittable, primary.label != "Solve a shot" {
                if primary.label == "Score and next turn" { break }
                let key = primary.label.replacingOccurrences(of: " ", with: "-").lowercased()
                if seen.insert("step-" + key).inserted { shot(app, "battle-step-" + key) }
                primary.tap()
            } else {
                Thread.sleep(forTimeInterval: 0.5)
            }
            turn += 1
        }
        if !seen.contains("score") {
            miss("battle", "never reached the Score step; seen \(seen)")
        }
        shot(app, "battle-last")
    }

    @MainActor
    func testBoards() throws {
        let app = launch()
        go(app.buttons["as.play.boards"])
        shot(app, "boards-list")
        // New board is the short way into the builder.
        go(app.buttons["as.play.board.new"])
        go(app.buttons.matching(identifier: "as.play.board.new.48x36").firstMatch)
        shot(app, "board-editor")
        go(app.buttons["as.board.palette.hill"])
        go(app.buttons["as.board.selection.done"])
        go(app.buttons["as.board.palette.woods"])
        shot(app, "board-inspector")
        let window = app.windows.firstMatch
        for _ in 0..<3 {
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.75))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.3)))
        }
        shot(app, "board-inspector-bottom")
        go(app.buttons["as.board.selection.done"])
        go(app.buttons["as.board.options"])
        shot(app, "board-options")
        go(app.buttons["as.board.addSheet"])
        shot(app, "board-add-sheet")
        go(app.buttons["as.board.addSheet.cancel"])
        go(app.buttons["as.board.list"])
        shot(app, "board-piece-list")
        go(app.buttons["as.board.pieceList.done"])
        go(app.buttons["as.board.done"])
    }

    /// Save board is only offered from setup, so this one takes the setup route.
    @MainActor
    func testBoardSaveSheet() throws {
        let app = launch()
        go(app.buttons["as.play.new"])
        go(app.buttons["as.play.setup.continue"])
        go(app.buttons["as.play.setup.continue"])
        add(app, side: "A", card: "locust-lct-7v", search: "Locust", shotName: nil)
        go(app.buttons["as.play.setup.forces.side.B"])
        add(app, side: "B", card: "wasp-wsp-5a", search: "Wasp", shotName: nil)
        go(app.buttons["as.play.setup.continue"])
        let build = app.buttons["as.play.setup.board.build"]
        scrollInto(app, build)
        go(build)
        go(app.buttons["as.board.options"])
        let save = app.buttons["as.board.save"]
        if save.waitForExistence(timeout: 3) {
            save.tap()
            let name = app.textFields.firstMatch
            if name.waitForExistence(timeout: 3) { name.tap() }
            shot(app, "board-save-sheet")
        } else {
            miss("board-save-sheet", "no as.board.save in the options menu")
        }
    }

    /// 2-side Play game on the Ridge Line board with a Control the Field objective and real dice. Takes the board
    /// sheet, the solver (dice section, damage preview), a natural-12 crit, Clean up and the objective score card.
    @MainActor
    func testBattleExtras() throws {
        let app = launch()
        go(app.buttons["as.play.new"])
        go(app.buttons["as.play.setup.continue"])
        go(app.buttons["as.play.setup.continue"])
        add(app, side: "A", card: "locust-lct-7v", search: "Locust", shotName: nil)
        go(app.buttons["as.play.setup.forces.side.B"])
        add(app, side: "B", card: "wasp-wsp-5a", search: "Wasp", shotName: nil)
        go(app.buttons["as.play.setup.continue"])
        let ridge = app.buttons["as.play.setup.board.ridgeLine"]
        go(ridge)
        shot(app, "setup-4-battlefield-with-board")
        go(app.buttons["as.play.setup.continue"])
        let cotf = element(app, "as.play.setup.objective.controlTheField")
        go(cotf)
        shot(app, "setup-5-rules-objective-chosen")
        go(app.buttons["as.play.setup.continue"])
        go(app.buttons["as.play.setup.start"])
        XCTAssertTrue(element(app, "as.ridge.tablePrep").waitForExistence(timeout: 12))
        shot(app, "table-setup-board")
        var seen = Set<String>()
        let deadline = Date().addingTimeInterval(240)
        while Date() < deadline {
            let tableReady = app.buttons["as.ridge.tableReady"]
            let skip = app.buttons["as.battle.skipRemaining"]
            let primary = app.buttons["as.battle.primary"]
            let sideFirst = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Side A moves first'")).firstMatch
            for title in ["Start shooting anyway", "Done shooting anyway"] where app.buttons[title].exists && app.buttons[title].isHittable { app.buttons[title].tap() }
            if tableReady.exists, tableReady.isHittable {
                tableReady.tap()
            } else if element(app, "as.crit.sheet").exists {
                shot(app, "battle-crit-sheet")
                seen.insert("critsheet")
                for face in ["First die 4", "Second die 3"] where app.buttons[face].exists { app.buttons[face].tap() }
                shot(app, "battle-crit-sheet-dice")
                let apply = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'as.crit.' AND NOT identifier ENDSWITH 'sheet'")).firstMatch
                if apply.exists, apply.isHittable { apply.tap() } else if app.buttons["Close"].exists { app.buttons["Close"].tap() } else { app.swipeDown() }
            } else if element(app, "as.sator.sheet").exists {
                if seen.contains("solved") { if app.buttons["Close"].exists { app.buttons["Close"].tap() } else { app.swipeDown() }; continue }
                let target = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'as.sator.pick.target.'")).firstMatch
                if target.exists, target.isHittable { target.tap(); Thread.sleep(forTimeInterval: 0.6) }
                shot(app, "battle-solver-shot")
                for face in ["First die 6", "Second die 6"] {
                    scrollInto(app, app.buttons[face])
                    if app.buttons[face].exists { app.buttons[face].tap() }
                }
                shot(app, "battle-solver-dice")
                scrollInto(app, element(app, "as.sator.apply"))
                shot(app, "battle-damage-preview")
                let resolve = app.buttons["as.sator.resolve"]
                if resolve.exists, resolve.isHittable { resolve.tap(); seen.insert("solved"); Thread.sleep(forTimeInterval: 1) }
                else { miss("solver", "resolve not available"); seen.insert("solved"); app.swipeDown() }
            } else if skip.exists, skip.isHittable {
                if seen.insert("movement").inserted {
                    shot(app, "battle-two-movement")
                    let board = app.buttons["as.battle.board"]
                    if board.exists { board.tap(); shot(app, "battle-board-sheet"); if app.buttons["Close"].exists { app.buttons["Close"].tap() } else { app.swipeDown() } }
                }
                skip.tap()
            } else if sideFirst.exists, sideFirst.isHittable {
                sideFirst.tap()
            } else if element(app, "as.initiative.agree").exists, !element(app, "as.initiative.agree").isHittable {
                scrollToolColumn(app)
            } else if element(app, "as.initiative.agree").exists {
                if seen.insert("init").inserted { shot(app, "battle-two-initiative-real") }
                element(app, "as.initiative.agree").tap()
            } else if app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'as.battle.shoot.'")).firstMatch.exists, !seen.contains("solved") {
                if seen.insert("combat").inserted { shot(app, "battle-two-combat") }
                app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'as.battle.shoot.'")).firstMatch.tap()
                Thread.sleep(forTimeInterval: 1)
            } else if app.buttons["as.battle.objective.lanceA.inPosition.0"].exists {
                if seen.insert("score").inserted { shot(app, "battle-score-card"); scrollInto(app, app.buttons["as.battle.primary"]); shot(app, "battle-score-card-bottom") }
                break
            } else if primary.exists, primary.isHittable, primary.isEnabled, primary.label != "Solve a shot" {
                let key = primary.label.replacingOccurrences(of: " ", with: "-").lowercased()
                if seen.insert("step-" + key).inserted { shot(app, "battle-extra-" + key) }
                if primary.label == "Score and next turn" { break }
                primary.tap()
            } else {
                Thread.sleep(forTimeInterval: 0.5)
            }
        }
        if !seen.contains("score") { miss("battle-extras", "never reached the Score step; seen \(seen)") }
        shot(app, "battle-extras-last")
    }

    @MainActor
    private func scrollToolColumn(_ app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.6))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.25)))
    }

    /// Onboarding steps, the five tabs and the lore, rules and force screens behind them.
    @MainActor
    func testTabsAndOnboarding() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-reset_state", "-enable_full_product_surface"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        for step in 1...6 {
            shot(app, "onboarding-\(step)")
            let next = element(app, "onboarding.continue")
            if next.waitForExistence(timeout: 4), next.isHittable { next.tap() } else { scrollInto(app, next); if next.exists { next.tap() } else { break } }
            Thread.sleep(forTimeInterval: 0.6)
        }
        shot(app, "onboarding-last")
        // Finish, or skip when the last step has no Continue.
        for _ in 0..<2 {
            let skip = element(app, "onboarding.skip")
            if skip.exists, skip.isHittable { skip.tap(); Thread.sleep(forTimeInterval: 0.8) }
        }
        guard app.tabBars.firstMatch.waitForExistence(timeout: 10) else { miss("onboarding", "never reached the tab bar"); return }
        let tabs = app.tabBars.firstMatch
        tabs.buttons["Learn"].tap()
        shot(app, "learn-home")
        let mission = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Ridge Line'")).firstMatch
        if mission.waitForExistence(timeout: 3) { mission.tap(); shot(app, "learn-mission") ; app.swipeDown() }
        let how = element(app, "learn.howToPlay")
        if how.exists { scrollInto(app, how); go(how); shot(app, "learn-howtoplay"); app.navigationBars.buttons.firstMatch.firstMatchTap() }
        tabs.buttons["Rules"].tap()
        shot(app, "rules-home")
        let topic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'rules.' AND identifier CONTAINS '.detail.'")).firstMatch
        if topic.waitForExistence(timeout: 3) { scrollInto(app, topic); topic.tap(); shot(app, "rules-topic"); app.navigationBars.buttons.firstMatch.firstMatchTap() }
        let box = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'box'")).firstMatch
        if box.exists, box.isHittable { box.tap(); shot(app, "rules-box"); if app.buttons["Close"].exists { app.buttons["Close"].tap() } else { app.swipeDown() } }
        let lore = element(app, "as.lore.entry")
        if lore.exists { scrollInto(app, lore); go(lore); shot(app, "lore-overview")
            let era = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'as.lore.era.'")).firstMatch
            if era.exists { scrollInto(app, era); era.tap(); shot(app, "lore-era"); app.navigationBars.buttons.firstMatch.firstMatchTap() }
            let tl = element(app, "as.lore.timeline")
            if tl.exists { scrollInto(app, tl); tl.tap(); shot(app, "lore-timeline") }
        } else { miss("lore", "no as.lore.entry on the Rules tab") }
        tabs.buttons["Force"].tap()
        shot(app, "force-home")
        let coll = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'force.collection'")).firstMatch
        if coll.exists { scrollInto(app, coll); shot(app, "force-collection") }
        let edit = element(app, "force.collection.edit")
        if edit.exists, edit.isHittable { edit.tap(); shot(app, "force-collection-sheet"); app.buttons["force.collection.cancel"].firstMatchTap(); app.buttons["force.collection.done"].firstMatchTap() }
        tabs.buttons["Settings"].tap()
        shot(app, "settings-home")
        scrollInto(app, element(app, "settings.deleteAll"))
        shot(app, "settings-bottom")
    }

    /// Clash of Steel: battlefield support, building rules and the scenario rules sheet in landscape.
    @MainActor
    func testClashOfSteel() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-reset_state", "-skip_onboarding", "-open_mission", "clash-of-steel"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        shot(app, "clash-start")
        let open = app.buttons["cos.rules.open"]
        guard open.waitForExistence(timeout: 20) else { miss("clash", "no scenario rules button"); return }
        open.tap()
        shot(app, "cos-rules-sheet")
        go(app.buttons["cos.support.A"])
        shot(app, "cos-support-buy")
        let strike = app.steppers["cos.support.buy.lightStrike"]
        if strike.exists { strike.buttons.element(boundBy: 1).tap() }
        app.steppers["cos.support.buy.sniper"].buttons.element(boundBy: 1).firstMatchTap()
        shot(app, "cos-support-bought")
        go(app.buttons["cos.support.lock"])
        shot(app, "cos-support-locked")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.07, dy: 0.1)).tap()
        let building = app.descendants(matching: .any)["cos.building.L1"].firstMatch
        scrollInto(app, building)
        building.tap()
        shot(app, "cos-building")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.07, dy: 0.1)).tap()
        app.buttons["cos.rules.done"].firstMatchTap()
        // The mission table with its board and the scenario button.
        let tableReady = app.buttons["as.ridge.tableReady"]
        if tableReady.waitForExistence(timeout: 5) { shot(app, "table-setup-clash"); tableReady.tap() }
        shot(app, "clash-battle")
        let board = app.buttons["as.battle.board"]
        if board.exists { board.tap(); shot(app, "battle-board-sheet-clash"); if app.buttons["Close"].exists { app.buttons["Close"].tap() } else { app.swipeDown() } }
        // Use support in the Combat Phase: skip ahead via the dock until the support entry shows.
        for _ in 0..<8 {
            let support = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'support'")).firstMatch
            if support.exists, support.isHittable, support.identifier != "cos.rules.open" { support.tap(); shot(app, "battle-use-support"); app.swipeDown(); break }
            let skip = app.buttons["as.battle.skipRemaining"]
            let primary = app.buttons["as.battle.primary"]
            let sideFirst = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Side A moves first'")).firstMatch
            if sideFirst.exists, sideFirst.isHittable { sideFirst.tap() }
            else if skip.exists, skip.isHittable { skip.tap() }
            else if primary.exists, primary.isHittable, primary.label != "Solve a shot" { primary.tap() }
            else { Thread.sleep(forTimeInterval: 0.5) }
        }
        shot(app, "clash-last")
    }

    // MARK: Helpers

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui_testing", "-reset_state", "-skip_onboarding", "-enable_full_product_surface"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        let tabs = app.tabBars.firstMatch
        if tabs.waitForExistence(timeout: 20) { tabs.buttons["Play"].tap() }
        Thread.sleep(forTimeInterval: 1)
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    /// `exists && isHittable` without failing the test when a lazy row vanishes between the two lookups.
    @MainActor
    private func hittable(_ element: XCUIElement) -> Bool {
        var result = false
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        XCTExpectFailure("an element can disappear while the list scrolls", options: options) {
            result = element.exists && element.isHittable
        }
        return result
    }

    @MainActor
    private func go(_ element: XCUIElement) {
        guard element.waitForExistence(timeout: 6) else {
            // Lazy lists: the element may only exist once scrolled near.
            scrollInto(XCUIApplication(), element)
            guard element.exists else { miss("go", "missing \(element)"); return }
            element.tap()
            Thread.sleep(forTimeInterval: 0.6)
            return
        }
        if !hittable(element) { scrollInto(XCUIApplication(), element) }
        if !hittable(element) { miss("go", "not hittable: \(element.identifier)") }
        element.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    @MainActor
    private func go(_ coordinate: XCUICoordinate) {
        coordinate.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Drags in the top third, where the keyboard never is, until the element can be hit.
    @MainActor
    private func scrollInto(_ app: XCUIApplication, _ element: XCUIElement) {
        func drag(_ from: Double, _ to: Double) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)))
        }
        var tries = 0
        while !hittable(element) && tries < 14 { drag(0.4, 0.12); tries += 1 }
        tries = 0
        while !hittable(element) && tries < 28 { drag(0.12, 0.4); tries += 1 }
        if !hittable(element) { miss("scroll", "could not reach \(element.identifier)") }
    }

    @MainActor
    private func add(_ app: XCUIApplication, side: String, card: String, search: String, shotName: String?) {
        go(app.buttons["as.play.setup.forces.add.\(side)"])
        let field = app.textFields["as.play.setup.unitPicker.search"]
        go(field)
        field.typeText(search)
        if let shotName { shot(app, shotName) }
        let row = app.buttons["as.play.setup.unitPicker.card.\(card)"]
        _ = row.waitForExistence(timeout: 6)
        scrollInto(app, row)
        row.tap()
        go(app.buttons["as.play.setup.unitPicker.done"])
    }

    /// XCUIScreenshot's PNG comes out unrotated in landscape, so the picture is taken by the host: this writes
    /// `request.txt` and waits until a watcher (`xcrun simctl io <udid> screenshot <dir>/<name>.png`) deletes it.
    @MainActor
    private func shot(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let request = "\(dir!)/request.txt"
        try? name.write(toFile: request, atomically: true, encoding: .utf8)
        let deadline = Date().addingTimeInterval(15)
        while FileManager.default.fileExists(atPath: request), Date() < deadline { Thread.sleep(forTimeInterval: 0.2) }
    }

    private func miss(_ what: String, _ detail: String) {
        let line = "\(what): \(detail)\n"
        let url = URL(fileURLWithPath: "\(dir!)/misses.txt")
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(Data(line.utf8))
            try? handle.close()
        } else {
            try? line.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

private extension XCUIElement {
    /// Taps when it is there; never fails the run.
    func firstMatchTap() {
        if waitForExistence(timeout: 3), isHittable { tap() }
    }
}
