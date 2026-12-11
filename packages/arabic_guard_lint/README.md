# arabic_guard_lint

The editor half of [arabic_guard](https://pub.dev/packages/arabic_guard): it
flags a matching literal that the fold would change while you type, and offers
a quick fix that rewrites it.

This package pulls the Dart analyzer and the analysis server plugin API, which
is why it is a package of its own. The core `arabic_guard` package stays on
Dart 3.0 with one dependency. Add this one as a dev dependency.

## Install

```yaml
dev_dependencies:
  arabic_guard_lint: ^0.1.0
```

```yaml
# analysis_options.yaml, at the package root
plugins:
  arabic_guard_lint: ^0.1.0
```

Two lines, and the rule is on. Restart the analysis server after adding them.

A literal that carries a character the fold changes is reported where it is
written:

```
info - lib/phrases.dart:6:19 - This literal carries "ـ" (U+0640 TATWEEL), which
strict folding changes, so a folded input can never match it as written. Write
it as "والباقي؟". - fold_literal
```

## The quick fix

Put the cursor on the finding and apply the fix: the literal is rewritten in
its folded form, and the finding goes away because the literal now survives the
fold.

`dart fix --apply` does not pick this up. As of Dart 3.14 the bulk command only
applies the analyzer's own fixes, not one a plugin provides, so the quick fix
is not reachable from `dart fix`. For a whole package, `dart run arabic_guard .
--fix` rewrites the literals from the command line; in the editor, the quick
fix rewrites the one under the cursor.

## Choose the fold

The rule checks against `arabic_guard.yaml` at the package root, and defaults to
`strict`, the same default as `audit()`:

```yaml
# the fold your matching code applies
fold: loose
```

```yaml
# or name the rules yourself
rules:
  - digits
  - tatweel
  - alef
```

A name that does not exist is an error, not a silent fallback to the default.

## Turn it off

```yaml
plugins:
  arabic_guard_lint:
    version: ^0.1.0
    diagnostics:
      fold_literal: false
```

Or on one line, the way any other diagnostic is suppressed:

```dart
// ignore: arabic_guard_lint/fold_literal
```

## Requirements

Dart 3.13 or newer, because the analyzer plugin API needs it. If you are on an
older SDK, the command line in `arabic_guard` still works.
