import 'dart:convert';

import 'package:arabic_guard/check.dart';
import 'package:test/test.dart';

void main() {
  final findings = checkSource(
    '/work/project/lib/phrases.dart',
    "MatchingLiteral('والـباقي؟');",
  );

  test('is a SARIF 2.1.0 log with one run', () {
    final sarif = buildSarif(findings, rootPath: '/work/project');
    expect(sarif['version'], '2.1.0');
    expect(sarif[r'$schema'], contains('sarif-2.1.0'));
    final runs = sarif['runs'] as List<Object?>;
    expect(runs, hasLength(1));
  });

  test('describes the rule once', () {
    final sarif = buildSarif(findings, rootPath: '/work/project');
    final run = (sarif['runs'] as List<Object?>).single as Map<String, Object?>;
    final driver =
        (run['tool'] as Map<String, Object?>)['driver'] as Map<String, Object?>;
    expect(driver['name'], 'arabic_guard');
    final rules = driver['rules'] as List<Object?>;
    expect(rules, hasLength(1));
    expect((rules.single as Map<String, Object?>)['id'], sarifRuleId);
  });

  test('puts a result at the literal, with a path relative to the root', () {
    final sarif = buildSarif(findings, rootPath: '/work/project');
    final run = (sarif['runs'] as List<Object?>).single as Map<String, Object?>;
    final results = run['results'] as List<Object?>;
    expect(results, hasLength(1));
    final result = results.single as Map<String, Object?>;
    expect(result['ruleId'], 'fold_literal');
    expect(result['level'], 'warning');
    final location = ((result['locations'] as List<Object?>).single
        as Map<String, Object?>)['physicalLocation'] as Map<String, Object?>;
    final artifact = location['artifactLocation'] as Map<String, Object?>;
    expect(artifact['uri'], 'lib/phrases.dart');
    expect(artifact['uriBaseId'], '%SRCROOT%');
    final region = location['region'] as Map<String, Object?>;
    expect(region['startLine'], 1);
    expect(region['startColumn'], 17);
    expect(
      (region['endColumn'] as int) > (region['startColumn'] as int),
      isTrue,
    );
  });

  test('every result carries a fingerprint', () {
    final sarif = buildSarif(findings);
    final run = (sarif['runs'] as List<Object?>).single as Map<String, Object?>;
    final result =
        (run['results'] as List<Object?>).single as Map<String, Object?>;
    final fingerprints = result['partialFingerprints'] as Map<String, Object?>;
    expect(fingerprints['arabicGuard/v1'], isNotEmpty);
  });

  test('an empty run is still valid SARIF', () {
    final sarif = buildSarif(const <Finding>[]);
    final run = (sarif['runs'] as List<Object?>).single as Map<String, Object?>;
    expect(run['results'], isEmpty);
    expect(jsonEncode(sarif), contains('2.1.0'));
  });
}
