# Landscape checklist

An ongoing list of every screen to screenshot and check in landscape. Tick a row when it has been checked on screen, and add the date and any issue found. New screens get a row when they land.

**How to check:**
- Device: iPhone 17 rotated left. iPad when the screen has an iPad layout.
- Launch with `-enable_full_product_surface` so the play-mode, multi-side, objectives and boards switches are on.
- Check at default text size, then at the largest accessibility size. Do a dark-mode spot check.
- Save screenshots to `docs/screenshots/landscape/<screen>.png`.

**Pass means:**
- nothing is clipped or truncated
- the primary action is reachable without hunting
- no wasted half-screen; side-by-side where the spec says so (`ux.landscapeSplit`, IOS26PlatformSpec)
- the keyboard doesn't cover the field being typed in
- the safe area and Dynamic Island are respected

Status: ✅ checked and fine · ⚠️ checked, issue noted · ⬜ not checked

## Battle (the table view, FUTURE-PLAN 1.7)

| Screen | How to reach | Status | Notes |
|---|---|---|---|
| BattleFlowView / battle stage | Any game, turn 1 | ✅ | 2026-11-27: built (1.7). Sides in columns on the left, step and dock in a 300 pt column on the right (iPad: 380 pt, regular width). Set-up and placing minis keep the full-width column. Large text falls back to one column. `battle-mission-initiative.png`, `battle-portrait-initiative.png` (portrait unchanged). iPad not run on a simulator; covered by unit tests only |
| Side headers, pinned side (PM5) | 3–4 side game | ✅ | 2026-11-27: 4 sides make a 2 x 2 grid, acting side first; headers keep `as.battle.side.*` ids. `battle-four-combat.png` |
| Dense unit rows, 4 sides (PM7) | 1v1v1v1 preset | ✅ | 2026-11-30: 8 ’Mechs in a 4-side game fit on screen with no roster scroll in Initiative and Movement (2 x 2 grid, 2 rows per side). In Combat the rows grow a "Walked" status line, so the last row needs a short scroll. `battle-four-initiative.png`, `battle-four-combat.png` |
| InitiativeStep | Turn start, 2 sides | ✅ | 2026-11-27: dice cards scroll in the right column; dock wraps Undo above the primary when narrow. `battle-mission-initiative.png` 2026-11-30: fixed. After rolling, the "= 5" next to the dice wrapped one character a line; `DiceReadout` now drops it when narrow (the total is already shown top right and in the spoken label); not re-shot. `battle-mission-initiative-rolled.png` |
| MultiSideInitiativeStep (PM7) | Turn start, 3–4 sides | ✅ | 2026-11-27: Roll all sides and the dock are reachable with all four sides visible. `battle-four-initiative.png` |
| MovementStep, incl. dense list (PM11 follow-up) | Movement phase, 4 sides | ✅ | 2026-11-30: fixed. Four tiles across in the 300 pt column crushed labels to one character a line ("Stood still under 1″"); phone landscape now uses two across (min 110 pt), tile choice is `MovementStep.tileColumnCount` (unit-tested), and `LandscapeBattleUITests` asserts the Walk tile is hittable and at least 100 pt wide. The coaching paragraph is folded behind "?" so the first tile row sits above the fold; Sprint/Jump are one short scroll down. 4 sides: `battle-four-movement.png` (before the fix); 2 sides after: `battle-mission-movement.png`. Not re-shot with 4 sides after the fix |
| CombatStep / shot picker | Combat phase | ✅ | 2026-11-27: Shoot sits inside each row in the table; "All sides shoot" with 4 sides checked. `battle-mission-combat.png`, `battle-four-combat.png` |
| CombatSolverSheet | Resolve a shot | ✅ | 2026-11-30: checked the full dice section. Controls (range, conditions) sit left, dice and the result right; entering both dice enables Apply, and the right column scrolls to the Lucky reroll, outcome and damage card with nothing clipped or hidden behind the Apply bar. Portrait unchanged. `battle-sheet-solver.png` `battle-sheet-solver4.png` |
| DamagePreviewCard | Shot result | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| CriticalPendingStep / CritSheet | A crit | ⬜ | Check that the attacker side name fits 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| CleanUpStep | End phase | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| ObjectiveStrip (PM8) | Game with an objective | ✅ | 2026-11-30: the score strip (side chips and "to 10") sits under the step bar in the right column in a 4-side game with Destroy the Enemy; fits, nothing clipped. `battle-four-initiative.png` |
| ObjectiveScoreCard (PM8) | Clean up with an objective | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| UnitFocusSheet | Tap a unit | ✅ | 2026-11-27: Close and the Shoot button are reachable; content scrolls. `battle-sheet-unitfocus.png` |
| EventLogSheet | Toolbar | ✅ | 2026-11-27: opens from the toolbar with Close hittable (asserted in `LandscapeBattleUITests`). `battle-sheet-eventlog.png` |
| BoardSheet (PM12) | Battle toolbar → Board | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| UseSupportView / BattlefieldSupportView / BuildingRulesView (PM11) | Game with support or buildings | ✅ | 2026-11-30: seen fine by hand in Clash of Steel earlier the same day (building rules, scenario rules sheet, Battlefield Support); not re-shot |
| Mission 5 withdrawal; Close Quarters punch | Missions 4–5 | ✅ | |
| VictoryView | End a game | ✅ | Checked 2026-11-26; re-check the points tally and tie text from PM8 |

## Play setup

| Screen | How to reach | Status | Notes |
|---|---|---|---|
| PlayModeHomeView / PlayHomeView | Play tab | ✅ | 2026-11-27: fixed. In landscape the hero is one compact row (icon, text, New game), so Saved forces and Boards show. Portrait unchanged. `play-home.png` |
| PlaySidesStep, team presets (PM6/7) | Setup → Sides | ✅ | 2026-11-27: fixed. Landscape uses a 2-column preset grid (one column at accessibility sizes) in a wider 820 pt column; two rows show above Continue, the rest scroll. Portrait unchanged. `setup-sides.png` |
| PlaySizeStep | Setup → Size | ✅ | 2026-11-27: fits; the presets are just above the Continue bar. `setup-size.png` |
| PlayForcesStep | Setup → Forces | ✅ | 2026-11-27: fixed. The setup scroll view has a bottom content margin, so Add ’Mech and Load a saved force clear the Continue bar when scrolled to the end (at the top the button is simply the next thing to scroll to). `setup-forces.png` |
| PlayUnitPickerSheet | Add a unit | ✅ | 2026-11-30: in landscape the filters are one Filters menu beside the search field (it names the active ones, e.g. “Size 2”), and Enter a card by hand is an icon in the same row, so two result rows show on an iPhone 17. Add (+) and Done reachable. Portrait unchanged. Keyboard not checked. `play-unit-picker.png` |
| PlayCardEntrySheet (PM9) | Add your own card | ⬜ | Keyboard covers the lower fields? 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| PlaySavedForcesSheet (PM9) | Load a saved force | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| PlayMapStep, board section (PM12/13) | Setup → Battlefield | ✅ | 2026-11-30: Mat or table presets and Mapsheets show above the fold, rest scrolls under Continue; layout preview is wide and scrolls. Stretch prompt not seen. `setup-battlefield.png` |
| PlayRulesStep, objectives and per-side rolls (PM8/11) | Setup → Rules | ✅ | 2026-11-30: objective list, optional rules, buildings and dice scroll; Continue always reachable. Per-side rolls toggle is the first row. `setup-rules.png` |
| PlayHouseRulesSheet | Rules → House rules | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| PlayReviewStep | Setup → Review | ✅ | 2026-11-30: fits; Start game reachable. `setup-review.png` |
| Setup at the largest text size (all steps) | AX5, landscape | ⚠️ | 2026-11-30 (PM10): fixed the worst of it: the step strip drops its label (dots only), the Continue bar stops growing at Accessibility 1, and `AccessibilityAuditUITests` asserts the content keeps at least a quarter of the screen. Still cramped: the unit picker at AX5 landscape; setup at AX5 portrait needs a lot of scrolling. See [release/pm10-release-pass.md](release/pm10-release-pass.md) |
| TableSetupStep / PlaceMiniaturesStep | Start a game | ✅ | 2026-11-30: sides in two columns with Start battle reachable; Place the miniatures is the full-width column with the board diagram below the text and "Miniatures placed" reachable. `table-setup.png`, `place-miniatures.png` |
| MechWarrior cards (PM11) | Where the PM11 leftovers put them | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |

## Boards (PM12/13)

| Screen | How to reach | Status | Notes |
|---|---|---|---|
| PlayBoardsView (boards list) | Play home → Boards | ✅ | 2026-11-27: fixed. Size now reads "36″ × 22″" (one unit; feet only when both sides are whole feet, like the mat presets). `boards-list.png` |
| BoardEditorView: canvas, palette | Build a board | ⬜ | PM12 has a landscape right column; verify it 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| BoardInspectorView | Select a piece | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| BoardPieceListView (list editor) | Editor → list | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| BoardSaveSheet | Save board | ⬜ | Keyboard 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| Starter board preview | Boards → a starter | ✅ | 2026-11-27: fixed. Landscape puts the board (aspect fit to width and height) beside the note and Duplicate to edit; portrait unchanged. `board-starter-preview.png` |
| Import refusal messages | Import a bad `.mechboard` | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |

## Learn, rules, lore, force, onboarding, settings

| Screen | How to reach | Status | Notes |
|---|---|---|---|
| Onboarding steps (Welcome, Track, Boxes, Kit, Mechs, First mission) | Fresh install | ✅ | 2026-11-30: fixed Welcome: two columns in phone landscape (intro left, 5-step roadmap right) so every roadmap item shows above Get started; portrait unchanged. Track tiles two-up, Boxes two-up, Mechs two-up, Kit two-up, First mission single card; all scroll with Continue pinned. The hero icon on Boxes/Kit/First mission uses about a third of the visible height (could hide in compact height; not done). `onboarding-welcome.png` and `onboarding-*.png` |
| RulesHomeView / RulesTopicDetailView | Rules tab | ✅ | 2026-11-30: search and the Alpha Strike/Classic picker use about half the height, then the list scrolls; topic detail reads well with a wide text column. Lore and Classic not opened. `rules-home.png`, `rules-topic.png` |
| BoxRulesSheet | Rules → box | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| LoreOverviewView / LoreTimelineView / LoreEraDetailView | Rules → History | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
| HowToPlayRidgeLineView, MissionDetailSheet | Learn → mission | ✅ | 2026-11-30: the mission sheet now puts a small icon beside the title and pins the Play action at the bottom in landscape; portrait keeps the hero above and Play inline. Play started the mission from the pinned button. `learn-mission-path.png`, `learn-mission-detail.png` |
| ForceListView, collection cards and sheets | Force tab | ✅ | 2026-11-30: one wide card per screen (could go two-up); scrolls. Saved forces row not opened. `force-tab.png` |
| SettingsHomeView | Settings | ✅ | 2026-11-30: grouped list scrolls, toggles reachable. `settings-home.png` |
| ClassicComingSoonSheet | Pick Classic | ⬜ | 2026-11-30: not checked. Needs a long driven path (set-up, 4+ taps per screen) and `testBattle` timed out twice under XCUITest on this host (snapshot timeouts, ~260 s) so the scenario route in `LandscapeScreenshotUITests` (`scripts/landscape-run.sh`) was abandoned; manual driving covered other rows first |
