import Foundation
import Testing
import MechBuddyDomain

// Solo bot [HOUSE] (next-phase plan § 3): roles, move orders, target order and overheat.

private func unit(_ name: String, side: SideId = .lanceB, sz: Int = 2, mv: String = "10\"", tmm: Int = 2,
                  s: Int = 2, m: Int = 2, l: Int = 0, ov: Int = 0, armor: Int = 4, structure: Int = 4) -> MatchUnitState {
    MatchUnitState(name: name, side: side, pv: 20, sz: sz, mv: mv, tmm: tmm, s: s, m: m, l: l, ov: ov,
                   armorCap: armor, structureCap: structure)
}

@Suite("Solo bot")
struct SoloBotTests {
    @Test("Every checked card gets a role: Size 3–4 anchors, TMM 3+ scouts, long ≥ medium snipers, the rest brawl")
    func roles() {
        // Size, move, TMM, S/M/L from the checked faces in as-card-library.json.
        let cards: [(String, Int, String, Int, Int, Int, Int, BotRole)] = [
            ("Wasp WSP-5A", 1, "16\"j", 3, 1, 1, 0, .scout),
            ("Locust LCT-7V", 1, "20\"", 4, 2, 2, 0, .scout),
            ("Locust LCT-1V", 1, "16\"", 3, 1, 1, 0, .scout),
            ("Fire Moth G", 1, "30\"", 4, 4, 4, 0, .scout),
            ("Wraith TR5", 2, "16\"/14\"j", 3, 3, 3, 0, .scout),
            ("Blackjack BJ-5", 2, "8\"j", 1, 2, 3, 3, .sniper),
            ("Phoenix Hawk PXH-4M", 2, "12\"j", 2, 3, 3, 1, .brawler),
            ("Commando COM-2D", 1, "12\"", 2, 2, 2, 0, .brawler),
            ("Shadow Hawk SHD-2H", 2, "10\"/6\"j", 2, 2, 2, 1, .brawler),
            ("Wolverine WVR-6M", 2, "10\"j", 2, 2, 2, 0, .brawler),
            ("Pouncer T", 2, "12\"/10\"j", 2, 3, 3, 0, .brawler),
            ("Nova T", 2, "10\"j", 2, 6, 6, 0, .brawler),
            ("Archer ARC-7C", 3, "10\"", 2, 5, 5, 4, .anchor),
            ("Catapult CPLT-C1", 3, "8\"j", 1, 2, 3, 2, .anchor),
            ("Atlas AS7-S4", 4, "6\"", 1, 4, 4, 4, .anchor),
        ]
        for (name, sz, mv, tmm, s, m, l, role) in cards {
            #expect(BotRole.of(unit(name, sz: sz, mv: mv, tmm: tmm, s: s, m: m, l: l)) == role, "\(name)")
        }
    }

    @Test("Shut down, immobile and withdrawing 'Mechs get their own orders")
    func specialOrders() {
        let enemy = unit("Wasp", side: .lanceA)
        var hot = unit("Commando")
        hot.heat = 4
        #expect(SoloBot.moveOrder(for: hot, enemies: [enemy], mustWithdraw: false, hasObjective: false).text.contains("shut down"))

        var legless = unit("Commando", mv: "4\"")
        legless.crits.mpHits = 2
        let stuck = SoloBot.moveOrder(for: legless, enemies: [enemy], mustWithdraw: true, hasObjective: false)
        #expect(stuck.mode == .standstill)

        let leaving = SoloBot.moveOrder(for: unit("Commando"), enemies: [enemy], mustWithdraw: true, hasObjective: false)
        #expect(leaving.text.contains("home edge"))
        #expect(leaving.reason.contains("Forced Withdrawal"))

        let alone = SoloBot.moveOrder(for: unit("Commando"), enemies: [], mustWithdraw: false, hasObjective: false)
        #expect(alone.mode == .standstill)
    }

    @Test("Healthy orders follow the role's range; scouts go for objectives; hot 'Mechs stand still unless a kill is on")
    func healthyOrders() {
        let wasp = unit("Wasp", side: .lanceA, sz: 1, tmm: 3, s: 1, m: 1)
        let brawler = SoloBot.moveOrder(for: unit("Commando", mv: "12\""), enemies: [wasp], mustWithdraw: false, hasObjective: false)
        #expect(brawler.text.hasPrefix("Move to within 6″ of the Wasp."))
        #expect(brawler.text.contains("woods"))
        #expect(brawler.mode == .ground)

        let sniper = SoloBot.moveOrder(for: unit("Blackjack", mv: "8\"j", tmm: 1, s: 2, m: 3, l: 3), enemies: [wasp],
                                       mustWithdraw: false, hasObjective: false)
        #expect(sniper.text.hasPrefix("Keep 25–42″ from the Wasp"))

        let scout = unit("Locust", sz: 1, mv: "16\"", tmm: 3, s: 1, m: 1)
        #expect(SoloBot.moveOrder(for: scout, enemies: [wasp], mustWithdraw: false, hasObjective: true).text.contains("objective"))
        #expect(SoloBot.moveOrder(for: scout, enemies: [wasp], mustWithdraw: false, hasObjective: false).text.hasPrefix("Move to 7–24″"))

        var hot = unit("Commando")
        hot.heat = 2
        #expect(SoloBot.moveOrder(for: hot, enemies: [wasp], mustWithdraw: false, hasObjective: false).mode == .standstill)
        var nearlyDead = wasp
        nearlyDead.armorDamage = 4
        nearlyDead.structureDamage = 3
        #expect(SoloBot.moveOrder(for: hot, enemies: [nearlyDead], mustWithdraw: false, hasObjective: false).mode == .ground)
    }

    @Test("Targets: a finishable one first, then damaged, then the biggest threat; easier to hit breaks ties")
    func targetOrder() {
        let attacker = unit("Commando", s: 3, m: 3)
        let fresh = unit("Atlas", side: .lanceA, sz: 4, tmm: 1, s: 4, m: 4, l: 4, armor: 9, structure: 8)
        var hurt = unit("Shadow Hawk", side: .lanceA, armor: 5, structure: 5)
        hurt.armorDamage = 4
        var finishable = unit("Locust", side: .lanceA, sz: 1, tmm: 3, s: 1, m: 1, armor: 2, structure: 2)
        finishable.armorDamage = 2
        finishable.structureDamage = 1
        var gone = unit("Wasp", side: .lanceA)
        gone.combatStatus = .removed
        let friend = unit("Wolverine", side: .lanceB)

        let ranked = SoloBot.targets(for: attacker, enemies: [fresh, hurt, finishable, gone, friend])
        #expect(ranked.map(\.name) == ["Locust", "Shadow Hawk", "Atlas"])
        #expect(ranked[0].canFinish)
        #expect(ranked[0].reason.hasPrefix("One hit could finish it"))
        #expect(ranked[1].reason == "Damaged")
        #expect(ranked[2].reason == "Biggest threat")

        let quick = unit("Wraith", side: .lanceA, tmm: 3)
        let slow = unit("Griffin", side: .lanceA, tmm: 1)
        #expect(SoloBot.targets(for: attacker, enemies: [quick, slow]).map(\.name) == ["Griffin", "Wraith"])
    }

    @Test("A bot side survives into the match; old saves are human; the flag off makes every side human")
    func controller() throws {
        let old = #"{"id":"lanceB","name":"Side B","players":[""]}"#
        #expect(try JSONDecoder().decode(MatchSide.self, from: Data(old.utf8)).controller == .human)

        var setup = PlaySetup.pickup()
        setup.sides[1].controller = .bot
        let units = setup.sides.map { unit("\($0.id.letter)", side: $0.id) }
        let session = try MatchReducer.reduce(MatchSession(ruleset: setup.ruleset), .startPlay(setup: setup, units: units))
        #expect(session.sides.map(\.isBot) == [false, true])
        let decoded = try JSONDecoder().decode(MatchSession.self, from: JSONEncoder().encode(session))
        #expect(decoded.sides[1].isBot)

        #expect(setup.limited(objectives: true, boards: true, bots: false).sides.allSatisfy { !$0.isBot })
        #expect(setup.limited(objectives: true, boards: true).sides[1].isBot)
    }

    @Test("The event log records each bot move and shot with why, and says when the player overrules it")
    func eventLog() throws {
        var setup = PlaySetup.pickup()
        setup.sides[1].controller = .bot
        let units = [unit("Commando", side: .lanceA), unit("Wasp", sz: 1, mv: "16\"", tmm: 3, s: 1, m: 1)]
        var session = try MatchReducer.reduce(MatchSession(ruleset: setup.ruleset), .startPlay(setup: setup, units: units))
        session = try MatchReducer.reduce(session, .markTableReady)
        session = try MatchReducer.reduce(session, .setInitiative(InitiativeRolls(
            lanceA: DiceRoll2D6(die1: 6, die2: 5), lanceB: DiceRoll2D6(die1: 1, die2: 1))))
        #expect(session.activeSide == .lanceB)
        let wasp = session.units[1], commando = session.units[0]
        let order = try #require(session.botMoveOrder(for: wasp))

        let followed = try MatchReducer.reduce(session, .setMovementMode(unitId: wasp.id, mode: order.mode))
        let line = try #require(followed.eventLog.last?.message)
        #expect(line == "Bot: Wasp. \(order.text) (\(order.reason)).")

        let overruled = try MatchReducer.reduce(session, .setMovementMode(unitId: wasp.id, mode: .standstill))
        #expect(overruled.eventLog.last?.message.hasSuffix("Overruled: \(MovementMode.standstill.displayName).") == true)

        session = try MatchReducer.reduce(session, .skipRemainingMoves)
        session = try MatchReducer.reduce(session, .advancePhase)
        let shot = SATORAttackCommand(attackerId: wasp.id, defenderId: commando.id, range: .short,
                                      roll: DiceRoll2D6(die1: 1, die2: 1), attackerMove: .standstill, targetMove: .standstill)
        session = try MatchReducer.reduce(session, .resolveSATOR(shot))
        #expect(session.eventLog.last?.message == "Bot: Wasp shoots Commando (Biggest threat).")

        let human = SATORAttackCommand(attackerId: commando.id, defenderId: wasp.id, range: .short,
                                       roll: DiceRoll2D6(die1: 1, die2: 1), attackerMove: .standstill, targetMove: .standstill)
        session = try MatchReducer.reduce(session, .resolveSATOR(human))
        #expect(!session.eventLog.last!.message.hasPrefix("Bot:"))
    }

    @Test("Overheat only on a good shot, within OV and the heat limit, never into shutdown")
    func overheat() {
        var hammer = unit("Warhammer", sz: 3, s: 4, m: 4, l: 2, ov: 1)
        #expect(SoloBot.overheat(for: hammer, targetNumber: 7, range: .medium, overheatAllowed: true) == 1)
        #expect(SoloBot.overheat(for: hammer, targetNumber: 9, range: .medium, overheatAllowed: true) == 0)
        #expect(SoloBot.overheat(for: hammer, targetNumber: 7, range: .medium, overheatAllowed: false) == 0)
        #expect(SoloBot.overheat(for: hammer, targetNumber: 7, range: .long, overheatAllowed: true) == 0)
        hammer.heat = 2
        #expect(SoloBot.overheat(for: hammer, targetNumber: 7, range: .medium, overheatAllowed: true) == 0)

        var wolf = unit("Timber Wolf", sz: 3, s: 7, m: 7, l: 4, ov: 2)
        #expect(SoloBot.overheat(for: wolf, targetNumber: 6, range: .short, overheatAllowed: true) == 2)
        wolf.heat = 1
        #expect(SoloBot.overheat(for: wolf, targetNumber: 6, range: .short, overheatAllowed: true) == 1)
        let reckless = BotTuning(aggression: 1, focusFire: 1, finishingBonus: 6, threatWeight: 1, evasionPenalty: 1,
                                 prefersCover: false, heatLimit: 9, overheatMaxTargetNumber: 12)
        wolf.heat = 2
        #expect(SoloBot.overheat(for: wolf, targetNumber: 6, range: .short, overheatAllowed: true, tuning: reckless) == 1)
    }
}
