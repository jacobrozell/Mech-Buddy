# Adding a unit that is not in the app

## Fixed 2026-12-02

All of Alpha Strike play now ships, including hand entry. The Force tab has **Add a mini** under Your collection. Saving it stores the card and adds one to Singles. The form is titled Add a mini. A typed name that the library knows shows a note and fills in tech (and Size when the card has it). Size reads `Size 4 · Assault`. Damage is one field (`5/5/5`, `0*` for minimal). Move takes `6j` and the error says the inch mark is optional. Problems show when you leave a field. Save scrolls to the first one and counts what's left. Specials has a label. The Master Unit List button names the unit and copies it for the site's Find a unit box. The site blocks scripted requests, so a search link could not be confirmed.

Still open: Save does not offer to put the mini in the match on screen. The unit picker's own entry still adds straight to that side.

Stone Rhino turned out to be in the library under its Clan name, Behemoth, with no numbers. Typing Behemoth finds it. Typing Stone Rhino does not, because the library has no alternate names.

## Walk

Walked 2026-12-02 on the iPhone 17 simulator. Debug build with `-enable_full_product_surface`, because the App Store build hides this. Tried Stone Rhino (Clan, Size 4): name, size, and tech stuck; Save then listed every empty number field. Number keystrokes from the simulator did not land in the number fields, so the card was not saved.

## What a player has to do

1. Force tab. It opens on the current match (Ridge Line roster), not on “add a unit.”
2. Scroll past both sides to **Saved forces** (`0 saved · 0 hand-entered cards`).
3. The sheet opens on “No saved forces yet. On the Forces step, choose Save this force.”
4. Second section: **Enter a card by hand**.
5. Fill the blank form and tap Save.
6. The card lands under **Your cards** in that same sheet. It does not join the roster on screen.
7. To put it on the table: Play setup, that side’s unit picker, **Your cards**.

There is a clearer door on the Play unit picker: “A mini with no card here? Type the numbers from its card.” Same form. Same flag.

A name the library already lists with blank stats is easier. Tapping that row opens this form with the name, size, and Clan/Inner Sphere filled in, and the row says “numbers not checked yet.” Stone Rhino has no row, so search finds nothing.

## Pain points

**The store build has no door.** Both entry points sit behind `playMode`, which Release leaves off. The Force tab a reviewer sees can add boxes you own. It cannot add one mini.

**The row is named for a different job.** “Saved forces” is how you file a lance you already built. The empty state talks about the Forces step. Hand entry is a second section on that sheet, three layers down (roster, sheet, form).

**The form is a blank record sheet.** Twelve fields, no picture of a card, page cites (“p. 35”, “p. 41”). Damage is three boxes instead of the printed `5/5/5`. The Move hint is `10"`, `10"j`, or `10"/6"j`. The inch mark is awkward to type. The parser also accepts `6j` and `10/6j`, and the error only shows the quoted forms.

**Clan copy doesn’t say what the toggle does here.** “Clan cards start at Skill 3 and pay for it (p. 35).” Size is a required menu (Size 1–4) with no light/medium/heavy/assault hint, and Save is blocked until it’s picked.

**Nothing looks wrong until Save.** Then every empty field grows a warning at once. The form stays where you were scrolled. On this walk the first warning sat under the nav bar, and PV, Move, and TMM were a scroll away. There is no “5 left” summary. VoiceOver gets the first message; the screen does not move to it.

**Empty number fields look filled.** Values are right-aligned, so the caret sits inside the placeholder (`0 to 30, or 0*`). PV, TMM, Armor, Structure, and Overheat use the number pad. Damage and Move use the punctuation keyboard so you can type `0*` and `j`. The star and the inch mark are a hunt on both. Specials is an unlabeled box (`ECM, EW, IF1 …`). Anything under 300 characters saves, including a typo.

**The Master Unit List link is the site home.** It does not search the name you already typed, and nothing comes back into the form. You retype every number. The footer under it is the one clear line: saved on this device, marked “Your numbers,” never uploaded.

**Save does not field the mini.** It files the card. Another trip through Play setup is required before it stands on a side. Games already started keep their own copy, so a fix later does not reach a match in progress.

## Better shape

- One action on the Force tab: **Add a mini**, next to **Add your boxes**. Same form, without the saved-forces detour.
- Show it in the shipping build. Hand entry types the player’s own card. It does not ship catalog stats.
- Prefill from a typed name when the library has that chassis with blank stats. For an unknown name, keep the blank form and say so.
- Lay the fields out like the card: one damage line (`5/5/5` or `0*`), move as `6j` with the inch mark optional, size labeled with the weight class.
- Validate as you leave a field, scroll to the first problem, and say how many are left.
- Search the Master Unit List for the name in the field. Still type the numbers by hand.
- After Save, offer **Add to this match** when a match is on screen.
