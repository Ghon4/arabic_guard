import 'package:arabic_guard/check.dart';
import 'package:test/test.dart';

void main() {
  test('finds a matching literal', () {
    final literals = scanSource("const a = MatchingLiteral('والباقي؟');");
    expect(literals, hasLength(1));
    expect(literals.single.value, 'والباقي؟');
    expect(literals.single.kind, 'MatchingLiteral');
  });

  test('reads the name label', () {
    final literals = scanSource(
      "const a = MatchingLiteral('والباقي؟', name: 'ask-for-more');",
    );
    expect(literals.single.name, 'ask-for-more');
    expect(literals.single.value, 'والباقي؟');
  });

  test('skips comments', () {
    expect(scanSource("// MatchingLiteral('والـباقي؟')"), isEmpty);
    expect(scanSource("/* MatchingLiteral('والـباقي؟') */"), isEmpty);
  });

  test('joins adjacent literals', () {
    final literals = scanSource("const a = MatchingLiteral('والـ' 'باقي؟');");
    expect(literals.single.value, 'والـباقي؟');
  });

  test('decodes escapes', () {
    final literals = scanSource(r"MatchingLiteral('a\u0640b')");
    expect(literals.single.value, 'aـb');
  });

  test('keeps a raw literal as written', () {
    final literals = scanSource(r"MatchingLiteral(r'a\u0640b')");
    expect(literals.single.value, r'a\u0640b');
  });

  test('skips an interpolated literal', () {
    expect(scanSource(r"MatchingLiteral('a$b')"), isEmpty);
  });

  test('finds the literals in a guard list', () {
    final literals = scanSource(r'''
final ok = allLiteralsFoldStable(<MatchingLiteral>[
  MatchingLiteral('والباقي'),
  MatchingLiteral('والـباقي؟'),
]);
''');
    expect(literals.map((literal) => literal.value), <String>[
      'والباقي',
      'والـباقي؟',
    ]);
  });

  test('finds the argument of foldStable', () {
    final literals = scanSource("final ok = foldStable('والـباقي؟');");
    expect(literals.single.kind, 'foldStable');
  });

  test('reports one finding per literal, on the first changed character', () {
    final findings =
        checkSource('lib/a.dart', "MatchingLiteral('تمت الإضافة');");
    expect(findings, hasLength(1));
    expect(findings.single.line, 1);
    expect(findings.single.column, 17);
    expect(findings.single.issue.character, 'إ');
  });

  test('counts lines from one', () {
    final findings = checkSource(
      'lib/a.dart',
      "const a = 1;\nconst b = MatchingLiteral('والـباقي؟');",
    );
    expect(findings.single.line, 2);
  });

  test('a clean source has no findings', () {
    expect(checkSource('lib/a.dart', "MatchingLiteral('والباقي؟');"), isEmpty);
  });
}
