import 'package:arabic_guard/arabic_guard.dart';
import 'package:test/test.dart';

/// The phrase list the ordering bot matches a customer's message against,
/// exactly as it is kept in the app.
const phrases = <MatchingLiteral>[
  MatchingLiteral('تمت الاضافة الي طلبك', name: 'added-to-order/ar'),
  MatchingLiteral('تم اضافة الصنف', name: 'item-added/ar'),
  MatchingLiteral('والباقي؟', name: 'ask-for-more/ar'),
  MatchingLiteral('عايز اضيف كمان', name: 'add-more/ar'),
  MatchingLiteral('الطلب وصل', name: 'order-arrived/ar'),
  MatchingLiteral('المطعم مقفول', name: 'shop-closed/ar'),
  MatchingLiteral('التوصيل بكام', name: 'delivery-fee/ar'),
];

void main() {
  test('every phrase survives the fold the bot applies', () {
    final report = audit(phrases, fold: Fold.strict);
    expect(report.isClean, isTrue, reason: report.describe());
  });

  test('the guard catches the three mistakes that shipped', () {
    const broken = <MatchingLiteral>[
      // A digit typed on an Arabic keyboard.
      MatchingLiteral('عايز ٢ كمان', name: 'add-two-more/ar'),
      // A tatweel left in from typing the phrase on a phone.
      MatchingLiteral('والـباقي؟', name: 'ask-for-more/ar'),
      // The old spelling, kept after the normaliser started folding ى.
      MatchingLiteral('الطلب وصلى', name: 'order-arrived-old/ar'),
    ];
    final report = audit(broken, fold: Fold.strict);
    expect(report.isClean, isFalse);
    expect(report.issues, hasLength(3));
    expect(report.issues.map((issue) => issue.literal.name), <String>[
      'add-two-more/ar',
      'ask-for-more/ar',
      'order-arrived-old/ar',
    ]);
    expect(report.issues.map((issue) => issue.rule), <FoldRule>[
      FoldRule.digits,
      FoldRule.tatweel,
      FoldRule.ya,
    ]);
  });

  test('folding the literal is the fix, and it passes', () {
    const broken = <MatchingLiteral>[
      MatchingLiteral('عايز ٢ كمان', name: 'add-two-more/ar'),
      MatchingLiteral('والـباقي؟', name: 'ask-for-more/ar'),
      MatchingLiteral('الطلب وصلى', name: 'order-arrived-old/ar'),
    ];
    final fixed = <MatchingLiteral>[
      for (final literal in broken)
        MatchingLiteral(
          Fold.strict.fold(literal.value),
          name: literal.name,
        ),
    ];
    expect(audit(fixed).isClean, isTrue);
  });
}
