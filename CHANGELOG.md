## 0.1.0

- First release.
- `Fold` with ten rules: digits, tatweel, harakat, alef, alef maqsura, teh marbuta, zero-width, Persian letters, hamza forms and lam-alef ligatures. Presets `Fold.strict`, `Fold.loose`, `Fold.all`, `Fold.digitsOnly` and `Fold.none`.
- `CustomFold` wraps your own normaliser, so the guard checks against the fold you actually run.
- `MatchingLiteral` to declare the strings your code matches Arabic text against.
- `audit` and `auditText` report every character a fold would change, and every pair of literals that fold to the same key. A custom fold is probed character by character, with a whole-literal fallback when it only changes several characters together.
- `allLiteralsFoldStable` and `foldStable` matchers for `package:test` and `package:flutter_test`.
