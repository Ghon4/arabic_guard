import 'package:arabic_guard/check.dart';
import 'package:test/test.dart';

void main() {
  test('an empty file means the default fold', () {
    expect(parseFoldConfig(''), same(defaultFold));
  });

  test('reads a fold by name', () {
    expect(parseFoldConfig('fold: loose\n'), same(Fold.loose));
    expect(parseFoldConfig('fold: all'), same(Fold.all));
    expect(parseFoldConfig('fold: none'), same(Fold.none));
  });

  test('reads a block list of rules', () {
    final fold = parseFoldConfig('rules:\n  - digits\n  - tatweel\n');
    expect(fold, isA<Fold>());
    expect((fold as Fold).rules, <FoldRule>{FoldRule.digits, FoldRule.tatweel});
  });

  test('reads a flow list of rules', () {
    final fold = parseFoldConfig('rules: [alef, ya]\n');
    expect((fold as Fold).rules, <FoldRule>{FoldRule.alef, FoldRule.ya});
  });

  test('ignores comments and blank lines', () {
    final fold =
        parseFoldConfig('# the bot fold\n\nfold: loose  # the one we use\n');
    expect(fold, same(Fold.loose));
  });

  test('quoted values are unquoted', () {
    expect(parseFoldConfig('fold: "loose"'), same(Fold.loose));
  });

  test('an unknown fold is an error, not the default', () {
    expect(() => parseFoldConfig('fold: losse'), throwsFormatException);
  });

  test('an unknown rule is an error', () {
    expect(() => parseFoldConfig('rules:\n  - digits\n  - tatweelx'),
        throwsFormatException);
  });

  test('a rules list wins over a fold key', () {
    final fold = parseFoldConfig('fold: all\nrules:\n  - digits\n');
    expect((fold as Fold).rules, <FoldRule>{FoldRule.digits});
  });
}
