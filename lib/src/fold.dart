/// The rules a [Fold] applies before two strings are compared.
enum FoldRule {
  /// Arabic-Indic (`٠`-`٩`, U+0660-U+0669) and extended Arabic-Indic
  /// (`۰`-`۹`, U+06F0-U+06F9) digits become ASCII digits.
  digits,

  /// Tatweel, the kashida used to stretch a word (`ـ`, U+0640), is removed.
  tatweel,

  /// Harakat, tanween, shadda, sukun, superscript alef and the Quranic
  /// annotation marks are removed.
  harakat,

  /// Alef with hamza above or below, alef with madda and alef wasla
  /// (`أ إ آ ٱ`) become bare alef (`ا`).
  alef,

  /// Alef maqsura (`ى`) becomes yeh (`ي`).
  ya,

  /// Teh marbuta (`ة`) becomes heh (`ه`).
  taMarbuta,
}

/// A set of [FoldRule]s, and the function that applies them.
///
/// A fold is idempotent: folding an already folded string returns it
/// unchanged. That is what lets a guard decide whether a literal survives
/// the fold by folding it once and comparing.
class Fold {
  /// Builds a fold from [rules].
  const Fold(this.rules);

  /// Applies no rules. Useful as a baseline in tests.
  static const Fold none = Fold(<FoldRule>{});

  /// Folds the two Arabic digit sets and nothing else.
  static const Fold digitsOnly = Fold(<FoldRule>{FoldRule.digits});

  /// Digits, tatweel, harakat, alef forms and alef maqsura.
  ///
  /// Teh marbuta is left alone, because `ة` and `ه` are different letters to
  /// most readers and folding them merges words that should stay apart.
  static const Fold strict = Fold(<FoldRule>{
    FoldRule.digits,
    FoldRule.tatweel,
    FoldRule.harakat,
    FoldRule.alef,
    FoldRule.ya,
  });

  /// [strict] plus teh marbuta (`ة` to `ه`).
  ///
  /// This is the fold the ordering bot behind this package shipped with.
  static const Fold loose = Fold(<FoldRule>{
    FoldRule.digits,
    FoldRule.tatweel,
    FoldRule.harakat,
    FoldRule.alef,
    FoldRule.ya,
    FoldRule.taMarbuta,
  });

  /// The rules this fold applies.
  final Set<FoldRule> rules;

  /// Whether [rule] is part of this fold.
  bool has(FoldRule rule) => rules.contains(rule);

  /// Returns [input] with every rule of this fold applied.
  String fold(String input) {
    final out = StringBuffer();
    for (final rune in input.runes) {
      out.write(_foldRune(rune).text);
    }
    return out.toString();
  }

  /// Whether folding [input] would change it.
  bool changes(String input) => fold(input) != input;

  /// A short sentence naming the rules, for test failure messages.
  String get description {
    if (rules.isEmpty) return 'no folding';
    final names = <String>[
      if (has(FoldRule.digits)) 'digits',
      if (has(FoldRule.tatweel)) 'tatweel',
      if (has(FoldRule.harakat)) 'harakat',
      if (has(FoldRule.alef)) 'alef forms',
      if (has(FoldRule.ya)) 'alef maqsura',
      if (has(FoldRule.taMarbuta)) 'teh marbuta',
    ];
    return names.join(', ');
  }

  /// What [rune] becomes under this fold, and which rule did it.
  ///
  /// Exposed through `audit` so a failure can name the character and the rule
  /// instead of printing two strings and leaving the reader to spot the
  /// difference.
  ({String text, FoldRule? rule}) foldRune(int rune) => _foldRune(rune);

  ({String text, FoldRule? rule}) _foldRune(int rune) {
    if (has(FoldRule.tatweel) && rune == 0x0640) {
      return (text: '', rule: FoldRule.tatweel);
    }
    if (has(FoldRule.harakat) && _isHaraka(rune)) {
      return (text: '', rule: FoldRule.harakat);
    }
    if (has(FoldRule.digits)) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        return (
          text: String.fromCharCode(0x30 + rune - 0x0660),
          rule: FoldRule.digits,
        );
      }
      if (rune >= 0x06F0 && rune <= 0x06F9) {
        return (
          text: String.fromCharCode(0x30 + rune - 0x06F0),
          rule: FoldRule.digits,
        );
      }
    }
    if (has(FoldRule.alef)) {
      switch (rune) {
        case 0x0622: // alef with madda
        case 0x0623: // alef with hamza above
        case 0x0625: // alef with hamza below
        case 0x0671: // alef wasla
          return (text: 'ا', rule: FoldRule.alef);
      }
    }
    if (has(FoldRule.ya) && rune == 0x0649) {
      return (text: 'ي', rule: FoldRule.ya);
    }
    if (has(FoldRule.taMarbuta) && rune == 0x0629) {
      return (text: 'ه', rule: FoldRule.taMarbuta);
    }
    return (text: String.fromCharCode(rune), rule: null);
  }

  @override
  String toString() => 'Fold($description)';
}

bool _isHaraka(int rune) {
  if (rune >= 0x0610 && rune <= 0x061A) return true; // honorific marks
  if (rune >= 0x064B && rune <= 0x065F) return true; // harakat and tanween
  if (rune == 0x0670) return true; // superscript alef
  if (rune >= 0x06D6 && rune <= 0x06ED) return true; // Quranic annotation
  if (rune >= 0x08D3 && rune <= 0x08FF) return true; // Arabic extended-A marks
  return false;
}
