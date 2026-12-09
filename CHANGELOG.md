## 0.1.0

- First release.
- `Fold` with the digits, tatweel, harakat, alef, alef maqsura and teh marbuta rules, plus `Fold.strict`, `Fold.loose` and `Fold.digitsOnly`.
- `MatchingLiteral` to declare the strings your code matches Arabic text against.
- `audit` and `auditText` report every character a fold would change, and every pair of literals that fold to the same key.
- `allLiteralsFoldStable` and `foldStable` matchers for `package:test` and `package:flutter_test`.
