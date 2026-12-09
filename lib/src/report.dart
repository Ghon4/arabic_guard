import 'fold.dart';
import 'literal.dart';

/// One character in a literal that the fold would change.
class FoldIssue {
  /// Builds an issue for [literal] at [index].
  const FoldIssue({
    required this.literal,
    required this.index,
    required this.character,
    required this.folded,
    required this.rule,
  });

  /// The literal the character was found in.
  final MatchingLiteral literal;

  /// UTF-16 index of the character inside [MatchingLiteral.value].
  final int index;

  /// The character as written in the literal.
  final String character;

  /// What the fold turns it into. Empty when the fold removes it.
  final String folded;

  /// The rule that changes it.
  final FoldRule rule;

  /// A sentence naming the literal, the character, and what happens to it.
  String get message {
    final at = 'index $index';
    if (folded.isEmpty) {
      return '${literal.label}: "$character" at $at is removed by '
          '${rule.name} folding, so a folded input can never match this '
          'literal as written.';
    }
    return '${literal.label}: "$character" at $at becomes "$folded" under '
        '${rule.name} folding, so a folded input can never match this '
        'literal as written.';
  }

  @override
  String toString() => message;
}

/// Two literals that fold to the same key.
///
/// Both can never be told apart once the input is folded, so whichever one
/// the code looks up second is dead.
class FoldCollision {
  /// Builds a collision between [first] and [second].
  const FoldCollision(this.first, this.second, this.key);

  /// The earlier literal in the order they were given.
  final MatchingLiteral first;

  /// The later literal.
  final MatchingLiteral second;

  /// The folded key both of them produce.
  final String key;

  /// A sentence naming both literals and the key they share.
  String get message =>
      '${first.label} and ${second.label} both fold to "$key", so only one '
      'of them can ever be matched.';

  @override
  String toString() => message;
}

/// Everything wrong with a set of literals under one fold.
class FoldReport {
  /// Builds a report from its findings.
  const FoldReport({
    required this.issues,
    required this.collisions,
    required this.fold,
    required this.checked,
  });

  /// Characters the fold would change, in the order the literals were given.
  final List<FoldIssue> issues;

  /// Literal pairs that fold to the same key.
  final List<FoldCollision> collisions;

  /// The fold the literals were checked against.
  final Fold fold;

  /// How many literals were checked.
  final int checked;

  /// Whether nothing was found.
  bool get isClean => issues.isEmpty && collisions.isEmpty;

  /// One paragraph describing every finding, or a line saying there were none.
  String describe() {
    if (isClean) {
      return 'All $checked literals survive ${fold.description} folding.';
    }
    final lines = <String>[
      for (final issue in issues) issue.message,
      for (final collision in collisions) collision.message,
    ];
    return lines.join('\n');
  }

  @override
  String toString() => describe();
}

/// Checks every [literal] against [fold].
///
/// Reports each character the fold would change, and each pair of literals
/// that fold to the same key. A clean report means every literal can still be
/// matched after the input has been folded.
FoldReport audit(
  Iterable<MatchingLiteral> literals, {
  Fold fold = Fold.strict,
}) {
  final issues = <FoldIssue>[];
  final collisions = <FoldCollision>[];
  final seen = <String, MatchingLiteral>{};
  var checked = 0;

  for (final literal in literals) {
    checked++;
    var index = 0;
    for (final rune in literal.value.runes) {
      final folded = fold.foldRune(rune);
      if (folded.rule != null) {
        issues.add(
          FoldIssue(
            literal: literal,
            index: index,
            character: String.fromCharCode(rune),
            folded: folded.text,
            rule: folded.rule!,
          ),
        );
      }
      index += rune > 0xFFFF ? 2 : 1;
    }

    final key = fold.fold(literal.value);
    final earlier = seen[key];
    if (earlier != null) {
      collisions.add(FoldCollision(earlier, literal, key));
    } else {
      seen[key] = literal;
    }
  }

  return FoldReport(
    issues: issues,
    collisions: collisions,
    fold: fold,
    checked: checked,
  );
}

/// Checks one string, with no name attached. Handy for a quick look in a
/// script or a test that has a single literal.
FoldReport auditText(String text, {Fold fold = Fold.strict}) =>
    audit(<MatchingLiteral>[MatchingLiteral(text)], fold: fold);
