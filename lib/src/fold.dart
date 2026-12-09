/// Anything that folds text: a [Fold], or your own normaliser wrapped in a
/// [CustomFold].
///
/// The guard only knows what the fold tells it. If your normaliser does more
/// than the rules here, wrap it and the guard checks against the real thing.
abstract class Folding {
  /// Builds a fold.
  const Folding();

  /// Returns [input] with every rule of this fold applied.
  String fold(String input);

  /// A short name for the fold, used in failure messages.
  String get description;
}

/// The rules a [Fold] applies before two strings are compared.
enum FoldRule {
  /// Arabic-Indic (`٠`-`٩`, U+0660-U+0669) and extended Arabic-Indic
  /// (`۰`-`۹`, U+06F0-U+06F9) digits become ASCII digits.
  digits('digits'),

  /// Tatweel, the kashida used to stretch a word (`ـ`, U+0640), is removed.
  tatweel('tatweel'),

  /// Harakat, tanween, shadda, sukun, superscript alef and the Quranic
  /// annotation marks are removed.
  harakat('harakat'),

  /// Alef with hamza above or below, alef with madda and alef wasla
  /// (`أ إ آ ٱ`) become bare alef (`ا`).
  alef('alef'),

  /// Alef maqsura (`ى`) becomes yeh (`ي`).
  ya('alef maqsura'),

  /// Teh marbuta (`ة`) becomes heh (`ه`).
  taMarbuta('teh marbuta'),

  /// Zero-width non-joiner, zero-width joiner, zero-width space, the bidi
  /// marks and the byte-order mark are removed.
  zeroWidth('zero-width'),

  /// Persian keheh (`ک`) becomes kaf (`ك`), Farsi yeh (`ی`) becomes yeh
  /// (`ي`), and ae (`ە`) becomes heh (`ه`).
  persian('Persian letter'),

  /// Hamza on waw (`ؤ`) becomes waw, hamza on yeh (`ئ`) becomes yeh, and a
  /// standalone hamza (`ء`) is removed.
  hamza('hamza'),

  /// The lam-alef ligatures (`ﻻ ﻷ ﻹ ﻵ`) are written out as lam and alef.
  lamAlef('lam-alef ligature');

  const FoldRule(this.label);

  /// The name this rule goes by in a failure message.
  final String label;
}

/// A set of [FoldRule]s, and the function that applies them.
///
/// A fold is idempotent: folding an already folded string returns it
/// unchanged. That is what lets a guard decide whether a literal survives the
/// fold by folding it once and comparing.
class Fold extends Folding {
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

  /// Every rule, including the ones [loose] leaves out.
  ///
  /// Zero-width characters, the Persian letters, the hamza forms and the
  /// lam-alef ligatures are folded too. Use it when your normaliser does all
  /// of that; a list matched with a narrower fold should be checked with the
  /// narrower fold.
  static const Fold all = Fold(<FoldRule>{
    FoldRule.digits,
    FoldRule.tatweel,
    FoldRule.harakat,
    FoldRule.alef,
    FoldRule.ya,
    FoldRule.taMarbuta,
    FoldRule.zeroWidth,
    FoldRule.persian,
    FoldRule.hamza,
    FoldRule.lamAlef,
  });

  /// The rules this fold applies.
  final Set<FoldRule> rules;

  /// Whether [rule] is part of this fold.
  bool has(FoldRule rule) => rules.contains(rule);

  @override
  String fold(String input) {
    final out = StringBuffer();
    for (final rune in input.runes) {
      out.write(foldRune(rune).text);
    }
    return out.toString();
  }

  /// Whether folding [input] would change it.
  bool changes(String input) => fold(input) != input;

  /// A short sentence naming the rules, for test failure messages.
  @override
  String get description {
    if (rules.isEmpty) return 'no folding';
    final names = <String>[
      for (final rule in FoldRule.values)
        if (has(rule)) rule.label,
    ];
    return names.join(', ');
  }

  /// What [rune] becomes under this fold, and which rule did it.
  ///
  /// Exposed through `audit` so a failure can name the character and the rule
  /// instead of printing two strings and leaving the reader to spot the
  /// difference.
  ({String text, FoldRule? rule}) foldRune(int rune) {
    if (has(FoldRule.zeroWidth) && _isZeroWidth(rune)) {
      return (text: '', rule: FoldRule.zeroWidth);
    }
    if (has(FoldRule.tatweel) && rune == 0x0640) {
      return (text: '', rule: FoldRule.tatweel);
    }
    if (has(FoldRule.harakat) && _isHaraka(rune)) {
      return (text: '', rule: FoldRule.harakat);
    }
    if (has(FoldRule.lamAlef)) {
      switch (rune) {
        case 0xFEF5: // lam-alef with madda, isolated
        case 0xFEF6: // lam-alef with madda, final
        case 0xFEF7: // lam-alef with hamza above, isolated
        case 0xFEF8: // lam-alef with hamza above, final
        case 0xFEF9: // lam-alef with hamza below, isolated
        case 0xFEFA: // lam-alef with hamza below, final
        case 0xFEFB: // lam-alef, isolated
        case 0xFEFC: // lam-alef, final
          return (text: 'لا', rule: FoldRule.lamAlef);
      }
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
    if (has(FoldRule.hamza)) {
      switch (rune) {
        case 0x0621: // standalone hamza
          return (text: '', rule: FoldRule.hamza);
        case 0x0624: // hamza on waw
          return (text: 'و', rule: FoldRule.hamza);
        case 0x0626: // hamza on yeh
          return (text: 'ي', rule: FoldRule.hamza);
      }
    }
    if (has(FoldRule.persian)) {
      switch (rune) {
        case 0x06A9: // keheh
          return (text: 'ك', rule: FoldRule.persian);
        case 0x06CC: // farsi yeh
          return (text: 'ي', rule: FoldRule.persian);
        case 0x06D5: // ae
          return (text: 'ه', rule: FoldRule.persian);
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

/// Your own normaliser, wrapped so the guard can check literals against it.
///
/// ```dart
/// final fold = CustomFold(normalizeForMatch, name: 'app normaliser');
/// final report = audit(phrases, fold: fold);
/// ```
///
/// The guard folds each character on its own to find what would change. If the
/// function only changes text when several characters are together, the guard
/// falls back to folding the whole literal and points at the first character
/// where the result differs.
class CustomFold extends Folding {
  /// Wraps [fold], naming it [name] for failure messages.
  CustomFold(this._fold, {this.name = 'custom'});

  final String Function(String) _fold;

  /// The name used in failure messages.
  final String name;

  @override
  String fold(String input) => _fold(input);

  @override
  String get description => name;

  @override
  String toString() => 'CustomFold($name)';
}

bool _isZeroWidth(int rune) {
  switch (rune) {
    case 0x200B: // zero-width space
    case 0x200C: // zero-width non-joiner
    case 0x200D: // zero-width joiner
    case 0x200E: // left-to-right mark
    case 0x200F: // right-to-left mark
    case 0x061C: // Arabic letter mark
    case 0xFEFF: // byte-order mark
      return true;
  }
  return false;
}

bool _isHaraka(int rune) {
  if (rune >= 0x0610 && rune <= 0x061A) return true; // honorific marks
  if (rune >= 0x064B && rune <= 0x065F) return true; // harakat and tanween
  if (rune == 0x0670) return true; // superscript alef
  if (rune >= 0x06D6 && rune <= 0x06ED) return true; // Quranic annotation
  if (rune >= 0x08D3 && rune <= 0x08FF) return true; // Arabic extended-A marks
  return false;
}
