import 'package:arabic_guard/arabic_guard.dart';
import 'package:test/test.dart';

void main() {
  test('a clean list reports nothing', () {
    const literals = <MatchingLiteral>[
      MatchingLiteral('تمت الاضافة الي طلبك', name: 'added-to-order'),
      MatchingLiteral('والباقي؟', name: 'ask-for-more'),
    ];
    final report = audit(literals);
    expect(report.isClean, isTrue);
    expect(report.issues, isEmpty);
    expect(report.collisions, isEmpty);
    expect(report.checked, 2);
    expect(
      report.describe(),
      'All 2 literals survive '
      'digits, tatweel, harakat, alef forms, alef maqsura folding.',
    );
  });

  test('a teh marbuta is named with its literal and its rule', () {
    const literals = <MatchingLiteral>[
      MatchingLiteral('فاطمة', name: 'customer-name'),
    ];
    final report = audit(literals, fold: Fold.loose);
    expect(report.issues, hasLength(1));
    final issue = report.issues.single;
    expect(issue.character, 'ة');
    expect(issue.folded, 'ه');
    expect(issue.rule, FoldRule.taMarbuta);
    expect(issue.index, 4);
    expect(
      issue.message,
      'customer-name ("فاطمة"): "ة" at index 4 becomes "ه" under taMarbuta '
      'folding, so a folded input can never match this literal as written.',
    );
  });

  test('a digit is reported with the digit it becomes', () {
    final report = auditText('عايز ٢ كمان');
    final issue = report.issues.single;
    expect(issue.character, '٢');
    expect(issue.folded, '2');
    expect(issue.rule, FoldRule.digits);
    expect(issue.index, 5);
  });

  test('a tatweel is reported as removed', () {
    final report = auditText('والـباقي؟');
    final issue = report.issues.single;
    expect(issue.character, 'ـ');
    expect(issue.folded, isEmpty);
    expect(issue.rule, FoldRule.tatweel);
    expect(issue.message, contains('is removed'));
  });

  test('indexes count UTF-16 units, like String.indexOf', () {
    final report = auditText('🙂ـ');
    expect(report.issues.single.index, 2);
  });

  test('every offending character is reported, not just the first', () {
    final report = auditText('أحمد ٢ على');
    expect(report.issues, hasLength(3));
    expect(report.issues.map((issue) => issue.rule), <FoldRule>[
      FoldRule.alef,
      FoldRule.digits,
      FoldRule.ya,
    ]);
  });

  test('two literals that fold to the same key collide', () {
    const literals = <MatchingLiteral>[
      MatchingLiteral('فاطمة', name: 'with-teh-marbuta'),
      MatchingLiteral('فاطمه', name: 'with-heh'),
    ];
    final report = audit(literals, fold: Fold.loose);
    expect(report.collisions, hasLength(1));
    final collision = report.collisions.single;
    expect(collision.key, 'فاطمه');
    expect(collision.message, contains('with-teh-marbuta'));
    expect(collision.message, contains('with-heh'));
  });

  test('the same list is clean under the strict fold', () {
    const literals = <MatchingLiteral>[
      MatchingLiteral('فاطمة', name: 'with-teh-marbuta'),
      MatchingLiteral('فاطمه', name: 'with-heh'),
    ];
    expect(audit(literals).isClean, isTrue);
  });

  test('describe joins every finding', () {
    const literals = <MatchingLiteral>[
      MatchingLiteral('والـباقي؟', name: 'ask-for-more'),
      MatchingLiteral('عايز ٢', name: 'add-two'),
    ];
    final lines = audit(literals).describe().split('\n');
    expect(lines, hasLength(2));
    expect(lines.first, startsWith('ask-for-more'));
    expect(lines.last, startsWith('add-two'));
  });
}
