// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:arabic_guard_lint/src/fold_literal_rule.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(FoldLiteralRuleTest);
  });
}

/// Stands in for the guard's API so the test needs no package resolution.
const String guardStubs = '''
class MatchingLiteral {
  const MatchingLiteral(this.value, {this.name});
  final String value;
  final String? name;
}

List<Object?> allLiteralsFoldStable(List<Object?> literals) => literals;

bool foldStable(Object? literal) => true;
''';

@reflectiveTest
class FoldLiteralRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = FoldLiteralRule();
    super.setUp();
  }

  /// Asserts the rule reports exactly the [literals] in [body].
  Future<void> expectFindings(
    String body,
    List<String> literals, {
    List<String> messageContainsAll = const <String>[],
  }) async {
    final source = '$guardStubs\n$body\n';
    await assertDiagnostics(source, [
      for (final literal in literals)
        lint(
          source.indexOf(literal),
          literal.length,
          messageContainsAll: messageContainsAll,
        ),
    ]);
  }

  /// Asserts the rule reports nothing in [body].
  Future<void> expectClean(String body) async {
    await assertNoDiagnostics('$guardStubs\n$body\n');
  }

  Future<void> test_tatweelInMatchingLiteral() async {
    await expectFindings(
      "const phrase = MatchingLiteral('والـباقي؟');",
      <String>["'والـباقي؟'"],
      messageContainsAll: <String>['U+0640', 'TATWEEL', 'والباقي؟'],
    );
  }

  Future<void> test_cleanLiteral() async {
    await expectClean("const phrase = MatchingLiteral('والباقي؟');");
  }

  Future<void> test_alefMaqsura() async {
    await expectFindings(
      "const phrase = MatchingLiteral('فاتحين امتى؟');",
      <String>["'فاتحين امتى؟'"],
      messageContainsAll: <String>['U+0649'],
    );
  }

  Future<void> test_arabicIndicDigit() async {
    await expectFindings(
      "const phrase = MatchingLiteral('عندك ٢ كيلو؟');",
      <String>["'عندك ٢ كيلو؟'"],
      messageContainsAll: <String>['U+0662', 'ARABIC-INDIC DIGIT TWO'],
    );
  }

  Future<void> test_namedArgumentIsChecked() async {
    await expectFindings(
      "const phrase = MatchingLiteral('والـباقي', name: 'والباقي');",
      <String>["'والـباقي'"],
    );
  }

  Future<void> test_otherCallsAreIgnored() async {
    await expectClean("void main() { print('والـباقي؟'); }");
  }

  Future<void> test_guardList() async {
    await expectFindings(
      "final stable = allLiteralsFoldStable(<MatchingLiteral>["
      "MatchingLiteral('والباقي'), MatchingLiteral('فاتحين امتى؟')]);",
      <String>["'فاتحين امتى؟'"],
    );
  }

  Future<void> test_foldStableCall() async {
    await expectFindings("final ok = foldStable('والـباقي؟');", <String>[
      "'والـباقي؟'",
    ]);
  }

  Future<void> test_interpolatedLiteralIsSkipped() async {
    await expectClean(
      "const tail = '؟'; const phrase = MatchingLiteral('والباقي\$tail');",
    );
  }

  Future<void> test_configDigitsOnly() async {
    newFile('$testPackageRootPath/arabic_guard.yaml', 'fold: digits\n');
    await expectFindings(
      "const a = MatchingLiteral('عندك ٢ كيلو');\n"
      "const b = MatchingLiteral('أحمد');",
      <String>["'عندك ٢ كيلو'"],
    );
  }

  Future<void> test_configRuleList() async {
    newFile('$testPackageRootPath/arabic_guard.yaml', 'rules:\n  - tatweel\n');
    await expectFindings(
      "const a = MatchingLiteral('والـباقي');\n"
      "const b = MatchingLiteral('عندك ٢ كيلو');",
      <String>["'والـباقي'"],
    );
  }

  Future<void> test_configNone() async {
    newFile('$testPackageRootPath/arabic_guard.yaml', 'fold: none\n');
    await expectClean("const a = MatchingLiteral('والـباقي؟');");
  }
}
