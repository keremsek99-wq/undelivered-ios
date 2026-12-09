# Undelivered

**A sack of letters, 47 years late.** Larkhaven Post Office closed in 1979; in 2026 a sack of
letters that were never delivered turns up behind a wall. Each letter is a word-grouping puzzle:
sort 16 cards into 4 groups of 4. Every group you seal restores one line of the letter. Seal all
four and the letter is delivered, and you see what happens on the doorstep today.

Working name. Concept, example letters and the go/no-go gate (05.01.2027) live in the concept doc.

| Path | What |
| --- | --- |
| `Undelivered/` | SwiftUI app (iOS 17). XcodeGen: `xcodegen generate` |
| `Undelivered/Core/` | `Letter` model and pack loader, `Board` (rules), progress store, haptics |
| `Undelivered/Views/` | Home (the sack), prologue, letter table, delivered letter, shared pieces |
| `Undelivered/Services/` | TelemetryDeck analytics (off until an app id is set) |
| `Undelivered/Resources/letters.json` | The letters, in play order |
| `UndeliveredTests/` | Rules, saved runs, every bundled letter plays through and has one split |
| `pipeline/check_letters.py` | Letter checker: exactly one split (runs in `checks.yml` on Linux) |
| `pipeline/audit_letters.py` | Flags near-misses nobody declared in pattern and hidden-word groups |

## Rules

- 16 cards, 4 hidden groups, 4 stamps. Pick four, tap **Seal**.
- Right: the group's line comes back in the letter. Wrong: one stamp goes.
  Three of four right shows "One away…". The same wrong four twice costs nothing.
- Out of stamps: take a spare stamp (placeholder for a rewarded ad) or start the letter again.
- Chapter 2 adds ink blots: some cards show `P__RL` until another group is sealed.

## Letters

Each group has an `id`, a `title` (the category), a `tier` (1 plain, 2 near-miss, 3 pattern such
as `SHORT ___`, 4 wordplay), four `cards` and the `line` it restores. `alsoFits` lists near-miss
cards: the other groups a fair player could argue for.

```
python3 pipeline/check_letters.py            # every letter must have exactly one split
python3 pipeline/check_letters.py --selftest # the checker must reject five broken letters
python3 pipeline/audit_letters.py           # hunts near-misses nobody declared (pip install english-words)
```

The checker counts every way to place the cards (each card in its own group or an `alsoFits`
group, four per group). Anything other than exactly one fails. It also enforces: no near-misses
before chapter 1 letter 6, at most two per letter, lines of one or two sentences, blots cleared
by another group.

## Run

```
xcodegen generate && open Undelivered.xcodeproj
```

Debug launch arguments: `-seedState empty|sample`,
`-screen home|prologue|letter|midway|oneaway|outofstamps|delivered`, `-letter c1-06`,
`-solve box,xmas` (groups sealed before the shot).

CI (`build.yml`) builds, runs the unit tests and pushes simulator screenshots to the
`ci-screenshots` branch. `checks.yml` validates the letters. `testflight.yml` uploads a build once
the repo secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` exist (same values as Purl).
Bundle id `com.keremsekerci.undelivered` and the App Store Connect record
"Undelivered: Word Puzzle" (SKU `undelivered-ios`) are registered.

## Not in this build

No ads, no purchases, no Game Center: monetization waits for the 05.01.2027 gate.
Letters: chapter 1 complete (20), chapter 2 letter 1. Still to come: the daily postcard, the Larkhaven map.
Analytics: TelemetryDeck app "Undelivered" (`TELEMETRYDECK_APP_ID` in `project.yml`); off in CI and tests.

## License

The source is public so the work can be followed; it is **not** open source.
© 2026 Kerem Sekerci. All rights reserved.
