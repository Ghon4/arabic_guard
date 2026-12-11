## 0.3.0

- Adds `--fix` to the command line: every matching literal the fold changes is
  rewritten in its folded form, in the file, and reported with its place and
  what it says now. Every copy of a literal is rewritten, nothing else in the
  file moves, and a second run finds nothing, because the fold is idempotent.
- `--fix` reports as text only. `--format sarif` or `--format json` with
  `--fix` exits 2 instead of writing a report that says nothing about the files
  the run just changed, and after a fix the exit code describes the package as
  it now sits on disk.
- Adds `fixSource`, `FixedSource` and `FixEdit` to `check.dart`, so a script
  can rewrite a string the way the command line does, and `foldedLiteralSource`
  for the source text of a folded value.

## 0.2.0

- Adds `check.dart`: a scanner that finds the guard's literals in Dart source
  and reports each one a fold would change, and `buildSarif` for code scanning.
- Adds `bin/arabic_guard.dart`, a command line with text, JSON and SARIF
  output, a non-zero exit for CI, and a `--fold` flag or `arabic_guard.yaml`
  for the fold to check against.
- Adds `adapters.dart`: `arabicTextSearchFold`, `nassFold`, `dartArabicFold`
  and `foldingFrom`, so the guard can check against the normaliser you already
  run. None of those libraries is a dependency.
- Adds `describeCharacter` and `nameOfCodePoint`, so a message can say
  `"ـ" (U+0640 TATWEEL)` instead of a character you cannot see.
- Adds `action.yml`, a GitHub Action that runs the check and uploads the SARIF.

## 0.1.0

- First release.
- `Fold` with ten rules: digits, tatweel, harakat, alef, alef maqsura, teh marbuta, zero-width, Persian letters, hamza forms and lam-alef ligatures. Presets `Fold.strict`, `Fold.loose`, `Fold.all`, `Fold.digitsOnly` and `Fold.none`.
- `CustomFold` wraps your own normaliser, so the guard checks against the fold you actually run.
- `MatchingLiteral` to declare the strings your code matches Arabic text against.
- `audit` and `auditText` report every character a fold would change, and every pair of literals that fold to the same key. A custom fold is probed character by character, with a whole-literal fallback when it only changes several characters together.
- `allLiteralsFoldStable` and `foldStable` matchers for `package:test` and `package:flutter_test`.
