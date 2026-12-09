## 0.1.0

- First release.
- `fold_literal`: reports a `MatchingLiteral('...')`, or a literal listed in
  `allLiteralsFoldStable([...])` or passed to `foldStable(...)`, when the
  configured fold would change a character in it. The message names the
  character, the rule and the literal to write instead.
- A quick fix that rewrites the literal in its folded form.
- Reads the fold from `arabic_guard.yaml` at the package root, defaulting to
  `strict`.
