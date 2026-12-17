# arabic_guard

Fails a test when an Arabic literal in your code carries a character your normaliser would fold, so the literal can never match a folded input.

[![tests](https://github.com/Ghon4/arabic_guard/actions/workflows/ci.yml/badge.svg)](https://github.com/Ghon4/arabic_guard/actions/workflows/ci.yml)

## The bug

I run an ordering bot for a grill restaurant in Egyptian Arabic. Before it matches a customer's message against anything, it normalises the message: Arabic-Indic digits to ASCII, tashkeel removed, `أ إ آ` to `ا`, `ة` to `ه`, `ى` to `ي`.

The normaliser ran on the message. The phrase lists were written by hand, in whatever spelling came out of the keyboard that day, and a phrase list written in the unfolded alphabet is silently dead: the comparison returns false and nothing else happens.

- A customer wrote `٢` and the entry said `٢`. Folding turned the message into `2`, the entry stayed `٢`, and the message fell through to "I did not understand".
- A customer wrote `والـباقي؟` with a tatweel in it, because that is how a phone keyboard types it. The normaliser did not remove tatweel, so the branch that answers "what is still unplaced" never fired. The fix was one line inside the matcher, `clipped.replace(/\u0640/g, '')`, a workaround for a character the normaliser should have handled.
- After the normaliser started folding `ى` to `ي`, patterns written in the old spelling kept passing review and kept missing.

None of the three threw. A comparison that returns false looks exactly like a comparison that is correct. Each one showed up as a customer message nobody answered, and cost an hour of reading logs to find a single character.

In the end I deleted the phrase lists that decided intent and moved that decision into a field the model fills, which removed the class of bug from that file. The literal lists that stayed needed something that fails when one of them is written in a spelling the fold changes. That is this package.

## Install

```yaml
dev_dependencies:
  arabic_guard: ^0.3.0
  test: ^1.25.0
```

It is a dev dependency. Nothing here runs in your app.

## The fold, and the literals

```dart
import 'package:arabic_guard/arabic_guard.dart';

Fold.strict.fold('عايز ٢ كمان');   // 'عايز 2 كمان'
Fold.strict.fold('مُحَمَّـــدٌ');    // 'محمد'
Fold.loose.fold('فاطمة');          // 'فاطمه'

const phrases = <MatchingLiteral>[
  MatchingLiteral('تمت الاضافة الي طلبك', name: 'added-to-order'),
  MatchingLiteral('والباقي؟', name: 'ask-for-more'),
];
```

A `MatchingLiteral` is a string your code matches Arabic text against: a phrase list entry, a map key, a switch case, a `RegExp` source. The `name` is where the literal lives, so a failure says that instead of printing a bare string.

The fold this came from is `Fold.loose`. In the bot it was two functions, one for the two digit sets and one that stripped tashkeel and folded `أ إ آ ٱ`, `ة` and `ى`. `Fold.strict` is the same fold without the `ة` to `ه` step, for apps that keep teh marbuta apart.

A list is only checked against the fold it is actually matched under. The checkout phrase list in the bot never folds letters, so it is checked with `Fold.digitsOnly` and comes back clean. Hand the guard the wrong fold and it reports things that were never wrong; that is the one judgement it cannot make for you.

## The test

```dart
import 'package:arabic_guard/arabic_guard.dart';
import 'package:test/test.dart';

void main() {
  test('every phrase survives the fold', () {
    final report = audit(phrases, fold: Fold.strict);
    expect(report.isClean, isTrue, reason: report.describe());
  });
}
```

Or the matcher, which prints the same thing on failure:

```dart
import 'package:arabic_guard/testing.dart';

expect(phrases, allLiteralsFoldStable());
```

## Your own normaliser

The rules above are what my bot did. Yours may do more, and the guard is only worth what it checks against, so wrap your own function and it is checked against the real thing:

```dart
final report = audit(
  phrases,
  fold: CustomFold(normalizeForMatch, name: 'app normaliser'),
);
```

Findings still name the literal, the index, the character and what it becomes. The guard folds each character on its own to find what changes; when your function only changes text across several characters, it folds the whole literal and points at the first place the result differs.

## What a failure looks like

Real output from `example/main.dart`, which declares literals the way they get written: typed by hand, on a phone:

```
added-to-order ("تمت الإضافة إلى طلبك"): "إ" at index 6 becomes "ا" under alef folding, so a folded input can never match this literal as written.
added-to-order ("تمت الإضافة إلى طلبك"): "إ" at index 12 becomes "ا" under alef folding, so a folded input can never match this literal as written.
added-to-order ("تمت الإضافة إلى طلبك"): "ى" at index 14 becomes "ي" under ya folding, so a folded input can never match this literal as written.
item-added ("تم إضافة الصنف"): "إ" at index 3 becomes "ا" under alef folding, so a folded input can never match this literal as written.
ask-for-more ("والـباقي؟"): "ـ" at index 3 is removed by tatweel folding, so a folded input can never match this literal as written.
add-two-more ("عايز أضيف ٢ كمان"): "أ" at index 5 becomes "ا" under alef folding, so a folded input can never match this literal as written.
add-two-more ("عايز أضيف ٢ كمان"): "٢" at index 10 becomes "2" under digits folding, so a folded input can never match this literal as written.
```

The index is a UTF-16 index into the literal, the same number `String.indexOf` gives you, so it points at the character in the editor. The fix is to write the literal folded, and the example prints those too:

```
  added-to-order: "تمت الاضافة الي طلبك"
  item-added: "تم اضافة الصنف"
  ask-for-more: "والباقي؟"
  add-two-more: "عايز اضيف 2 كمان"
```

The audit also reports two literals that fold to the same key, because once the input is folded only one of them can ever be matched.

## The rules

| Rule | What it does |
| --- | --- |
| `digits` | `٠`-`٩` and `۰`-`۹` become `0`-`9` |
| `tatweel` | `ـ` is removed |
| `harakat` | harakat, tanween, shadda, sukun, superscript alef and the Quranic annotation marks are removed |
| `alef` | `أ إ آ ٱ` become `ا` |
| `ya` | `ى` becomes `ي` |
| `taMarbuta` | `ة` becomes `ه` |
| `zeroWidth` | ZWNJ, ZWJ, the zero-width space, the bidi marks and the byte-order mark are removed |
| `persian` | `ک` becomes `ك`, `ی` becomes `ي`, `ە` becomes `ه` |
| `hamza` | `ؤ` becomes `و`, `ئ` becomes `ي`, and a standalone `ء` is removed |
| `lamAlef` | the lam-alef ligatures `ﻻ ﻷ ﻹ ﻵ` are written out as `لا` |

`Fold.strict` is the first five rules. `Fold.loose` adds `taMarbuta`, and is the fold the ordering bot shipped with. `Fold.all` adds the last four. `Fold.digitsOnly` folds the two digit sets and nothing else. `Fold(rules)` takes any set you want, so a list matched with a narrow fold is checked with that same narrow fold.

A fold is idempotent: folding a folded string changes nothing. That is what makes the check a one-line comparison.

## What it does not do

- It does not fold Latin accents or ligatures, and it does not transliterate. Ten rules is not every normaliser; if yours does more, wrap it in a `CustomFold` and the guard checks against that instead.
- It is not a search package. It does not give you match offsets back into the original text and it does not do fuzzy matching. [`arabic_text_search`](https://pub.dev/packages/arabic_text_search) and [`nass`](https://pub.dev/packages/nass) do that well.
- It does not read your files. You declare the literals, which is what keeps the failure message short enough to act on.

## Licence

MIT, see `LICENSE`.

## Check a package from the command line

`dart run arabic_guard` walks a package, finds every literal the guard would
check, and fails when one of them cannot survive the fold.

```sh
dart pub add dev:arabic_guard
dart run arabic_guard .
```

```
lib/phrases.dart:6:19: "والـباقي؟" carries "ـ" (U+0640 TATWEEL) which is removed
by tatweel folding, so a folded input can never match it as written.
1 findings under digits, tatweel, harakat, alef, alef maqsura folding.
```

Exit codes: `0` when every literal survives, `1` when one does not, `2` when the
arguments or the configuration cannot be read.

```
--fold <name>      none, digits, strict, loose or all
--config <file>    read the fold from this file
--format <name>    text (default), sarif, or json
--output <file>    write the report to a file
--exclude <name>   skip a directory with this name
--fix              rewrite each flagged literal in its folded form
```

### Fix them in bulk

```sh
dart run arabic_guard . --fix
```

```
lib/phrases.dart:6:19: "والـباقي؟" -> "والباقي؟"
1 literal rewritten in 1 file under digits, tatweel, harakat, alef, alef maqsura folding.
```

`--fix` writes the folded literal into the file and reports each one it changed.
Nothing else in the file moves: the same lines, the same comments, the same
`name:` beside the literal. Every copy of a literal is rewritten, a literal the
fold already leaves alone is not touched, and because a fold is idempotent a
second run has nothing to do.

It reports as text only. `--fix` with `--format sarif` or `--format json` exits
`2` instead of writing a report that cannot say what it wrote into your files.
After a fix the exit code describes the package as it now sits on disk: `0`
when nothing is left to change, `1` when something is.

The command reads `arabic_guard.yaml` at the package root when it exists, and
checks against `strict` when it does not. It reads the source itself, so it
needs nothing but Dart.

## In CI, with SARIF in code scanning

`.github/workflows/guard.yml`:

```yaml
name: arabic_guard
on: [push, pull_request]
permissions:
  contents: read
  security-events: write
jobs:
  guard:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: Ghon4/arabic_guard@arabic_guard-v0.3.0
        with:
          paths: .
```

The action runs the check, writes `arabic-guard.sarif`, uploads it, and fails
the job when a literal cannot match. Pass `upload: false` to keep the report to
yourself, or `fold: loose` to check against a different fold.

Any CI can run the command directly instead:

```sh
dart run arabic_guard . --format sarif --output arabic-guard.sarif
```

## In the editor

`arabic_guard_lint` reports the same problem as you type and offers a quick fix
that rewrites the literal in its folded form. It is a separate package because
it needs the Dart analyzer; see
[arabic_guard_lint](https://pub.dev/packages/arabic_guard_lint).

```yaml
# analysis_options.yaml
plugins:
  arabic_guard_lint: ^0.1.0
```

`dart fix --apply` does not apply plugin fixes in Dart 3.14, so the quick fix is
not reachable from `dart fix`. For a whole package, `dart run arabic_guard .
--fix` rewrites every literal from the command line; in the editor, the quick
fix rewrites the one under the cursor.

## The fold your normaliser already applies

The guard only knows what the fold tells it. `adapters.dart` builds a fold from
the normaliser you already run, so the guard and your matching code cannot
drift apart:

```dart
import 'package:arabic_guard/adapters.dart';
import 'package:arabic_text_search/arabic_text_search.dart';

const normalizer = ArabicNormalizer();
final fold = arabicTextSearchFold(normalizer.normalize);

audit(phrases, fold: fold);
```

- `arabicTextSearchFold` for `package:arabic_text_search`
- `nassFold` for `package:nass`, for example `nassFold((text) => normalize(text, level: Level.loose))`
- `dartArabicFold` for `package:dartarabic`, which ships steps rather than one normaliser, so pass the pipeline you run
- `foldingFrom` for anything else: `foldingFrom(myNormaliser, name: 'my normaliser')`

None of those packages is a dependency of this one. You pass the function, and
the guard calls it.

## Configure the fold once

`arabic_guard.yaml` at the package root, read by the command line and by the
lint:

```yaml
fold: loose
```

```yaml
rules:
  - digits
  - tatweel
```

Presets are `none`, `digits`, `strict`, `loose` and `all`. The default is
`strict`.
