import 'package:arabic_guard/arabic_guard.dart';
import 'package:test/test.dart';

void main() {
  group('zero-width rule', () {
    test('removes the non-joiner and the joiner', () {
      const fold = Fold(<FoldRule>{FoldRule.zeroWidth});
      expect(fold.fold('محمد\u200cعلي'), 'محمدعلي');
      expect(fold.fold('محمد\u200dعلي'), 'محمدعلي');
      expect(fold.fold('\u200fمرحبا\u200e'), 'مرحبا');
    });

    test('is off in strict and loose', () {
      expect(Fold.strict.has(FoldRule.zeroWidth), isFalse);
      expect(Fold.loose.changes('محمد\u200cعلي'), isFalse);
    });
  });

  group('Persian letter rule', () {
    test('folds keheh, farsi yeh and ae', () {
      const fold = Fold(<FoldRule>{FoldRule.persian});
      expect(fold.fold('کتاب'), 'كتاب');
      expect(fold.fold('ی'), 'ي');
      expect(fold.fold('ە'), 'ه');
    });

    test('is off in strict and loose', () {
      expect(Fold.loose.changes('کتاب'), isFalse);
    });
  });

  group('hamza rule', () {
    test('folds hamza on waw and on yeh, and drops a standalone hamza', () {
      const fold = Fold(<FoldRule>{FoldRule.hamza});
      expect(fold.fold('مؤمن'), 'مومن');
      expect(fold.fold('رئيس'), 'رييس');
      expect(fold.fold('شيء'), 'شي');
    });

    test('is off in strict and loose', () {
      expect(Fold.loose.changes('مؤمن'), isFalse);
    });
  });

  group('lam-alef rule', () {
    test('writes the ligatures out', () {
      const fold = Fold(<FoldRule>{FoldRule.lamAlef});
      expect(fold.fold('\uFEFB'), 'لا');
      expect(fold.fold('\uFEF7'), 'لا');
      expect(fold.fold('\uFEF5'), 'لا');
    });

    test('is off in strict and loose', () {
      expect(Fold.loose.changes('\uFEFB'), isFalse);
    });
  });

  test('Fold.all carries every rule', () {
    expect(Fold.all.rules, FoldRule.values.toSet());
    expect(Fold.all.description, contains('zero-width'));
    expect(Fold.all.description, contains('lam-alef ligature'));
  });

  test('a rule can be switched on alone', () {
    const fold = Fold(<FoldRule>{FoldRule.taMarbuta, FoldRule.zeroWidth});
    expect(fold.fold('فاطمة\u200c'), 'فاطمه');
    expect(fold.changes('أحمد'), isFalse);
  });

  group('a fold the package does not model', () {
    test('is checked character by character', () {
      // A normaliser that also folds the Persian gaf, which no rule covers.
      String normalize(String text) => text.replaceAll('گ', 'ك');
      final report = auditText(
        'گوشت',
        fold: CustomFold(normalize, name: 'app normaliser'),
      );
      final issue = report.issues.single;
      expect(issue.character, 'گ');
      expect(issue.folded, 'ك');
      expect(issue.index, 0);
      expect(issue.rule, isNull);
      expect(issue.ruleName, 'app normaliser');
      expect(
        issue.message,
        '"گوشت": "گ" at index 0 becomes "ك" under app normaliser folding, so a '
        'folded input can never match this literal as written.',
      );
    });

    test('names the literal it was declared with', () {
      const literals = <MatchingLiteral>[
        MatchingLiteral('تمت الاضافة', name: 'added-to-order'),
        MatchingLiteral('گوشت مشوي', name: 'grilled-meat'),
      ];
      final report = audit(
        literals,
        fold: CustomFold((text) => text.replaceAll('گ', 'ك')),
      );
      expect(report.issues, hasLength(1));
      expect(report.issues.single.literal.name, 'grilled-meat');
    });

    test('falls back to the whole literal when several letters change together',
        () {
      // Only folds a lam followed by an alef, so no single character changes.
      String normalize(String text) => text.replaceAll('لا', 'L');
      final report = auditText(
        'لا شكرا',
        fold: CustomFold(normalize, name: 'pair fold'),
      );
      expect(report.issues, hasLength(1));
      expect(report.issues.single.index, 0);
      expect(report.issues.single.folded, 'L شكرا');
    });

    test('reports nothing when the literal survives', () {
      final report = auditText(
        'تمت الاضافة',
        fold: CustomFold((text) => text.replaceAll('گ', 'ك')),
      );
      expect(report.isClean, isTrue);
      expect(report.describe(), 'All 1 literals survive custom folding.');
    });

    test('collisions use the custom fold', () {
      const literals = <MatchingLiteral>[
        MatchingLiteral('گوشت', name: 'with-gaf'),
        MatchingLiteral('كوشت', name: 'with-kaf'),
      ];
      final report = audit(
        literals,
        fold: CustomFold((text) => text.replaceAll('گ', 'ك')),
      );
      expect(report.collisions, hasLength(1));
      expect(report.collisions.single.key, 'كوشت');
    });
  });
}
