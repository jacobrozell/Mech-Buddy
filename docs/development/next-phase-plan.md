# Mech Buddy — Next Phase Plan (Map Builder Polish, CE Terrain, Solo Bot & Scenarios)

**Created:** 2026-11-30  
**Baseline:** `main` @ `88fb8e0` (PM0–PM13 + PM10 release pass complete; 762 unit tests passing; 48/54 UI tests passing + 6 opt-in landscape screenshot tests; 0 app warnings)  
**Scope:** Four major tracks following the Alpha Strike Play Mode buildout:
1. **Track 1 — Map-Making UX Polish & Commander's Edition Terrain** *(start here)*
2. **Track 2 — Solo Bot Opponent** *(one tunable difficulty first)*
3. **Track 3 — Remaining Rulebook Scenarios & More Ways to Play**
4. **Track 4 — BattleTech: Aces (Separate Game Mode in Play)** *(later, after Solo Bot & scenario foundations)*

---

## Ground Rules & Guardrails

- **Alpha Strike first:** Classic BattleTech remains gated ("Coming soon") until Alpha Strike is complete. Scenario mechanics built in Track 3 should be mode-agnostic where possible so Classic reuses them later.
- **Rules purity:** Quick-Start rules stay clean and cited by page. Commander's Edition terrain is explicitly tagged **`[CE]`**; house rules stay tagged **`[HOUSE]`**.
- **Accessibility & IDs:** Never rename or remove an existing accessibility identifier (`as.board.*`, `as.play.*`, `as.battle.*`). Every canvas action keeps a non-drag path (inspector, Pieces list, VoiceOver custom actions).
- **Schema safety:** `BoardLayout` already uses lossy feature decoding so new `FeatureKind` values never break older boards. Any SwiftData changes stay compatible with `SchemaV2` (or migrate cleanly once V2 ships).
- **Project generation & tests:** Run `xcodegen generate` whenever files are added/moved. Verify every milestone with `MechBuddyCI` (unit) and `MechBuddyUI` (iPhone 17 simulator).
- **Release gates:** Board work stays behind `ReleaseFlag.playBoards`. Solo Bot gets a new `ReleaseFlag.playSoloBot`, and BattleTech: Aces gets `ReleaseFlag.playAces` (both off in Release until table-tested).

---

## Track 1: Map-Making UX Polish & Commander's Edition Terrain

### Phase 1A — Map-Making UX & Workflow Polish *(First Milestone)*

**Goal:** Make building a board fast, ergonomic, and complete from the Boards tab through landscape and portrait editing.

1. **Create a board directly from the Boards tab (`PlayBoardsView`)**
   - Add a **New board** toolbar button (`as.play.board.new`) beside Import.
   - Present a compact `BoardNewSheet` (`as.play.board.newSheet`) to pick:
     - Board name (optional at start, defaults to "Untitled board" or prompts on save).
     - Table size preset (`3′ × 4′`, `4′ × 4′`, `4′ × 6′`, or custom `12″–96″`).
     - Side count preview (2, 3, or 4 sides for initial zones).
     - Optional mapsheets from owned maps or catalog.
   - Tapping **Create** saves or opens `BoardEditorView` directly so users don't have to enter Play setup or duplicate a starter just to make a map.

2. **Smoother canvas editing (`BoardEditorView`, `BoardCanvasView`, `BoardEditorModel`)**
   - **Floating selection bar (iPhone portrait):** Stop auto-opening the full `BoardSelectionInspector` sheet on every single piece tap. Instead, show a compact floating action bar at the bottom above the palette when a piece is selected:
     - **Inspector** (opens the full sheet for size/position/rules)
     - **Rotate −15° / +15°**
     - **Duplicate**
     - **Layer** (Bring Forward / Send Back)
     - **Delete**
     - Keep double-tap on a piece (or tapping the Inspector button) to open the full sheet immediately.
   - **Layering / Z-order (`Domain/Support/BoardEditor.swift`):**
     - Add `bringForward(_ id:)`, `sendBackward(_ id:)`, `bringToFront(_ id:)`, `sendToBack(_ id:)` with full undo/redo support. Useful when placing woods on a hill, buildings near roads, or tokens on terrain.
   - **Shape toggle (`BoardInspectorView`):**
     - Add a **Shape** segmented picker (`Round` / `Rectangle`) for kinds that support both (`woods`, `hill`, `water`, `rough`, `rubble`, `swamp`, `crater`).
   - **Manage mapsheets inside the editor:**
     - Add **Add mapsheet** to the Board options menu (and the Mapsheets section of `BoardPieceListView`), picking from owned maps or `map-catalog.json`.
     - Add **Remove sheet** to `BoardSheetInspectorView` and swipe-to-delete in `BoardPieceListView`, with undo support.

3. **Grouped Terrain Palette (`BoardPaletteView`)**
   - Organize palette tiles into categories so the palette stays scannable as terrain grows:
     - **Natural:** Single tree, Woods, Woods strip, Hill, Hill ridge, Water, River, Rough, Small rough, Rubble *(+ CE natural terrain in 1B)*
     - **Urban:** Small building, Large building, Wall *(+ CE Road, Bridge, Bunker in 1B)*
     - **Hazards:** *(CE Swamp/Mud, Crater, Cliff in 1B)*
     - **Markers:** Objective token
   - In iPhone portrait (horizontal strip): compact category filter pills (`All`, `Natural`, `Urban`, `Hazards`, `Markers`) above or leading the strip.
   - In iPhone landscape & iPad (vertical sidebar): collapsible or titled sections.

4. **Landscape & Layout Verification Pass**
   - Drive, screenshot, fix, and check off the 5 unchecked board rows in `docs/landscape-checklist.md`:
     - `BoardEditorView` (canvas + right column palette/inspector split)
     - `BoardInspectorView` (right column scrolling & steppers)
     - `BoardPieceListView`
     - `BoardSaveSheet` (with keyboard up)
     - In-battle `BoardSheet` (`as.battle.board`)

**Tests (Phase 1A):**
- Unit: Z-order reorder + undo/redo, add/remove mapsheet + undo/redo, shape toggle, palette category filtering.
- UI: Create new board from Boards tab, select piece → floating bar duplicate/rotate/delete/open inspector, add/remove mapsheet, landscape sanity checks.

---

### Phase 1B — Alpha Strike Commander's Edition Terrain (`[CE]`) & Visual Upgrade

**Goal:** Expand terrain variety using Alpha Strike Commander's Edition rules (clearly tagged `[CE]`) and upgrade `BoardDrawing` so maps look crisp and readable at a glance.

1. **Model & Palette Extensions (`Domain/Models/BoardLayout.swift`, `BoardRules.swift`, `as-terrain-palette.json`)**
   - Keep all 8 existing QSR `FeatureKind` cases untouched.
   - Add new `FeatureKind` cases:
     - `road` — Paved road (`rect`, default `12″ × 2″`)
     - `bridge` — Bridge (`rect`, default `6″ × 2″`, supports `level` + `buildingClass`/`cf` like buildings)
     - `swamp` — Swamp / Mud (`ellipse`, default `5″ × 5″`)
     - `crater` — Crater (`ellipse`, default `4″ × 4″`)
     - `cliff` — Cliff / Impassable escarpment (`rect`, default `8″ × 1″`, supports `level`)
     - `bunker` — Bunker / Fortification (`rect`, default `3″ × 3″`, supports `level`, `buildingClass`, `cf`)
   - Add optional `woodsDensity: WoodsDensity?` (`.light`, `.heavy`; `nil` = QSR standard woods) on `BoardLayout.Feature`:
     - Existing boards decode with `woodsDensity == nil` and behave identically to QSR.
     - Palette adds **Heavy Woods `[CE]`** (and inspector allows toggling Standard / Light `[CE]` / Heavy `[CE]` on woods).
   - Enable **Water depth** (`1″`–`4″`) on `water` using the existing `Feature.level` field:
     - Default remains `1″` (QSR); `2″+` clearly notes `[CE]` submerged / depth rules in the inspector.
     - Update `BoardRules.clampedLevel` to clamp `.water` to `1...4` and `.bridge`/`.cliff`/`.bunker` appropriately.
   - Add `rulesSource` / `isCommandersEdition` metadata to `TerrainPaletteItem` (`as-terrain-palette.json`) so every CE piece displays a `[CE]` badge in the palette and inspector with plain-English Movement, Line of Sight, and Attack rules.
   - Update `BoardRules.terrainChoices`, `BoardRules.name(of:)`, `BoardRules.spoken`, and `BoardRules.summary` for all new kinds.

2. **Visual Upgrade (`DesignSystem/Components/BoardDrawing.swift`)**
   - Keep terrain colours distinct from Side A–D colours and preserve colorblind/high-contrast readability via patterns and glyphs:
     - **Woods:** Standard/Light woods use medium canopy fill + scattered tree glyphs; **Heavy Woods** uses denser fill, thicker border, and double-tree/dense canopy pattern + subtle `Heavy` label when space allows.
     - **Hills:** Crisp stepped contour rings + elevation label (`1″`, `2″`, etc.).
     - **Water:** Wave lines + depth pill (`1″`, `2″`) when depth > 1″ or large enough.
     - **Roads:** Slate-grey strip with subtle dashed centreline.
     - **Bridges:** Deck rectangle with parallel rail borders and end abutments.
     - **Buildings & Bunkers:** Roof inset + compact `2″ · CF 30` badge when the piece is large enough; bunkers get chamfered/reinforced corner strokes.
     - **Swamp / Mud:** Muted olive-blue tint with reed/tuft marks + wave dashes.
     - **Craters:** Concentric broken rim ring + shaded inner depression.
     - **Cliffs:** Bold elevation edge with perpendicular hachure ticks along the drop side.
   - Keep `MissionLayoutView` and `BoardCanvasView` sharing `BoardDrawing` so mission diagrams, setup previews, and custom boards stay visually unified.

**Tests (Phase 1B):**
- Unit: Round-trip encode/decode of all new `FeatureKind`s and `woodsDensity`, backward compatibility with existing mission JSONs, lossy decode safety, `clampedLevel` for water/bridge/cliff/bunker, terrain-choice counting, spoken summaries.
- UI: Add CE pieces from grouped palette, edit water depth / woods density in inspector, verify `[CE]` labels and accessibility elements.

---

### Phase 1C — Map Builder Follow-Ups & Ship Readiness

1. **Random Board Generator (`Domain/Support/BoardGenerator.swift`)**
   - Pure domain generator taking `(width, depth, sideCount, targetChoices, includeCE, seed)`.
   - Places terrain respecting Quick-Start p. 8 placement bands (near centre, 6″–24″ halves), avoiding deployment zones, and keeping ≥ 4″ spacing when possible.
   - Accessible from `BoardNewSheet` ("Generate random terrain") and `BoardEditorView` options menu ("Fill with random terrain" — replaces or adds with confirmation, undoable in one step).
2. **Direct `.mechboard` Open from Files / AirDrop**
   - Register `CFBundleDocumentTypes` for `com.jacobrozell.mechbuddy.board` in `project.yml`.
   - Handle `.onOpenURL` in `MechBuddyApp` → validate with `BoardFile.decode` → import via `UserContentStore` → show confirmation banner / navigate to Boards list.
3. **Link Board Buildings to In-Game Building Rules (Optional Toggle)**
   - In Play setup (Rules step), when the chosen board has `.building` or `.bunker` pieces, offer **"Use buildings from board"** toggle.
   - Populates `PlayRules.buildings` from the board's buildings (carrying over name, class, height, CF) so Clash of Steel building rules and *Find the Target* work seamlessly with custom maps.
4. **Device & Release Pass for `playBoards`**
   - Real-device pass: canvas touch/pinch/rotate feel, VoiceOver pass on canvas + Pieces list, iPad sidebar/inspector check, AX5 check.
   - Flip `ReleaseFlag.playBoards` on once verified.

---

## Track 2: Solo Bot Opponent (Tabletop AI Driver)

**Design philosophy:** Miniatures live on the real table, so the app acts as a **smart tabletop OpFor driver** (similar to *BattleTech: Aces*). The bot makes tactical decisions from card stats, damage, heat, and objectives; the human player moves the bot's physical minis per its directive and enters LOS/cover/range facts the app cannot see.

**Release gate:** Add `ReleaseFlag.playSoloBot` in `Support/Release/ReleaseSurface.swift` (off in Release initially; enabled via `-enable_full_product_surface`).

### Phase 2A — Bot Domain Engine (`Domain/Engines/AlphaStrike/Bot/`)

Start with **one difficulty (`Standard`)**, driven by a pure-value tuning struct so later difficulties (`Recruit`, `Veteran`, `Ace`) are just weight presets.

1. **`BotDifficulty` & `BotTuning.swift`**
   - `public enum BotDifficulty: String, Codable, Sendable, CaseIterable { case standard }` *(extensible later)*
   - `public struct BotTuning: Sendable, Equatable`:
     - `aggression: Double` (bias toward closing range vs holding optimal range)
     - `focusFireWeight: Double` (bonus for targeting already-damaged / low-armor enemies)
     - `killShotBonus: Double` (bonus when bot's expected damage can cripple or destroy target)
     - `coverBias: Double` (preference for ending in woods / partial cover)
     - `heatCaution: Int` (heat level at which bot prefers cooling down / standing still)
     - `overheatMaxTN: Int` (only overheat when Target Number ≤ this and heat won't trigger shutdown)
     - `objectiveWeight: Double` (priority of Raid/Hold/Control/Breakthrough over pure damage)
   - `BotTuning.standard` holds the initial balanced defaults.

2. **`BotRole.swift`**
   - Auto-infers a 'Mech's tactical role from its Alpha Strike card (no manual tagging required):
     - **Scout:** High move (≥ 14″) or TMM ≥ 3, low armor/damage → flanks, grabs objectives, avoids stand-up fights.
     - **Sniper:** Strong Long damage (`L ≥ 2` and `L ≥ S * 0.6`) → holds Long/Medium range and cover.
     - **Brawler:** High Short/Medium damage (`S ≥ 3`), solid armor → pushes into Short/Medium range.
     - **Skirmisher:** Jump capability (`j`) or fast medium (MV ≥ 10″) → flanks, seeks rear arcs and cover.
     - **Juggernaut:** Size 3–4, high Armor+Structure → anchors centre/objectives and absorbs fire.

3. **`BotMovementAdvisor.swift`**
   - Input: `MatchSession`, acting bot `MatchUnitState`, enemy units, active `ObjectiveState`, `BotTuning`.
   - Output: `BotMoveDirective`:
     - `headline: String` — 1-line order (e.g. *"Push to Short/Medium range of Shadow Hawk; use cover"* or *"Cool down: back off and stand still"*).
     - `detail: String` — 1-line tie-breaker / fallback (e.g. *"If you can't reach cover, prioritize higher TMM"* or *"Crippled: withdraw toward your home edge"*).
     - `preferredMode: MoveMode` (`.standStill`, `.walk`, `.jump`, `.sprint`).
     - `priorityTargetID: UUID?` (unit or objective the bot wants to move relative to).
   - Rules handled automatically:
     - Shutdown → stays immobile.
     - Forced Withdrawal / crippled → withdraws toward home edge.
     - High heat (`≥ heatCaution`) → recommends standing still / cooling down unless a kill shot is open.
     - Active objective (Raid / Hold / Control / Breakthrough / Find the Target) → shifts Scout/Skirmisher directives toward tokens/edges/buildings.

4. **`BotCombatAdvisor.swift`**
   - **Target ranking:** Scores every living enemy unit using `BotTuning` (focus fire on damaged units, kill-shot potential, Size/PV threat, objective carrier bonus). Returns an ordered list so if the #1 target has no LOS on the real table, the player taps **"No LOS — next target"** and immediately gets #2.
   - **Overheat decision:** Given the computed SATOR Target Number (once player taps Range + Woods/Cover/Rear), current heat, unit `OV`, and `BotTuning`:
     - Never overheats into shutdown unless a desperate/kill-shot condition is met.
     - Overheats `1...OV` when `TN ≤ overheatMaxTN` and damage adds meaningful value (e.g. breaks armor or finishes target).
   - **Physical attack check:** If target is in Base-to-Base (player toggles Physical / Melee), evaluates standard physical vs weapon attack.

5. **`BotPhaseAutomation.swift`**
   - Initiative: Bot side rolls automatically (or lets player enter physical dice if "Physical dice" is preferred for bot too — configurable).
   - End phase / Clean Up: Auto-handles bot shutdown/heat/withdrawal checks and prompts player for any tabletop-dependent objective scoring (e.g. *"Did Bot's Locust end within 12″ of your edge?"*).

### Phase 2B — Bot Setup & In-Battle UI

1. **Setup integration (`PlaySidesStep`, `Domain/Models/MatchSide.swift`)**
   - Add optional `botDifficulty: BotDifficulty?` on `MatchSide` (nil = human player; backward-compatible Codable).
   - In `PlaySidesStep` (and quick-play setup), let any side toggle **Human / Bot (Standard)** (`as.play.setup.side.<id>.bot`).
   - Also allow a **"Play solo vs Bot"** toggle on Learn/Book mission briefings (sets Side B to Bot Standard) so you can solo-play Ridge Line through Clash of Steel.

2. **In-Battle Bot UX (`Features/Battle/`)**
   - **Movement step (`MovementStep.swift`):** When the acting unit belongs to a Bot side, show a compact **Bot Order** card with the `headline` + `detail`, and the standard move-mode buttons underneath so you tap the move the physical mini actually made.
   - **Combat step (`CombatStep.swift`, `CombatSolverSheet.swift`):**
     - Bot shooter opens a streamlined **Bot Shot** view: shows recommended target (with **"No LOS / Next target"** button), quick Range & Condition chips, auto-selected Overheat pill (overrideable), and Roll / Enter 2D6 → Apply.
   - **Event Log:** Record bot decisions (`role`, `intent`, `target`, `overheat`) in the battle event log to make post-game tuning easy.

### Phase 2C — Tuning & Future Difficulties

- Run 3–5 real table games (2v2, 4v4, objective match) against `Standard`.
- Review `EventLog` decisions for bad overheats, timid movement, or poor target swaps; refine `BotTuning.standard`.
- Once `Standard` feels fun and fair, add `Recruit` (lower focus-fire, rarely overheats) and `Veteran` / `Ace` (tighter focus-fire, smarter cover/heat management, objective denial).

**Tests (Track 2):**
- Unit: `BotRole` classification across all checked cards; `BotMovementAdvisor` directives for healthy, hot, crippled, shutdown, and objective-driven units; `BotCombatAdvisor` target ranking, focus-fire, LOS fallback, and overheat safety (never accidental shutdown); `MatchSide` Codable backward compatibility.
- UI: Set Side B to Bot in Play setup, run a full turn (Initiative → Bot Movement directive → Bot Combat shot → Clean Up → Victory).

---

## Track 3: Remaining Rulebook Scenarios & More Ways to Play

Based on `docs/game-modes/book-scenarios.md` (already extracted from your rulebook PDFs in `ongoing/`):

- **Already built (Alpha Strike Quick-Start):** Missions 1–5, *Meet and Greet* (p. 26), *Clash of Steel* (p. 31), and all 6 Open Play objectives (pp. 7–8).
- **Still to build (from AGOAC pp. 45–48 & Essentials pp. 9–10):** *Final Exam*, *Trial by Fire*, *Divide and Conquer*, *Essentials Breakthrough*, *Planetary Conditions*, and the *Campaign Link*.

### Phase 3A — Reusable Scenario Mechanics Engine

Build these in `Domain/` so both **Alpha Strike** (now) and **Classic** (later) use the exact same primitives:

1. **Planetary Conditions (`Domain/Models/PlanetaryCondition.swift` + `PlayRules`)**
   - **Full Moon Night** (AGOAC p. 48):
     - Classic: +1 MP/hex; +2 weapon attack modifier (reduced by 1 per 20 heat on target; no physical penalty).
     - Alpha Strike adaptation `[HOUSE]`: +1 to weapon attacks at Medium/Long (reduced by 1 if target has ≥ 2 Heat); no physical penalty.
   - **Strong Gale** (AGOAC p. 48):
     - Classic: +2 missiles, +1 AC/MG, +1 piloting.
     - Alpha Strike adaptation `[HOUSE]`: +1 to ranged attacks at Medium/Long; −2″ to Jump movement.
   - Exposed as optional toggles in Play setup (`PlayRulesStep`) and replayable scenario options, shown as active condition pills in battle and wired into SATOR/movement math.

2. **Scenario Special Rules (`ScenarioDTO` & `MatchSession`)**
   - **Starting damage:** Apply pre-battle armor/structure damage on match start (either fixed per unit or rolled on setup, e.g. *Trial by Fire*'s 4×5 damage hits).
   - **Exit-edge victory / breakout:** Mark a designated exit edge (`TableEdge`); moving a unit off that edge either scores VP or triggers immediate win/loss evaluation in `VictoryEvaluator`.
   - **Per-side initiative modifiers:** Constant modifier (e.g. `−2` for *Divide and Conquer* defender) and turn-specific auto-win (e.g. Turn 1 auto-win for *Trial by Fire* defender).
   - **Delayed entry / Reinforcements:** Units tagged with `entersOnTurn: Int` stay in a "Reinforcements (Turn N)" bucket until that turn's Movement phase, then enter from their designated edge.
   - **Campaign Link persistence:** Save a lightweight `CampaignCarryover` snapshot (surviving unit IDs + remaining armor, structure, heat, crits) when finishing a linked scenario so the next scenario can import those exact units as reinforcements.

### Phase 3B — Remaining Book Scenarios (Alpha Strike Adaptations First)

Add a **"From A Game of Armored Combat (Alpha Strike)"** stage in `as-scenarios.json` (using the checked AGOAC Alpha Strike cards; any missing variants noted in `as-card-library.json` are checked first):

1. **Final Exam** *(AGOAC pp. 45–46)*
   - Mirrored 4v4 lance battle (`CPLT-C1`, `LCT-1V`, `COM-2D`, `SHD-2H`, Skill 4).
   - Includes **Alternate Roster** toggle (`TDR-5SE`, `WVR-6R`, `LCT-1V`, `COM-3A` vs `TDR-5S`, `GRF-1N`, `LCT-1E`, `COM-2D`) once those variants are checked.
   - Win: cripple or destroy all enemy 'Mechs; leaving the map counts as destroyed.

2. **Trial by Fire** *(AGOAC pp. 46–47)*
   - 1 vs 3 asymmetric breakout: lone damaged `BLR-1G BattleMaster` vs `WVR-6M`, `LCT-1V`, `COM-3A` (weaker skills).
   - Uses: **starting damage**, **Turn 1 defender initiative**, **east-edge breakout win**.
   - Includes **Chase variation** toggle (BattleMaster gets Turn 1 free; attackers enter from west edge on Turn 2).

3. **Divide and Conquer** *(AGOAC pp. 47–48)*
   - Split defender (Command lance NW + Recon lance SE) vs Attacker lance choosing which to strike first.
   - Uses: **−2 defender initiative modifier**, **mixed per-'Mech skills**, split deployment zones.
   - Includes **Smaller game** and **3-player split** variations.
   - Supports **Campaign Link**: import surviving 'Mechs (with damage) from *Final Exam* as Turn 5 west-edge reinforcements.

4. **Breakthrough (Essentials)** *(ESS pp. 9–10)*
   - Damaged defenders attempting to exit the south edge with VP scoring (2 per exited attacker, 1 per defender destroyed, 3 per attacker destroyed).
   - *Prerequisite:* Verify the missing attacker 'Mech against the printed Essentials booklet in `ongoing/QSR-Rulebook-ESSENTIALS.pdf`.

*(When Classic BattleTech starts later, all 4 scenarios already have their rules, mechanics, and variations built—Classic only swaps in the Classic record sheets and hex engine.)*

### Phase 3C — More Ways to Play (Play Mode Variety)

1. **Quick-Play Presets on Play Home (`PlayModeHomeView`)**
   - 1-tap launch templates that pre-fill `PlaySetup` (still editable before Start):
     - **Quick Skirmish** (150 PV · 1v1 · 3′×4′ · no objective)
     - **Standard Objective** (250 PV · 1v1 · 4′×4′ · random objective)
     - **Solo vs Bot** (150 PV · Human vs Bot Standard · 3′×4′)
     - **Four-Way Brawl** (150 PV · 1v1v1v1 · 4′×4′, behind `playModeMultiSide`)
2. **"Surprise Me" Match Generator**
   - Rolls a random Objective + random Planetary Condition (optional) + random Board layout for instant replayability.
3. **Card Library Check Priority (Owner)**
   - Prioritize checking the AGOAC scenario variants (`COM-3A`, `GRF-1N`, `CPLT-K2`, `TDR-5SE`, `LCT-1E`, `WVR-6R`) and Essentials cards (`CN9-A`, `RFL-3N`) on the Master Unit List so the new scenarios have 100% verified Alpha Strike cards.

---

## Track 4: BattleTech: Aces (Separate Game Mode in Play)

**Goal:** Support the physical **BattleTech: Aces** box set(s) (starting with *Scouring Sands* and extensible to future Aces boxes) as a dedicated game mode inside the **Play** tab, cleanly separated from MechBuddy's built-in Solo Bot (Track 2).

**How it differs from Track 2 (Solo Bot):**
- **Track 2 (Solo Bot):** MechBuddy's own heuristic AI for *any* Alpha Strike pickup game or mission (no Aces box needed).
- **Track 4 (Aces Mode):** A tableside companion specifically structured around the Aces box rules—solo or co-op player force vs Aces OpFor, Aces turn/activation tracking, mission briefings, and persistent campaign tracking across missions.

**Release gate:** `ReleaseFlag.playAces` in `Support/Release/ReleaseSurface.swift`.  
**Content/IP guardrail:** Like rulebooks and cards, never redistribute copyrighted Aces deck text verbatim. Track physical card draws/outcomes or use paraphrased rule prompts anchored to the owner's box copy.

### Phase 4A — Aces Rules Intake & Mode Shell
1. **Rules intake:** Once the Aces rulebook/box is in `ongoing/`, write `docs/game-modes/alpha-strike/aces-rules-intake.md` (same pattern as `clash-of-steel-rules-intake.md`) capturing exact turn structure, OpFor activation/order, solo vs co-op player structure, and campaign bookkeeping.
2. **Entry point in Play (`PlayModeHomeView`):**
   - Add a dedicated **Aces** mode card/row (`as.play.aces`) beside Standard Play, Saved Forces, and Boards.
   - Reuses the Alpha Strike battle engine, SATOR solver, terrain board viewer, and shared unit cards—no duplicate combat math.

### Phase 4B — Aces Battle Support (Solo & Co-op)
1. **Player Force (Solo or Co-op):**
   - 1–4 human players sharing the player side (reusing PM6 team controller tags per 'Mech) against the Aces OpFor side.
2. **OpFor Activation & Card-Driven Turns:**
   - Guided OpFor turn step aligned with Aces card/behavior flow (track which OpFor unit activates, physical Aces card draw/order result, movement/range/target confirmation, and SATOR shot resolution).
   - Reuse Track 2's streamlined "OpFor shoots" solver flow (quick Range/Cover chips, Overheat, Roll/Enter 2D6 → Apply).
3. **Aces Mission Support:**
   - Mission setup checklists, custom board layouts (`BoardLayout` with CE terrain from Track 1B), special victory conditions, and reinforcements/waves (reusing Track 3A scenario hooks).

### Phase 4C — Aces Campaign Persistence
1. **Persistent Campaign State (SwiftData):**
   - Track an active Aces campaign: mission progression / branching path, player roster, carried-over damage/crippled status, repairs/requisition/SP, pilot skill upgrades, and completed mission log.
   - Supports multiple saved campaigns (e.g. a solo run and a co-op run).

---

## Recommended Build Sequence

| Order | Milestone | Why Here | Deliverable |
|---|---|---|---|
| **1** | **Phase 1A** — Map UX Polish | Immediate ergonomic win; unblocks landscape checklist & clean editing before adding more terrain | New board flow, floating selection bar, Z-order, in-editor mapsheets, grouped palette, landscape pass |
| **2** | **Phase 1B** — CE Terrain & Visuals | Builds directly on grouped palette & `BoardDrawing` | 6 new CE terrain kinds + Heavy Woods + Water depth + upgraded map rendering |
| **3** | **Phase 2A + 2B** — Solo Bot v1 (`Standard`) | Lets you solo-playtest every board, objective, and scenario at the table without needing a second player | `BotTuning`, `BotRole`, movement/combat advisors, setup toggle, in-battle Bot cards |
| **4** | **Phase 3A + 3B** — Scenario Mechanics & Book Scenarios | Expands replayability with asymmetric battles, planetary conditions, and campaign link | Night/Gale conditions, starting damage, exit-edge win, reinforcements, Final Exam / Trial by Fire / Divide & Conquer |
| **5** | **Phase 1C + 2C + 3C** — Polish, Tuning & Variety | Ties Tracks 1–3 together | Random board generator, `.mechboard` Files open, board→rules buildings link, Bot tuning, Quick-Play presets |
| **6** | **Track 4** — BattleTech: Aces Mode | Reuses CE boards (1B), OpFor battle UX (2B), and campaign/reinforcement hooks (3A) | `playAces` mode in Play, solo/co-op OpFor turn companion, persistent Aces campaign tracker |

---

## Plan Review & Sanity Check (Are These Good Ideas?)

A candid check of each track before agents start building:

- **Track 1 (Map UX Polish + CE Terrain): High value, low risk.**
  - *Why it's right:* `playBoards` is already built and tested, so fixing workflow friction (New board from Boards tab, Z-order, in-editor mapsheets, grouped palette) and expanding terrain visuals/variety delivers immediate polish before flipping `playBoards` on.
  - *Watch-out (UI tests):* Today `BoardEditorView` auto-opens `BoardSelectionInspector` whenever a piece is selected on portrait iPhone. Existing UI tests (`BoardBuilderUITests`, `BoardFollowupUITests`) likely rely on tapping/adding a piece and immediately seeing `as.board.inspector`. When switching portrait selection to a floating quick-action bar, inspect and update those UI tests in the same commit—never delete accessibility IDs.
  - *Watch-out (Schema/File compatibility):* Keep `BoardLayout.currentSchemaVersion = 1` when adding optional fields (`woodsDensity`) and new `FeatureKind` cases. `BoardLayout` already decodes features lossily, so older builds drop unknown kinds cleanly instead of rejecting the file.

- **Track 2 (Solo Bot v1): High value, medium UX risk.**
  - *Why it's right:* Solves the biggest bottleneck in testing and daily use—letting you play full Alpha Strike games, objectives, and custom boards solo at the table.
  - *Watch-out (Tap fatigue):* A tabletop bot stops being fun if it asks 5–6 prompts per 'Mech. Keep every bot activation to **1 tap in Movement** (read directive → tap actual move mode) and **2–3 taps in Combat** (confirm target or tap "No LOS → Next" → Range/Cover → Roll/Apply).
  - *Scope recommendation:* Build Solo Bot in **Play mode first** (Phase 2A/2B). Defer adding a "Solo vs Bot" toggle to Learn missions until Phase 2C so Mission 1–5 tutorial flows and UI tests stay untouched.

- **Track 3 (Remaining Book Scenarios + Ways to Play): Good value, watch rules purity & card checks.**
  - *Why it's right:* *Final Exam*, *Trial by Fire*, and *Divide and Conquer* add asymmetric play (1v3 breakout, split forces, starting damage, initiative penalties) that standard pickup games don't cover.
  - *Watch-out (Rules purity):* AGOAC scenarios and planetary conditions (Full Moon Night, Strong Gale) are **Classic BattleTech** rules. Their Alpha Strike versions must be clearly labelled **`[HOUSE]`** (e.g., translating Classic "4 hits of 5 damage" on the BattleMaster into ~2–3 AS armor damage) so Alpha Strike Quick-Start purity stays intact.
  - *Watch-out (Unchecked cards):* Several AGOAC variants (`COM-3A`, `GRF-1N`, `CPLT-K2`, `TDR-5SE`, `LCT-1E`, `WVR-6R`) are unchecked in `as-card-library.json`. Start Phase 3B with already-checked AGOAC cards (`CPLT-C1`, `LCT-1V`, `COM-2D`, `SHD-2H`, `BLR-1G`, `WVR-6M`, `AWS-8Q`, `TDR-5S`) and unlock alternate rosters as cards are checked on MUL.

- **Track 4 (BattleTech: Aces Mode): Great long-term fit, right to keep separate.**
  - *Why it's right:* Keeping Aces as its own mode in Play avoids muddying standard Play setup while reusing the Alpha Strike engine, CE boards, team controller tags (for co-op), and OpFor shot UI.
  - *Watch-out (No guessing rules):* Do **not** implement Aces turn/campaign logic from memory. Phase 4A must start with `aces-rules-intake.md` once the physical Aces rulebook is in `ongoing/`.
  - *Watch-out (SwiftData schema):* `SchemaV2` has not shipped to production yet. If TestFlight build 4 ships `SchemaV2` before Track 3C/Track 4 adds new `@Model` tables (`SDAcesCampaign`, etc.), put new models in **`SchemaV3`** with a lightweight V2 → V3 migration stage and on-disk migration test.

---

## Agent Handoff Guide (Exact Files, Patterns & Commands)

Before starting any phase, read `AGENTS.md`, `docs/STATUS.md`, and this file.

### Key Files by Track

| Track / Phase | Primary Domain & Data Files | Primary UI Files | Existing Tests to Extend |
|---|---|---|---|
| **1A: Map UX** | `Domain/Support/BoardEditor.swift`, `Domain/Support/BoardFollowups.swift`, `Domain/Support/BoardPresets.swift` | `Features/PlayMode/Board/PlayBoardsView.swift`, `BoardEditorView.swift`, `BoardCanvasView.swift`, `BoardPaletteView.swift`, `BoardInspectorView.swift`, `BoardSheetInspectorView.swift`, `BoardPieceListView.swift` | `Tests/Unit/BoardLayoutTests.swift`, `BoardFollowupTests.swift`, `BoardPresetTests.swift`; `Tests/UI/BoardBuilderUITests.swift`, `BoardFollowupUITests.swift`, `BoardPresetsUITests.swift` |
| **1B: CE Terrain** | `Domain/Models/BoardLayout.swift`, `Domain/Support/BoardRules.swift`, `Resources/Content/AlphaStrike/as-terrain-palette.json` | `DesignSystem/Components/BoardDrawing.swift`, `Features/PlayMode/Board/BoardPaletteView.swift`, `BoardInspectorView.swift` | `Tests/Unit/BoardLayoutTests.swift`, `BoardFollowupTests.swift`; `Tests/UI/BoardBuilderUITests.swift` |
| **1C: Map Follow-ups** | New `Domain/Support/BoardGenerator.swift`, `Domain/Support/BoardFile.swift`, `project.yml` | `App/MechBuddyApp.swift`, `Features/PlayMode/PlaySetupSteps.swift` | New `Tests/Unit/BoardGeneratorTests.swift`, `BoardFile` tests |
| **2A/2B: Solo Bot** | `Support/Release/ReleaseSurface.swift`, `Domain/Models/MatchSide.swift`, new `Domain/Engines/AlphaStrike/Bot/{BotTuning,BotRole,BotMovementAdvisor,BotCombatAdvisor,BotPhaseAutomation}.swift` | `Features/PlayMode/PlaySetupSteps.swift`, `Features/Battle/Steps/MovementStep.swift`, `CombatStep.swift`, `CombatSolverSheet.swift` | New `Tests/Unit/BotAdvisorTests.swift`; new `Tests/UI/PlaySoloBotUITests.swift` |
| **3A/3B: Scenarios** | `Domain/Models/PlaySetup.swift`, `Domain/Models/MatchSession.swift`, `Domain/Engines/AlphaStrike/VictoryEvaluator.swift`, `Resources/Content/AlphaStrike/as-scenarios.json` + new scenario JSONs | `Features/PlayMode/PlaySetupSteps.swift`, `Features/Play/MissionPath.swift`, `Features/Battle/VictoryView.swift` | `Tests/Unit/PlayObjectivesTests.swift`, `MatchStoreTests.swift`, `MissionLadderTests.swift` |
| **4: Aces Mode** | `Support/Release/ReleaseSurface.swift`, `Persistence/SchemaV2/` (or `SchemaV3/`), new `docs/game-modes/alpha-strike/aces-rules-intake.md` | `Features/PlayMode/PlayModeHomeView.swift`, new `Features/PlayMode/Aces/` | New unit & UI suites per intake |

### Standard Agent Workflow

1. **Branch / Worktree:** Work on a feature branch (e.g. `feature/map-ux-polish`, `feature/ce-terrain`, `feature/solo-bot-v1`).
2. **After adding/renaming files:** Run `xcodegen generate` (`MechBuddy.xcodeproj` is generated and untracked).
3. **Unit tests:**
   ```bash
   xcodebuild -scheme MechBuddyCI -destination 'platform=iOS Simulator,name=iPhone 17' test
   ```
   *(Swift Testing prints `Test run with N tests ... passed`; ignore XCTest's `Executed 0 tests`.)*
4. **UI tests (iPhone 17 or larger—do not use iPhone 17e):**
   ```bash
   xcodebuild -scheme MechBuddyUI -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:MechBuddyUITests/BoardBuilderUITests test
   ```
5. **Landscape screenshots:** Use `scripts/landscape-run.sh` or `xcrun simctl io <udid> screenshot` (never `XCUIScreenshot`, which outputs unrotated images). Update `docs/landscape-checklist.md` as screens are verified.
6. **Before merging:** Update `docs/STATUS.md` and `docs/FUTURE-PLAN.md` with what landed and what remains open.

---

## Open Owner Decisions (Non-Blocking Until Noted Phase)

- **Before Phase 1C:** Should buildings drawn on a custom board automatically populate `rules.buildings` (for building damage & *Find the Target*)? Recommended: opt-in toggle on the Rules step.
- **Before Phase 2B:** Should the Bot default to app-rolled dice or physical dice? Recommended: follow the match's dice setting, with a 1-tap switch on the Bot shot card.
- **Before Phase 3B:** Confirm whether AGOAC book scenarios should live in a new Alpha Strike stage ("Adapted from A Game of Armored Combat") alongside *Meet and Greet* / *Clash of Steel*, and verify the missing 'Mech in Essentials *Breakthrough* from `ongoing/QSR-Rulebook-ESSENTIALS.pdf`.
- **Parallel release track (unchanged):** TestFlight 1.0.0 (4) flag decisions & upload (`docs/release/pm10-release-pass.md`).
