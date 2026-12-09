import 'package:arabic_guard/arabic_guard.dart';
import 'package:arabic_guard/testing.dart';
import 'package:test/test.dart';

void main() {
  const clean = <MatchingLiteral>[
    MatchingLiteral('تمت الاضافة الي طلبك', name: 'added-to-order'),
    MatchingLiteral('والباقي؟', name: 'ask-for-more'),
  ];

  test('the matcher passes a clean list', () {
    expect(clean, allLiteralsFoldStable());
  });

  test('the matcher takes a single literal and a single string', () {
    expect(clean.first, allLiteralsFoldStable());
    expect('تمت الاضافة', foldStable());
  });

  test('the matcher fails with the offending character and the literal', () {
    const broken = <MatchingLiteral>[
      MatchingLiteral('عايز ٢ كمان', name: 'add-two-more'),
    ];
    expect(
      () => expect(broken, allLiteralsFoldStable()),
      throwsA(
        isA<TestFailure>().having(
          (failure) => failure.message,
          'message',
          allOf(contains('add-two-more'), contains('"٢"'), contains('"2"')),
        ),
      ),
    );
  });

  test('the matcher honours the fold it is given', () {
    const literal = <MatchingLiteral>[
      MatchingLiteral('فاطمة', name: 'name'),
    ];
    expect(literal, allLiteralsFoldStable());
    expect(
      () => expect(literal, allLiteralsFoldStable(fold: Fold.loose)),
      throwsA(isA<TestFailure>()),
    );
  });

  test('the matcher rejects something that is not a literal', () {
    expect(
      () => expect(42, allLiteralsFoldStable()),
      throwsA(isA<TestFailure>()),
    );
  });
}
