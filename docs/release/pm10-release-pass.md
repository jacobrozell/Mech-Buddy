# PM10 release pass

Branch `feature/pm10-release-pass` (from `main` 41295e6), 2026-11-30. Spec: [PlayModeSpec § 19](../../specs/features/PlayModeSpec.md) (PM10). No release flag was flipped. `docs/STATUS.md` was not edited.

## 1. Accessibility audit

### How it was done

`Tests/UI/AccessibilityAuditUITests.swift` runs `XCUIApplication.performAccessibilityAudit` (iOS 17+) on:

| Group | Screens | Variants |
|---|---|---|
| Play home, setup steps 1 to 6 (4 sides), unit picker, Forces with units | portrait | default, dark, largest accessibility size (AX5, `AccessibilityXXXL`, 2 sides) |
| Same, setup 1 to 3 and the unit picker | landscape | AX5 |
| Battle: table setup, Combat with 4 sides and the VP strip, Score step | portrait | default |
| Battle: Combat with 2 sides | portrait | dark |
| Boards list, board editor (canvas), Pieces list, Battlefield step with the board section | portrait | default |
| Boards list | landscape | AX5 |
| Card entry, saved forces sheet, Force tab collection, Rules home, Lore overview | portrait | default |

The filter lives in one place in the test file (`isKnownFalsePositive`, `reportOnly`) with a reason per entry. Summary:

- **Fails the test:** `.sufficientElementDescription` (missing or weak labels), `.elementDetection`, `.hitRegion` (targets under 44 pt), `.trait`, `.action`.
- **Report only** (attached to the run, appended to `$PM10_AUDIT_DIR/audit.txt`, never fail): `.contrast`, `.dynamicType`, `.textClipped`. They are screenshot heuristics; on iOS 26 they flag glass navigation-bar buttons, the capped chrome below, and "nearly passed" borderline text.
- **Ignored:** the board canvas and its handles (a drawing; pieces have labels and VoiceOver actions, and the Pieces list is the text-size twin), labels painted inside layout drawings, system navigation-bar buttons, issues with no element.
- Run it as a report: `TEST_RUNNER_PM10_AUDIT_STRICT=0`, plus `TEST_RUNNER_PM10_AUDIT_DIR=<dir>` and `TEST_RUNNER_PM10_SHOT_DIR=<dir>` for a screenshot per audit.
- `testSetupStepsLargestTextLandscape` also asserts the setup scroll area keeps at least a quarter of the screen height.

Result: every strict category passes on every screen above. Labels, hints and traits found by the audit were already in place (unit rows, side pickers, step dots, objective chips, board pieces and VoiceOver actions all carry labels).

### Fixes made

1. **Play setup in landscape at accessibility sizes** (the known problem). Step strip drops its "3 of 6 · Forces" line there (the nav bar already names the step; the dots stay, 24 pt tall), the dock's Continue label stops at Accessibility 1 with tighter padding. Continue now sits at the bottom of a 402 pt screen at 50 pt tall and the page keeps most of the screen. Portrait and normal-size landscape are unchanged. (`PlaySetupFlowView.swift`)
2. **Step dots speak their state.** Value "Current step" / "Done", hint "Goes back to this step" on finished steps. Label and identifiers unchanged.
3. **Tint contrast in light mode.** The app-wide tint was the amber `brand.signal` (about 2.9:1 on white), used for every text button (Cancel, Done, Load a saved force, Mark mini...). New token `TMColor.signalText` (`brand.signal.text`): 5.5:1 light, 7.9:1 with Increase Contrast, identical to the old colour in dark mode. It is the root tint only. Gold fills and their dark labels (Continue, Start battle) keep `signal`. Visible change: text buttons are a darker amber-brown in light mode.
4. **Forces side picker with 4 sides.** Count was touching the border; cells get horizontal and vertical padding and the name may shrink to 75% with 3 or 4 sides. At AX5 the badge no longer overflows its cell.

### Findings left (owner or later)

Report-only items; none blocks a build, each is worth a look on a device.

- **Capped chrome.** The objective strip, battle header, dock and unit focus sheet stop at Accessibility 2 on purpose (four rosters have to fit). The audit lists them as "partially unsupported". Larger sizes read the same as AX2 there.
- **Setup at AX5 portrait** needs a lot of scrolling: the side picker stacks vertically and the Add button sits below the fold. Works, long. The Continue dock hides the last scroll position unless you scroll a little further (scroll bottom margin exists).
- **Unit picker at AX5 landscape**: search, filters and card entry fill the screen; results need scrolling. Usable, not pleasant. The UI test stops after auditing the picker there.
- **Contrast "failed" reports** remain on secondary text over card fills (for example "250 PV left", footnotes) and on glass buttons; "nearly passed" is common for `.secondary` eyebrows. Needs a hand check with Increase Contrast on a device, as do the new side C and D colours in dark mode (checked by number in PM7, 5.5:1 or better).
- **Board canvas** was not exercised with VoiceOver on a device (pieces have labels and rotate/resize actions in code and the Pieces list is the accessible path). Needs one real VoiceOver pass.
- **iPad** and Increase Contrast were not run (no iPad simulator allowed in this pass; Increase Contrast is covered only by the colour values above).
- Icon-only controls (`as.battle.eventLog`, scenario shield, filters) have labels; the audit found nothing missing.

### Test results (branch tip, iPhone 17 simulator)

- Unit, scheme `MechBuddyCI`: "Test run with 762 tests in 134 suites passed".
- UI, scheme `MechBuddyUI`: 54 tests, 6 skipped (the landscape screenshot scenarios, which need `TEST_RUNNER_LANDSCAPE_DIR`), 0 failures. That includes the 9 new audit tests.

## 2. Release-flag readiness

Flags are in `Support/Release/ReleaseSurface.swift`. All four are off in Release and turn on with the `-enable_full_product_surface` launch argument (the only debug argument still honoured in Release; the others are `#if DEBUG`). To ship any of them the owner changes `isEnabled`.

### playMode (Learn | Play tabs, pickup game, teams, saved forces, card entry, Battlefield Support option, Find the Target)

- **Built:** PM3 to PM6, PM9, PM11 slices: five tabs, Play home, six setup steps, budget and PV math, unit picker from collection and library, mat or mapsheets, rules toggles, dice, teams (1 v 2, 2 v 2, 1 v 3), standings, Play again, draft and last setup, SchemaV2 with saved forces and hand-entered cards.
- **Tested:** `PlayModeShellUITests` (2), `PlayModePickupUITests` (2), `PlayModeSavedForcesUITests`, `PlayPM11LeftoversUITests` (7), unit suites `PlayModeShellTests`, `PlayPickupTests`, `PlayTeamsTests`, `SavedForcesTests`, `PlayModeDomainTests`, `PlayFlowAppTests`, `PlayPolishSeamTests`, V1 to V2 migration on a real store; accessibility audit above.
- **Gaps:** 222 card faces unchecked (cannot be played; hand entry covers them), Clash of Steel flows in battle checked only in the domain, no table test of a full Play game, setup is long at AX5.
- **Recommendation: ship on** for TestFlight build 4 (internal and testers), after one owner 1 v 1 table game. Keep the public release decision until that game is played.

### playModeMultiSide (three and four sides, [HOUSE] rules)

- **Built:** side C and D styles, N-side initiative and movement, any-enemy targets, concede, sides going out, standings, house-rules sheet and Rules topic.
- **Tested:** `MultiSideTests`, `PlayModeMultiSideUITests` (2: four-side preset and roster fit; plus the objectives test uses 4 sides), the audit's 4-side battle.
- **Gaps:** the spec's owner table test of 1 v 1 v 1 v 1 is owed; house numbers have not been played; a game saved with 3 or more sides cannot be edited from its draft while this flag is off (it still resumes).
- **Recommendation: keep off** until the table test, then ship on with playMode. If TestFlight 4 is a table-test build, turn it on there.

### playObjectives (objective picker, Score step, VP strip, turn limit)

- **Built:** Raid, Control the Field, Destroy the Enemy, Hold the Fort, Breakthrough (plus Find the Target and per-side rolls under PM11), Roll for it, VP strip, Clan x 1.5, turn limit and tie-breaks.
- **Tested:** `PlayObjectivesTests`, `PlayObjectivesUITests` (2), `PlayPM11LeftoversTests`, audit of the VP strip and Score step with 4 sides.
- **Gaps:** the Score step has not been used at a table; objective copy is in Swift, not `as-objectives.json`; Find the Target numbers are house rules needing a check; a pre-PM8 3 to 4 side game says "the side that hit it" until a hit is recorded.
- **Recommendation: keep off** until the Score step is played once; then ship on (it defaults to last side standing, so on is low risk).

### playBoards (board builder, board presets, `.mechboard` share)

- **Built:** PM12 and PM13: canvas, palette, snap, rotate/resize/duplicate/undo, inspector and Pieces list, zones for 2 to 4 sides, mapsheets, presets (save, rename, duplicate, delete), starter boards, stretch to table, file share and import.
- **Tested:** `BoardLayoutTests`, `BoardPresetTests`, `BoardFollowupTests`, `BoardBuilderUITests` (4), `BoardFollowupUITests` (5), `BoardPresetsUITests` (3), audit of the Boards list, editor and Pieces list.
- **Gaps:** biggest new surface; canvas gestures and VoiceOver actions not checked on a device; only touch tested; `.mechboard` is exported as a type but the app registers no document type, so a file opens only through the in-app importer; buildings drawn on a board do not count as scenario buildings (owner question in STATUS).
- **Recommendation: keep off** for build 4. Ship in a later build after a device pass (VoiceOver on the editor, iPad layout).

## 3. Release hygiene

Checked on the Release build (`xcodebuild build -configuration Release`, simulator): **BUILD SUCCEEDED**.

| Item | Result |
|---|---|
| Version / build | 1.0.0 (3) in `project.yml` and the built Info.plist. todo.md plans upload of build 4: bump `CURRENT_PROJECT_VERSION` to 4 first (not done here, owner's upload decision). |
| Info.plist | Display name Mech Buddy, category games, `ITSAppUsesNonExemptEncryption` false, iPhone orientations portrait and both landscapes, iPad all four, launch screen from `LaunchBackground`. No usage-description strings are needed: no camera, photos, location, microphone, contacts, tracking. |
| Exported type | `com.jacobrozell.mechbuddy.board`, extension `mechboard`, conforms to `public.json`; present in the built plist. No `CFBundleDocumentTypes`, so Files and AirDrop will not hand a `.mechboard` to the app (import is in-app only). |
| Privacy manifest | `PrivacyInfo.xcprivacy` is in the bundle: no tracking, no collected data, `UserDefaults` reason CA92.1. The source uses no other required-reason API (no file timestamps, disk space, system boot time, active keyboards). `fileImporter` and `ShareLink` read user-picked files only. Re-check if a dependency is ever added (none now). |
| Debug launch arguments | `-ui_testing`, `-reset_state`, `-skip_onboarding`, `-open_rules`, `-open_mission`, `-debug_damage` are compiled out in Release (`#if DEBUG`; the strings are absent from the binary). `-enable_full_product_surface` is honoured in Release by design: it is the only way to see the flags; it can be passed only from an Xcode scheme or `devicectl`, not from a TestFlight install. Owner: confirm that is acceptable or gate it with `#if DEBUG`. |
| App icon / launch screen | `AppIcon.png` 1024 x 1024 RGB, no alpha, single-size icon set; `LaunchBackground` colour and `UILaunchScreen` present. |

### Compiler warnings (non-test, current `main` plus this branch)

All four came from recent work; none is a Swift 6 error.

1. `DesignSystem/Components/MiniDot.swift:43`: non-Sendable function value converted to `@isolated(any) @Sendable`.
2. `Domain/Support/BoardFollowups.swift:305`: trailing closure confusable with the statement body.
3. `Features/Battle/BattleHeader.swift:125`: `??` on a non-optional `SideId`.
4. `Features/PlayMode/PlaySetupRules.swift:15`: main-actor static `text(for:)` called from a nonisolated context.

Also: about 70 test-target warnings (UI tests calling XCUI APIs from nonisolated `setUp`, which this branch's new test file adds a few of) and SwiftLint style warnings (implicit optional initialization, trailing commas, vertical whitespace). Not fixed in this pass.

## 4. Owner decisions needed

1. **Flags.** Per section 2: playMode on for build 4; playModeMultiSide, playObjectives off until table-tested (or on if build 4 is the table-test build); playBoards off.
2. **TestFlight build 4.** Bump `CURRENT_PROJECT_VERSION` to 4, archive (`docs/release/todo.md` "Uploading a build"), upload from the Organizer.
3. **Table tests owed:** 1 v 1 pickup game; 1 v 1 v 1 v 1 (spec PM7); the Score step with an objective (PM8); Find the Target house numbers.
4. **Unchecked card faces:** 222 (19 original plus 203 from the products catalog), list in `docs/content/products-sources.md`. They cannot be played until checked against cards or the Master Unit List.
5. **`-enable_full_product_surface` in Release:** keep or gate to DEBUG.
6. **`.mechboard` document type:** register it (open from Files) or keep in-app import only.
7. Hand checks the agent could not do: VoiceOver on the board editor, Increase Contrast, iPad, a real device at AX5.
8. Existing open items in `docs/STATUS.md` section 4 (delete confirmations, buildings on boards, Coaching wording) are unchanged.

## 5. TestFlight checklist

- [ ] `project.yml`: build number 4, `xcodegen generate`.
- [ ] Decide flags (section 4), edit `ReleaseSurface.isEnabled`, rebuild.
- [ ] Unit (`MechBuddyCI`) and UI (`MechBuddyUI`) suites green on the exact commit.
- [ ] Release archive, `generic/platform=iOS`, upload via Organizer. Check export compliance prompt is skipped (key is set).
- [ ] Install on a phone: fresh install and an upgrade from build 3 (saved match and collection survive; SchemaV2 migrates).
- [ ] Play one 1 v 1 from setup to standings, quit midgame and resume, Play again.
- [ ] If multi-side or objectives are on: one 1 v 1 v 1 v 1 and one Control the Field game.
- [ ] Largest text size, portrait and landscape, Play setup; dark mode; VoiceOver through setup and one battle turn.
- [ ] Landscape table view on an iPhone.
- [ ] Settings: haptics, theme; Lore opens from the Rules tab.
- [ ] Note issues in `ongoing/play-<date>/NOTES.md`.
- [ ] App Store Connect: age rating, "Data Not Collected", GitHub Pages for privacy, support and accessibility (todo.md).
