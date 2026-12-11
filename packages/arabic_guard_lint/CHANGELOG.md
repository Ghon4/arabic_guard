## 0.1.2

- Widens the `arabic_guard` constraint to `>=0.2.0 <0.4.0`, so a project that
  uses the lint and the guard together resolves with either version instead of
  being pinned to 0.2.x. No code change.
- Moves the plugin into `lib/arabic_guard_lint.dart` so the package's entry
  library carries the package name. `lib/main.dart` stays as the file the
  analysis server imports and re-exports it, so enabling the plugin is
  unchanged.

## 0.1.0

- First release.
- `fold_literal`: reports a `MatchingLiteral('...')`, or a literal listed in
  `allLiteralsFoldStable([...])` or passed to `foldStable(...)`, when the
  configured fold would change a character in it. The message names the
  character, the rule and the literal to write instead.
- A quick fix that rewrites the literal in its folded form.
- Reads the fold from `arabic_guard.yaml` at the package root, defaulting to
  `strict`.
