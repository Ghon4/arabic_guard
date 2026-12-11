import 'package:arabic_guard/check.dart';
import 'package:test/test.dart';

/// A phrase list written the way it gets written: typed by hand, on a phone.
const String before = '''
import 'package:arabic_guard/arabic_guard.dart';

// Written the way it gets typed, on a phone.
const phrases = <MatchingLiteral>[
  MatchingLiteral('والـباقي؟', name: 'ask-for-more'),
  MatchingLiteral('عايز أضيف ٢ كمان', name: 'add-two-more'),
];

const heading = 'أهلا وسهلا';
''';

/// The same file once the fix has written the literals folded. Only the two
/// literals the fold changes moved; the comment, the `name:` labels, the
/// heading that is not a matching literal and every line stay as they were.
const String after = '''
import 'package:arabic_guard/arabic_guard.dart';

// Written the way it gets typed, on a phone.
const phrases = <MatchingLiteral>[
  MatchingLiteral('والباقي؟', name: 'ask-for-more'),
  MatchingLiteral('عايز اضيف 2 كمان', name: 'add-two-more'),
];

const heading = 'أهلا وسهلا';
''';

void main() {
  test('rewrites the literals and leaves every other byte alone', () {
    final fixed = fixSource('lib/phrases.dart', before);
    expect(fixed.source, after);
    expect(fixed.edits, hasLength(2));
  });

  test('reports each literal it changed, with its place and folded form', () {
    final fixed = fixSource('lib/phrases.dart', before);
    expect(fixed.edits.map((edit) => edit.message), <String>[
      'lib/phrases.dart:5:19: ask-for-more ("والـباقي؟") -> "والباقي؟"',
      'lib/phrases.dart:6:19: add-two-more ("عايز أضيف ٢ كمان") -> '
          '"عايز اضيف 2 كمان"',
    ]);
  });

  test('the fixed source checks clean', () {
    final fixed = fixSource('lib/phrases.dart', before);
    expect(checkSource('lib/phrases.dart', fixed.source), isEmpty);
  });

  test('changes nothing the second time, because the fold is idempotent', () {
    final once = fixSource('lib/phrases.dart', before);
    final twice = fixSource('lib/phrases.dart', once.source);
    expect(twice.isChanged, isFalse);
    expect(twice.source, once.source);
  });

  test('rewrites every copy of a literal that appears more than once', () {
    const source = r'''
const a = <MatchingLiteral>[
  MatchingLiteral('والـباقي؟'),
  MatchingLiteral('والـباقي؟'),
];
''';
    const expected = r'''
const a = <MatchingLiteral>[
  MatchingLiteral('والباقي؟'),
  MatchingLiteral('والباقي؟'),
];
''';
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.source, expected);
    expect(fixed.edits, hasLength(2));
    expect(fixed.edits.map((edit) => edit.line), <int>[2, 3]);
  });

  test('keeps the escapes a Dart string needs', () {
    const source = r'''
const a = MatchingLiteral('it\'s والـباقي');
const b = MatchingLiteral('عايز \$5 والـباقي');
''';
    const expected = r'''
const a = MatchingLiteral('it\'s والباقي');
const b = MatchingLiteral('عايز \$5 والباقي');
''';
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.source, expected);
  });

  test('rewrites a raw literal as a quoted one that holds the same text', () {
    const source = r"const a = MatchingLiteral(r'والـباقي؟');" '\n';
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.source, "const a = MatchingLiteral('والباقي؟');\n");
  });

  test('joins adjacent literals into the one folded literal', () {
    const source = "const a = MatchingLiteral('والـ' 'باقي؟');\n";
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.source, "const a = MatchingLiteral('والباقي؟');\n");
  });

  test('leaves the name label alone, because it is a label and not text', () {
    const source = "const a = MatchingLiteral('والـباقي؟', "
        "name: 'والـباقي؟');\n";
    final fixed = fixSource('lib/phrases.dart', source);
    expect(
      fixed.source,
      "const a = MatchingLiteral('والباقي؟', name: 'والـباقي؟');\n",
    );
  });

  test('leaves a literal with an interpolation alone', () {
    const source = r"final a = MatchingLiteral('عايز $count والـباقي');" '\n';
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.isChanged, isFalse);
    expect(fixed.source, source);
  });

  test('leaves a literal that already survives the fold alone', () {
    const source = "const a = MatchingLiteral('والباقي؟');\n";
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.isChanged, isFalse);
    expect(fixed.source, source);
  });

  test('leaves a literal outside the guard alone', () {
    const source = "const heading = 'أهلا وسهلا';\n";
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.isChanged, isFalse);
  });

  test('empties a literal the fold removes entirely', () {
    const source = "const a = MatchingLiteral('ـ');\n";
    final fixed = fixSource('lib/phrases.dart', source);
    expect(fixed.source, "const a = MatchingLiteral('');\n");
  });

  test('writes the folded value as a quoted literal', () {
    expect(foldedLiteralSource('والـباقي؟', Fold.strict), "'والباقي؟'");
    expect(foldedLiteralSource('والباقي؟', Fold.strict), "'والباقي؟'");
    expect(foldedLiteralSource("a'b", Fold.none), r"'a\'b'");
    expect(foldedLiteralSource(r'a$b', Fold.none), r"'a\$b'");
    expect(foldedLiteralSource(r'a\b', Fold.none), r"'a\\b'");
    expect(foldedLiteralSource('a\nb', Fold.none), r"'a\nb'");
  });

  test('fixes against the fold it is given, not the default', () {
    const source = "const a = MatchingLiteral('فاطمة');\n";
    expect(fixSource('lib/phrases.dart', source).isChanged, isFalse);
    expect(
      fixSource('lib/phrases.dart', source, fold: Fold.loose).source,
      "const a = MatchingLiteral('فاطمه');\n",
    );
  });
}
