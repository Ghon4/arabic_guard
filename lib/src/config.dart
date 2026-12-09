/// Reads the fold a package configures for the guard.
library;

import 'fold.dart';

/// The file, at a package root, that configures the fold.
const String configFileName = 'arabic_guard.yaml';

/// The fold used when nothing is configured.
///
/// [Fold.strict] is the default of [audit] too, so the guard, the lint and the
/// command line all start from the same rules.
const Folding defaultFold = Fold.strict;

/// Parses the contents of an `arabic_guard.yaml` file.
///
/// Two shapes are read:
///
/// ```yaml
/// fold: loose
/// ```
///
/// ```yaml
/// rules:
///   - digits
///   - tatweel
/// ```
///
/// Throws a [FormatException] on a fold or rule name that does not exist, so a
/// typo is not silently read as the default.
Folding parseFoldConfig(String source) {
  String? fold;
  var rules = <String>[];
  var inRules = false;
  for (final rawLine in source.split('\n')) {
    final line = _stripComment(rawLine).trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.startsWith('-')) {
      if (!inRules) continue;
      rules.add(_unquote(line.substring(1).trim()));
      continue;
    }
    final colon = line.indexOf(':');
    if (colon < 0) continue;
    final key = line.substring(0, colon).trim();
    final value = line.substring(colon + 1).trim();
    inRules = false;
    if (key == 'fold') {
      fold = _unquote(value);
    } else if (key == 'rules') {
      inRules = true;
      if (value.startsWith('[') && value.endsWith(']')) {
        final inner = value.substring(1, value.length - 1).trim();
        if (inner.isNotEmpty) {
          rules = <String>[
            for (final part in inner.split(',')) _unquote(part.trim())
          ];
        }
        inRules = false;
      }
    }
  }
  if (rules.isNotEmpty) {
    final selected = <FoldRule>{};
    for (final name in rules) {
      final rule = foldRuleByName(name);
      if (rule == null) throw FormatException('unknown fold rule "$name"');
      selected.add(rule);
    }
    return Fold(selected);
  }
  if (fold == null) return defaultFold;
  final named = foldByName(fold);
  if (named == null) throw FormatException('unknown fold "$fold"');
  return named;
}

/// The fold preset called [name], or `null`.
Folding? foldByName(String name) => switch (name) {
      'none' => Fold.none,
      'digits' || 'digitsOnly' => Fold.digitsOnly,
      'strict' => Fold.strict,
      'loose' => Fold.loose,
      'all' => Fold.all,
      _ => null,
    };

/// The rule called [name], or `null`.
FoldRule? foldRuleByName(String name) => switch (name) {
      'digits' => FoldRule.digits,
      'tatweel' => FoldRule.tatweel,
      'harakat' => FoldRule.harakat,
      'alef' => FoldRule.alef,
      'ya' => FoldRule.ya,
      'taMarbuta' => FoldRule.taMarbuta,
      'zeroWidth' => FoldRule.zeroWidth,
      'persian' => FoldRule.persian,
      'hamza' => FoldRule.hamza,
      'lamAlef' => FoldRule.lamAlef,
      _ => null,
    };

String _stripComment(String line) {
  var quote = '';
  for (var i = 0; i < line.length; i++) {
    final character = line[i];
    if (quote.isNotEmpty) {
      if (character == quote) quote = '';
      continue;
    }
    if (character == '"' || character == "'") {
      quote = character;
      continue;
    }
    if (character == '#') return line.substring(0, i);
  }
  return line;
}

String _unquote(String value) {
  if (value.length >= 2) {
    final first = value[0];
    final last = value[value.length - 1];
    if ((first == '"' && last == '"') || (first == "'" && last == "'")) {
      return value.substring(1, value.length - 1);
    }
  }
  return value;
}
