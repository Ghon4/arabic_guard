/// Matchers for `package:test` and `package:flutter_test`.
///
/// ```dart
/// import 'package:arabic_guard/arabic_guard.dart';
/// import 'package:arabic_guard/testing.dart';
/// import 'package:test/test.dart';
///
/// void main() {
///   test('phrase list survives the fold', () {
///     expect(phrases, allLiteralsFoldStable());
///   });
/// }
/// ```
///
/// A failure prints every offending character, the literal it sits in, and
/// the rule that changes it.
library;

import 'package:matcher/matcher.dart';

import 'arabic_guard.dart';

/// Matches a [MatchingLiteral], or an iterable of them, whose literals all
/// survive [fold] unchanged. [fold] can be a [Fold] or a [CustomFold].
Matcher allLiteralsFoldStable({Folding fold = Fold.strict}) =>
    _FoldStableMatcher(fold);

/// Matches a single [String] that survives [fold] unchanged.
Matcher foldStable({Folding fold = Fold.strict}) => _FoldStableMatcher(fold);

class _FoldStableMatcher extends Matcher {
  _FoldStableMatcher(this.fold);

  final Folding fold;

  @override
  bool matches(Object? item, Map<Object?, Object?> matchState) {
    final literals = _asLiterals(item);
    if (literals == null) return false;
    final report = audit(literals, fold: fold);
    matchState['report'] = report;
    return report.isClean;
  }

  @override
  Description describe(Description description) => description.add(
        'every literal survives ${fold.description} folding',
      );

  @override
  Description describeMismatch(
    Object? item,
    Description mismatchDescription,
    Map<Object?, Object?> matchState,
    bool verbose,
  ) {
    final report = matchState['report'] as FoldReport?;
    if (report == null) {
      return mismatchDescription.add('is not a String, MatchingLiteral or '
          'iterable of MatchingLiteral');
    }
    return mismatchDescription.add(report.describe());
  }
}

List<MatchingLiteral>? _asLiterals(Object? item) {
  if (item is String) return <MatchingLiteral>[MatchingLiteral(item)];
  if (item is MatchingLiteral) return <MatchingLiteral>[item];
  if (item is Iterable<MatchingLiteral>) return item.toList();
  return null;
}
