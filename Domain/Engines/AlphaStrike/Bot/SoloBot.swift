import Foundation

// Solo bot **[HOUSE]** (next-phase plan § 3). The minis are on the real table, so the bot never knows where they
// are: it gives the player one plain order per ’Mech and ranks its targets; the player moves the mini and says
// what the bot can't see (range, cover, line of sight). Every choice reads `BotTuning`, so tuning changes numbers,
// not code. Rules it leans on: ranges p. 18, heat p. 24, Forced Withdrawal p. 12.

/// The bot's dials. One preset for now; easier and harder ones come after table tests.
public struct BotTuning: Sendable, Equatable {
    /// 0 holds back, 1 closes in. At 0.5 or more brawlers go to short range.
    public var aggression: Double
    /// Score per point of damage a target has already taken, so the bot finishes what it starts.
    public var focusFire: Double
    /// Score for a target one good hit could destroy.
    public var finishingBonus: Double
    /// Score per point of the target's best damage: shoot what hurts most.
    public var threatWeight: Double
    /// Score lost per point of the target's TMM: easier shots first.
    public var evasionPenalty: Double
    /// Ask the player to end the bot's move in woods or behind a hill.
    public var prefersCover: Bool
    /// Most heat the bot will build up by overheating. Never 4, which shuts it down (p. 24).
    public var heatLimit: Int
    /// Overheat only when the shot needs this or less.
    public var overheatMaxTargetNumber: Int

    public init(aggression: Double, focusFire: Double, finishingBonus: Double, threatWeight: Double, evasionPenalty: Double,
                prefersCover: Bool, heatLimit: Int, overheatMaxTargetNumber: Int) {
        self.aggression = aggression
        self.focusFire = focusFire
        self.finishingBonus = finishingBonus
        self.threatWeight = threatWeight
        self.evasionPenalty = evasionPenalty
        self.prefersCover = prefersCover
        self.heatLimit = heatLimit
        self.overheatMaxTargetNumber = overheatMaxTargetNumber
    }

    public static let standard = BotTuning(
        aggression: 0.6, focusFire: 1, finishingBonus: 6, threatWeight: 1, evasionPenalty: 1,
        prefersCover: true, heatLimit: 2, overheatMaxTargetNumber: 8
    )
}

/// How a ’Mech fights, read from its card.
public enum BotRole: String, Sendable, Equatable, CaseIterable {
    /// Size 3–4: holds the middle at medium range.
    case anchor
    /// TMM 3 or more: hard to hit, harasses at medium range and goes for objectives.
    case scout
    /// Long damage at least its medium damage: stays far away.
    case sniper
    /// Everything else: closes in.
    case brawler

    public static func of(_ unit: MatchUnitState) -> BotRole {
        let damage = unit.effectiveDamage
        if unit.sz >= 3 { return .anchor }
        if unit.tmm >= 3 { return .scout }
        if damage.l > 0, damage.l >= damage.m { return .sniper }
        return .brawler
    }

    public var title: String {
        switch self {
        case .anchor: "Anchor"
        case .scout: "Scout"
        case .sniper: "Sniper"
        case .brawler: "Brawler"
        }
    }

    /// The band it tries to fight in.
    public func preferredRange(tuning: BotTuning) -> RangeBracket {
        switch self {
        case .sniper: .long
        case .brawler: tuning.aggression >= 0.5 ? .short : .medium
        case .anchor, .scout: .medium
        }
    }
}

/// What the player does with one bot ’Mech in the Movement Phase.
public struct BotMoveOrder: Sendable, Equatable {
    public var unitID: UUID
    public var mode: MovementMode
    /// The order, read to the player: "Move to within 6″ of the Wasp. End in woods if you can."
    public var text: String
    /// Why, for the event log.
    public var reason: String
}

/// One enemy the bot could shoot, best first.
public struct BotTarget: Sendable, Equatable {
    public var unitID: UUID
    public var name: String
    public var score: Double
    /// The bot's damage at its preferred range is at least the target's armor and structure left.
    public var canFinish: Bool
    /// Why it ranks here, for the event log: "Damaged · One hit could finish it".
    public var reason: String
}

public enum SoloBot {
    // MARK: Movement

    public static func moveOrder(for unit: MatchUnitState, enemies: [MatchUnitState], mustWithdraw: Bool,
                                 hasObjective: Bool, tuning: BotTuning = .standard) -> BotMoveOrder {
        func order(_ mode: MovementMode, _ text: String, _ reason: String) -> BotMoveOrder {
            BotMoveOrder(unitID: unit.id, mode: mode, text: text, reason: reason)
        }
        if unit.isShutdown {
            return order(.standstill, "Stays put. It’s shut down from heat.", "Shut down")
        }
        if unit.isImmobile {
            return order(.standstill, "Stays put. It can’t move.", "Immobile")
        }
        if mustWithdraw {
            return order(.ground, "Move toward its home edge by the shortest way and leave when it gets there.",
                         "Crippled: Forced Withdrawal (p. 12)")
        }
        let role = BotRole.of(unit)
        let ranked = targets(for: unit, enemies: enemies, tuning: tuning)
        guard let first = ranked.first else {
            return order(.standstill, "Stays put. No enemy left to chase.", "No targets")
        }
        let cover = tuning.prefersCover ? " End in woods or behind a hill if you can." : ""
        if unit.heat >= 2, !ranked.contains(where: \.canFinish) {
            return order(.standstill, "Stands still and faces the \(first.name).",
                         "Heat \(unit.heat): standing still takes 1 off its target number")
        }
        if role == .scout, hasObjective {
            return order(unit.canJump ? .jump : .ground,
                         "Run for the nearest objective, staying more than 6″ from every enemy.\(cover)",
                         "\(role.title): goes for the objective")
        }
        let mode: MovementMode = unit.canJump && (role == .scout || role == .brawler) ? .jump : .ground
        let text: String
        switch role.preferredRange(tuning: tuning) {
        case .short: text = "Move to within 6″ of the \(first.name)."
        case .medium: text = "Move to 7–24″ from the \(first.name)."
        case .long, .outOfRange: text = "Keep 25–42″ from the \(first.name), or as far as its move allows."
        }
        return order(mode, text + cover, "\(role.title) → \(first.name): \(first.reason)")
    }

    // MARK: Targets

    /// Enemies still on the table, best target first. The player taps down the list when the bot can't see one.
    public static func targets(for attacker: MatchUnitState, enemies: [MatchUnitState], tuning: BotTuning = .standard) -> [BotTarget] {
        let band = BotRole.of(attacker).preferredRange(tuning: tuning)
        let hit = damage(attacker, at: band)
        return enemies
            .filter { $0.side != attacker.side && $0.combatStatus == .active }
            .map { enemy in
                let taken = Double(enemy.armorDamage + enemy.structureDamage)
                let left = enemy.remainingArmor + enemy.remainingStructure
                let finishes = hit > 0 && hit >= left
                let threat = enemy.effectiveDamage
                var score = tuning.threatWeight * Double(max(threat.s, threat.m, threat.l))
                score += tuning.focusFire * taken
                score -= tuning.evasionPenalty * Double(enemy.effectiveTMM)
                if finishes { score += tuning.finishingBonus }
                var why: [String] = []
                if finishes { why.append("One hit could finish it") }
                if taken > 0 { why.append("Damaged") }
                if why.isEmpty { why.append("Biggest threat") }
                return BotTarget(unitID: enemy.id, name: enemy.name, score: score, canFinish: finishes, reason: why.joined(separator: " · "))
            }
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.name < $1.name }
    }

    // MARK: Heat

    /// Overheat points for this shot: only when the target number is good, never past `heatLimit` or into shutdown.
    public static func overheat(for attacker: MatchUnitState, targetNumber: Int, range: RangeBracket,
                                overheatAllowed: Bool, tuning: BotTuning = .standard) -> Int {
        guard targetNumber <= tuning.overheatMaxTargetNumber else { return 0 }
        let usable = AlphaStrikeHeat.usableOverheat(requested: attacker.ov, attacker: attacker, bracket: range, overheatAllowed: overheatAllowed)
        let ceiling = min(tuning.heatLimit, AlphaStrikeHeat.shutdownLevel - 1)
        return max(0, min(usable, ceiling - attacker.heat))
    }

    // MARK: Helpers

    static func damage(_ unit: MatchUnitState, at band: RangeBracket) -> Int {
        let d = unit.effectiveDamage
        switch band {
        case .short: return d.s
        case .medium: return d.m
        case .long: return d.l
        case .outOfRange: return 0
        }
    }
}

extension MatchSession {
    public func isBot(_ side: SideId) -> Bool { self.side(side)?.isBot ?? false }

    /// The bot's move for one of its ’Mechs. Nil for a human side.
    public func botMoveOrder(for unit: MatchUnitState, tuning: BotTuning = .standard) -> BotMoveOrder? {
        guard isBot(unit.side) else { return nil }
        return SoloBot.moveOrder(for: unit, enemies: units, mustWithdraw: mustWithdraw(unit),
                                 hasObjective: objective(for: unit.side) != nil, tuning: tuning)
    }

    /// The bot's first-choice target. Nil for a human side or with nothing left to shoot.
    public func botTarget(for unit: MatchUnitState, tuning: BotTuning = .standard) -> BotTarget? {
        guard isBot(unit.side) else { return nil }
        return SoloBot.targets(for: unit, enemies: units, tuning: tuning).first
    }

    /// Event log line for a bot move, before it's recorded: the order, why, and what the player tapped.
    mutating func logBotMove(_ unit: MatchUnitState, recorded mode: MovementMode) {
        guard let order = botMoveOrder(for: unit) else { return }
        let outcome = mode == order.mode ? "" : " Overruled: \(mode.displayName)."
        appendLog("Bot: \(unit.name). \(order.text) (\(order.reason)).\(outcome)")
    }

    /// Event log line for a bot attack: the pick and why, the overheat, or that the player chose another target.
    mutating func logBotShot(_ attack: SATORAttackCommand, before: MatchSession) {
        guard let attacker = before.units.first(where: { $0.id == attack.attackerId }),
              let pick = before.botTarget(for: attacker),
              let target = before.units.first(where: { $0.id == attack.defenderId }) else { return }
        let heat = attack.overheatUsed > 0 ? " Overheat \(attack.overheatUsed)." : ""
        if pick.unitID == target.id {
            appendLog("Bot: \(attacker.name) shoots \(target.name) (\(pick.reason)).\(heat)")
        } else {
            appendLog("Bot: \(attacker.name) shoots \(target.name), not its pick \(pick.name).\(heat)")
        }
    }
}
