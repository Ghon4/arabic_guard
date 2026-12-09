import 'package:arabic_guard/adapters.dart';
import 'package:arabic_guard/arabic_guard.dart';
import 'package:arabic_text_search/arabic_text_search.dart';
import 'package:dartarabic/dartarabic.dart';
import 'package:nass/nass.dart' as nass;
import 'package:test/test.dart';

void main() {
  group('arabic_text_search', () {
    final fold = arabicTextSearchFold(const ArabicNormalizer().normalize);

    test('folds the characters from the three incidents', () {
      expect(fold.fold('والـباقي؟'), 'والباقي؟');
      expect(fold.fold('فاتحين امتى؟'), 'فاتحين امتي؟');
      expect(fold.fold('عندك ٢ كيلو'), 'عندك 2 كيلو');
    });

    test('flags the literal the bot shipped', () {
      final report = audit(<MatchingLiteral>[
        MatchingLiteral('والباقي؟'),
        MatchingLiteral('والـباقي؟'),
      ], fold: fold);
      expect(report.issues, hasLength(1));
      expect(report.issues.single.literal.value, 'والـباقي؟');
      expect(report.issues.single.ruleName, 'ArabicNormalizer');
    });
  });

  group('nass', () {
    final loose = nassFold(
      (text) => nass.normalize(text, level: nass.Level.loose),
    );
    final search = nassFold(
      (text) => nass.normalize(text, level: nass.Level.search),
    );

    test('loose folds tatweel, alef maqsura and digits', () {
      expect(loose.fold('والـباقي؟'), 'والباقي');
      expect(loose.fold('فاتحين امتى؟'), 'فاتحين امتي');
      expect(loose.fold('عندك ٢ كيلو'), 'عندك 2 كيلو');
    });

    test('loose folds ta marbuta and search does not', () {
      expect(loose.fold('الكفتة متوفرة؟'), 'الكفته متوفره');
      expect(search.fold('الكفتة متوفرة؟'), 'الكفتة متوفرة');
    });

    test('a literal written in the folded form is clean', () {
      expect(auditText('والباقي', fold: loose).isClean, isTrue);
    });
  });

  group('dartarabic', () {
    final fold = dartArabicFold(
      (text) => DartArabic.normalizeAlef(
        DartArabic.stripTatweel(
          DartArabic.stripTashkeel(DartArabic.normalizeLetters(text)),
        ),
      ),
    );

    test('folds tatweel and the alef forms', () {
      expect(fold.fold('والـباقي؟'), 'والباقي؟');
      expect(fold.fold('أحمد'), 'احمد');
    });

    test('turns alef maqsura into alef, not into ya', () {
      expect(fold.fold('امتى'), 'امتا');
      final report = auditText('فاتحين امتى؟', fold: fold);
      expect(report.issues.single.character, 'ى');
      expect(report.issues.single.folded, 'ا');
    });

    test('a literal written in this fold is clean', () {
      expect(auditText('والباقي؟', fold: fold).isClean, isTrue);
    });
  });

  test('an adapter carries the normaliser name into the message', () {
    final fold =
        foldingFrom((text) => text.replaceAll('ـ', ''), name: 'my fold');
    final report = auditText('والـباقي؟', fold: fold);
    expect(report.issues.single.ruleName, 'my fold');
  });
}
