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
