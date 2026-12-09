// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:arabic_guard/arabic_guard.dart';
import 'package:arabic_guard_lint/src/fold_config.dart';
import 'package:arabic_guard_lint/src/fold_literal_fix.dart';
import 'package:arabic_guard_lint/src/fold_literal_rule.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'fold_literal_rule_test.dart' show guardStubs;

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(FoldLiteralFixTest);
  });
}

/// What the fix writes for the guarded literal below.
final String fixedSource =
    '$guardStubs\nconst phrase = MatchingLiteral(${foldedLiteralSource('والـباقي؟', Fold.strict)});\n';

@reflectiveTest
class FoldLiteralFixTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = FoldLiteralRule();
    super.setUp();
  }

  /// The fix writes the folded literal, so the source it produces is clean.
  Future<void> test_foldedSourceIsClean() async {
    expect(fixedSource, contains("MatchingLiteral('والباقي؟')"));
    await assertNoDiagnostics(fixedSource);
  }

  /// The literal the fix starts from is the one the rule flags.
  Future<void> test_unfoldedSourceIsFlagged() async {
    const source = "const phrase = MatchingLiteral('والـباقي؟');";
    final whole = '$guardStubs\n$source\n';
    await assertDiagnostics(whole, [
      lint(whole.indexOf("'والـباقي؟'"), "'والـباقي؟'".length),
    ]);
  }

  /// The fix reads the same config the rule does.
  Future<void> test_configuredFoldIsApplied() async {
    final fold = parseFoldConfig('fold: digits\n');
    expect(fold, same(Fold.digitsOnly));
    expect(foldedLiteralSource('عندك ٢ كيلو', fold), "'عندك 2 كيلو'");
  }

  /// The rewritten literal analyzes clean under the configured fold.
  Future<void> test_configuredFoldSourceIsClean() async {
    newFile('$testPackageRootPath/arabic_guard.yaml', 'fold: digits\n');
    final folded = foldedLiteralSource('عندك ٢ كيلو', Fold.digitsOnly);
    await assertNoDiagnostics(
      '$guardStubs\nconst phrase = MatchingLiteral($folded);\n',
    );
  }

  void test_foldedLiteralSourceWritesTheFoldedForm() {
    expect(foldedLiteralSource('والـباقي؟', Fold.strict), "'والباقي؟'");
    expect(foldedLiteralSource('والباقي؟', Fold.strict), "'والباقي؟'");
  }

  void test_foldedLiteralSourceEscapesQuotesAndDollars() {
    expect(foldedLiteralSource("a'b", Fold.none), r"'a\'b'");
    expect(foldedLiteralSource(r'a$b', Fold.none), r"'a\$b'");
    expect(foldedLiteralSource(r'a\b', Fold.none), r"'a\\b'");
  }
}
