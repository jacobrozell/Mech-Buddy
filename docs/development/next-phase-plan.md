# Mech Buddy — next phase plan

Created 2026-11-30 from `main` at `88fb8e0` (PM0–PM13 and the PM10 release pass done). Read [AGENTS.md](../../AGENTS.md) and [STATUS.md](../STATUS.md) first.

Owner's order: **1. map builder polish, 2. more terrain, 3. solo bot, 4. remaining book scenarios, 5. BattleTech: Aces** as its own mode in Play.

## Rules for this work

- Alpha Strike only; Classic stays Coming soon.
- Every rule cites its book and page. Quick-Start rules stay untagged; Commander's Edition rules are tagged **[CE]**; anything the books don't say is **[HOUSE]**.
- **Don't write rules from memory.** CE terrain and Aces need their books in `ongoing/` first (neither is there on 2026-11-30). Write a rules intake before any code, like [clash-of-steel-rules-intake.md](../game-modes/alpha-strike/clash-of-steel-rules-intake.md).
- Never rename or remove an accessibility identifier. Every canvas action keeps a non-drag path (inspector, Pieces list, VoiceOver actions).
- `BoardLayout` drops unknown piece kinds on decode, so new kinds don't break old boards or files. Keep `currentSchemaVersion` at 1 for optional additions.
- SwiftData: `SchemaV2` hasn't shipped. If TestFlight build 4 ships it first, new tables go in `SchemaV3` with a migration test.
- Flags: boards stay behind `playBoards`. New flags: `playSoloBot`, `playAces`. All off in Release until table-tested.

## 1. Map builder polish (flag `playBoards`)

**Status 2026-11-30:** items 1–6 built on `feature/map-ux-polish`; item 7 done for the editor, inspector and Pieces list (save sheet and battle Board sheet still unchecked). Differences from the list below: Add mapsheet lives in Board options only and opens a searchable picker (348 catalog maps are too many for a menu); the portrait strip separates groups with dividers and VoiceOver group labels instead of filter pills; a tapped-in piece goes to the nearest open spot to the centre instead of stacking; in phone landscape a selection swaps the palette column for the inspector. From "Later": **Random terrain** is built (Board options, `as.board.random`; `BoardRandom` follows the p. 8 bands for two sides, one undo step), and a `.mechboard` opened from Files, Mail or AirDrop is saved to your boards (`CFBundleDocumentTypes` plus `onOpenURL`; needs a device check, since a simulator can't hand the app a file). Board buildings as scenario buildings is built: the Rules step offers **Use the board's N buildings** (`as.play.setup.buildings.fromBoard`). Still open: the save sheet and battle Board sheet landscape rows, and the device and VoiceOver pass.

1. **New board from the Boards list.** A **New board** button (`as.play.board.new`) in `PlayBoardsView`: pick a table size (3′ × 4′, 4′ × 4′, 4′ × 6′, custom 12–96″), then open `BoardEditorView` on a new saved board. Today a board can only start from Play setup or by duplicating a starter.
2. **Selection bar on iPhone portrait.** Tapping a piece opens the inspector sheet, which covers the canvas. Show a small bar instead (Turn −15°, Turn +15°, Duplicate, Bring to front, Send to back, Details, Delete); **Details** opens the inspector. `BoardBuilderUITests` and `BoardFollowupUITests` expect the inspector after selecting, so update them in the same change.
3. **Layer order.** `BoardEditor` gets bring-to-front and send-to-back, each one undo step. Draw order is array order, so this is a move in `features`.
4. **Shape toggle.** Inspector picker Round / Rectangle for woods, hill, water, rough and rubble (`Feature.shape` already exists).
5. **Mapsheets in the builder.** Add a sheet from owned maps or the catalog (Board options and the Pieces list), remove one from the sheet inspector. Undoable.
6. **Palette groups.** Natural, Buildings, Markers (and Hazards when section 2 adds them). Filter pills on the portrait strip; section headers in the landscape and iPad column.
7. **Landscape check.** The five unchecked board rows in [landscape-checklist.md](../landscape-checklist.md): editor, inspector, Pieces list, save sheet, battle Board sheet.

Later in this section: random board (p. 8 bands and choice count), opening a `.mechboard` from Files or AirDrop (`CFBundleDocumentTypes` and `onOpenURL`), a Rules-step switch that uses a board's buildings as scenario buildings, and the device and VoiceOver pass before turning `playBoards` on.

Tests: unit for layer order, sheet add/remove and undo; UI for New board, the selection bar and sheet add/remove.

## 2. More terrain

**Blocked on the Commander's Edition rulebook in `ongoing/`.** Then write `docs/game-modes/alpha-strike/ce-terrain-rules-intake.md` with each piece's movement, line of sight, attack effect and page.

Candidates to confirm against the book: heavy woods (as a property on woods, not a new kind), water deeper than 1″ (the existing `level` field), road, bridge, swamp or mud, crater, cliff, bunker. Only add what the book defines.

Work:
- New `FeatureKind` cases or properties; palette entries in `as-terrain-palette.json` with a **[CE]** badge; `BoardRules` names, spoken text, summary and choice counting.
- `BoardDrawing`: each new kind gets its own pattern so kinds are told apart without colour (the rule in PlayModeSpec § 9.6). Show heights and depths on the piece when there's room.
- Tests: every mission layout still decodes and re-encodes the same; new kinds round-trip; an older build's decoder drops them without failing.

## 3. Solo bot (flag `playSoloBot`)

The minis are on the real table and the app doesn't know where they are. The bot decides; the player moves its minis and tells the app what it can't see (range, cover, line of sight).

One difficulty first, **Standard**. All choices come from one `BotTuning` value, so tuning and later difficulties change numbers, not code.

1. **Domain** (`Domain/Engines/AlphaStrike/Bot/`, pure and unit-tested):
   - `BotTuning`: aggression, focus fire, finishing bonus, cover preference, heat limit, highest target number worth overheating for.
   - `BotRole` from the card: scout (fast or high TMM), sniper (long damage), brawler (short damage), heavy anchor (Size 3–4).
   - Movement: a one-line order per 'Mech ("Close to short range of the Shadow Hawk, end in woods if you can"), and the move mode. Shut down stays put; Forced Withdrawal heads home; hot 'Mechs stand still unless a kill is on.
   - Combat: targets ranked (damaged first, then kills, then threat). **No line of sight, next target** moves down the list. Overheat only when the target number is good and it can't shut the bot down.
   - Objectives: scouts go for tokens and edges when the game has an objective.
2. **Setup:** each side is You or Bot (`as.play.setup.side.<id>.bot`). `MatchSide` gets an optional `controller` field that decodes old saves as human.
3. **Battle:** a Bot order card in Movement; a short shot flow for bot attacks (target, range and conditions, roll, apply). Keep it to one tap per bot 'Mech in Movement and two or three in Combat.
4. **Event log:** each bot choice and why, for tuning.
5. **Tune:** play 3–5 games, read the log, adjust `BotTuning.standard`. Then add easier and harder presets. Learn missions get "play against the bot" after that.

**Status (branch `feature/solo-bot`):** steps 1–4 done. The domain is `SoloBot.swift` with `MatchSession.botMoveOrder` and `botTarget`. Setup has the toggle (one-player sides only, and one side stays human). In Movement, the bot's card shows its order, with **Done** (`as.battle.bot.move.done`) to record it. Its shot opens on the bot's target, with the app rolling and the overheat set. Screens are in `docs/screenshots/solo-bot/`. The no-line-of-sight fallback is the player tapping **Change target**. The event log gets a "Bot:" line for each bot move and shot, with why, and notes when the player overrules a move or picks another target. Next: tuning games (step 5), then turning `playSoloBot` on.

Tests: role from each checked card; orders for healthy, hot, shut-down, withdrawing and objective cases; target order and the no-line-of-sight fallback; overheat never shuts the bot down; old saves decode; one UI test of a full bot turn.

## 4. Remaining book scenarios

From [book-scenarios.md](../game-modes/book-scenarios.md). The Alpha Strike box's two (Meet and Greet, Clash of Steel) and the six objectives are built. Left: A Game of Armored Combat pp. 45–48 and Essentials pp. 9–10. These are Classic scenarios; Alpha Strike versions are **[HOUSE]** adaptations until Classic ships, and every conversion (starting damage, hexes to inches) is listed in the scenario's notes.

New rules, built once in Domain so Classic can reuse them:
- starting damage
- winning by leaving a chosen edge
- an initiative modifier per side, and winning initiative on turn 1
- 'Mechs that enter on a later turn
- carrying survivors and their damage into the next game (the campaign link)

Scenarios, in a new section of the mission path. Classic loadouts and the Essentials force lines are in [remaining-scenarios-sources.md](../game-modes/remaining-scenarios-sources.md) (Sarna, 2026-12-01). Those pages do not include Alpha Strike card numbers, so the unchecked faces stay unchecked.
1. **Final Exam** (pp. 45–46): mirrored 4 vs 4. All four cards checked (CPLT-C1, LCT-1V, COM-2D, SHD-2H). The second roster still needs Alpha Strike numbers for TDR-5SE, WVR-6R, COM-3A, GRF-1N, and LCT-1E. Sarna confirms each of those is a printed card back in the A Game of Armored Combat box. The library has no GRF-1N face yet.
2. **Trial by Fire** (pp. 46–47): damaged BLR-1G against WVR-6M, LCT-1V, and COM-3A; break out east. **COM-3A is unchecked.** Its Classic loadout is in the sources note. Chase variation.
3. **Divide and Conquer** (pp. 47–48): split defender with −2 initiative. **CPLT-K2, TDR-5SE, COM-3A, and GRF-1N are unchecked.** Classic loadouts are in the sources note. Campaign link from Final Exam.
4. **Essentials Breakthrough** (pp. 9–10): the printed force line is one attacker, TDR-5S, against CN9-A and RFL-3N. The victory sentence says “both attackers” and does not name the second. Play the printed line until the owner adds one.

Planetary conditions (Full Moon Night, Strong Gale, p. 48) are Classic numbers; an Alpha Strike version needs an owner decision on the conversion before it's built.

## 5. BattleTech: Aces (flag `playAces`)

A separate mode in Play, using the Alpha Strike battle screens. **Blocked on the Aces rulebook in `ongoing/`**; start with `docs/game-modes/alpha-strike/aces-rules-intake.md` (turn order, how the enemy acts, solo and co-op, campaign bookkeeping). The app tracks card draws and results; it never reprints card text.

Likely reuse: the bot's short shot flow for enemy attacks, team controller tags for co-op, boards for maps, and section 4's reinforcements and campaign carry-over. A saved Aces campaign is a new SwiftData table.

## How to work

- One feature branch per section (`feature/map-ux-polish`, …). Run `xcodegen generate` after adding files.
- Unit: `xcodebuild -scheme MechBuddyCI -destination 'platform=iOS Simulator,name=iPhone 17' test`
- UI: `-scheme MechBuddyUI`, iPhone 17 or larger (17e fails some tests), `-only-testing:` while iterating.
- Landscape shots: `scripts/landscape-run.sh` or `xcrun simctl io <udid> screenshot`.
- When a section lands, update [STATUS.md](../STATUS.md), [FUTURE-PLAN.md](../FUTURE-PLAN.md) and this file.

## Owner questions

- Add the Commander's Edition and Aces rulebooks to `ongoing/` (blocks sections 2 and 5).
- Check the unchecked AGOAC cards on the MUL (blocks Alpha Strike builds of section 4). Sarna was read 2026-12-01 and has the Classic loadouts only. See [remaining-scenarios-sources.md](../game-modes/remaining-scenarios-sources.md).
- ~~Bot dice~~: the app always rolls for the bot (owner, 2026-11-30).
- Planetary conditions in Alpha Strike: convert them, or keep them for Classic?
