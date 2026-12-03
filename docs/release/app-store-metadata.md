# Mech Buddy 1.0.0 — App Store listing

Draft for App Store Connect. Owner approves before paste. Not uploaded.

The copy matches a normal Release build. Since 2026-12-02 all of Alpha Strike play ships: pickup games for two to four sides, objectives, the board builder, the solo bot, saved forces, and hand-entered cards. Classic play, live Master Unit List lookups, and the tip jar stay off.

Name stays **Mech Buddy**. BattleTech and Alpha Strike appear only in the description, with the same disclaimer as the app.

## Paste into Connect

| Field | Value |
|-------|--------|
| Name | Mech Buddy |
| Subtitle | Turns, shots, and damage |
| Primary category | Games |
| Secondary category | Board |
| Age rating | 9+ |
| Age answers | Infrequent cartoon or fantasy violence (armor damage and wrecks). No gore, no browser, no user-generated public content. Not the Kids category. |
| Privacy nutrition | Data Not Collected |
| Copyright | 2026 Jacob Rozell |
| Privacy URL | https://jacobrozell.github.io/Mech-Buddy/privacy.html |
| Support URL | https://jacobrozell.github.io/Mech-Buddy/support.html |
| Marketing URL | https://jacobrozell.github.io/Mech-Buddy/ |

Promotional text (170):

```
Unofficial tableside helper. You bring the miniatures and the dice. Mech Buddy keeps the turn, solves the shot, and tracks the damage.
```

Keywords (100, no trademarked names):

```
tabletop,miniatures,dice,wargame,hotseat,mech,record,damage,armor,initiative,crits
```

Description:

```
Mech Buddy sits on the table next to your miniatures. It keeps the turn, walks each phase, does the shooting math, and tracks armor, structure, and critical hits. You roll the dice. One phone, passed around the table.

This is an unofficial fan-made helper. It is not affiliated with the owners of BattleTech or Alpha Strike. Those names are trademarks of their respective owners. You need the physical game: miniatures, a map, and the rulebook. Mech Buddy does not replace them.

What you can play
- Ridge Line, Broken Ground, Running Hot, Close Quarters, and Full Lances
- The box scenarios Meet and Greet and Clash of Steel
- A short Ridge Line briefing on movement and Skill. The shot solver explains woods and cover
- The Alpha Strike box roster when that is the box you own
- Pickup games for two to four sides, with teams, objectives, and an optional solo opponent
- Lay out your table's terrain, or play on a mat or mapsheets
- Rules in plain language, with page numbers from the Alpha Strike Box Set Quick-Start Rulebook (3rd printing)

Your collection
- Mark the boxes and force packs you own
- Add any mini by typing the numbers from its card. Your cards stay on your device
- Save a force and load it for the next game

Classic BattleTech is listed as coming soon. It is not playable in this version.

How a turn works
Enter each side's initiative, move in order, solve a shot, enter your 2D6, and apply the damage. Real dice are the default. You can let the app roll instead.

Offline
No account. No ads. No analytics. Saved games stay on your device.

Page numbers point at the Alpha Strike Box Set Quick-Start Rulebook, 3rd printing. A free Quick-Start PDF is at battletech.com/downloads.
```

What’s New:

```
First release. Play the Alpha Strike training missions and box scenarios, or set up a pickup game for two to four sides with your own minis. Track the boxes you own, and add any mini from its card. One phone, your dice, no account.
```

## Notes for Review

```
No login and no demo account. This is an unofficial fan helper. It does not include the rulebook PDF or the miniatures.

On first launch, pick the boxes you own, or None yet, and finish the short intro. Then choose Ridge Line and start the battle. Physical dice are the default. On a dice step, "Let the app roll" rolls inside the app.

The Play tab is the mission path: Ridge Line, Broken Ground, Running Hot, Close Quarters, Full Lances, then Meet and Greet and Clash of Steel. Classic is a Coming soon row and cannot be played.

Play also has New game: pick sides, Size, forces from the boxes you own, and optional objectives, terrain, and a solo opponent. On the Force tab, Add a mini saves a card the player types from their own printed card. Nothing is uploaded.

Privacy, support, and accessibility:
https://jacobrozell.github.io/Mech-Buddy/privacy.html
https://jacobrozell.github.io/Mech-Buddy/support.html
https://jacobrozell.github.io/Mech-Buddy/accessibility.html

Privacy nutrition is Data Not Collected. No tracking, analytics, or ads. Encryption is exempt (ITSAppUsesNonExemptEncryption = false). Minimum iOS is 26.
```

## Screenshots still to take

iPhone 6.9" and iPad 13", light and dark. Capture by hand on a Release build. `-ui_testing`, `-reset_state`, and `-skip_onboarding` are compiled out of Release (`LaunchArguments.contains` is debug-only). The Play-setup, board, and four-side images under `docs/screenshots/` show shipping screens now, but retake them on the current build.

1. Mission path with Ridge Line
2. Pickup game setup with four sides
3. Battle during movement
4. Shot solver with the target number, including woods and cover
5. Your collection with Add a mini
6. Victory

Save PNGs under `docs/release/screenshots/` only if they should live in git.

## Before submit

- [ ] Owner approves this copy, including the trademark sentence
- [ ] Paste into App Store Connect (not done from the repo)
- [ ] Age rating questionnaire and Data Not Collected label
- [ ] Publish `docs/` so the three URLs return 200
- [ ] Screenshots from the Release binary
