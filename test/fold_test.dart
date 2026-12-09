import 'package:arabic_guard/arabic_guard.dart';
import 'package:test/test.dart';

void main() {
  group('digits', () {
    test('Arabic-Indic digits become ASCII', () {
      expect(Fold.digitsOnly.fold('٦ قطع'), '6 قطع');
      expect(Fold.digitsOnly.fold('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    });

    test('extended Arabic-Indic digits become ASCII', () {
      expect(Fold.digitsOnly.fold('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });

    test('ASCII digits are left alone', () {
      expect(Fold.digitsOnly.changes('0123456789'), isFalse);
    });
  });

  group('tatweel', () {
    test('is removed', () {
      expect(Fold.strict.fold('والـباقي؟'), 'والباقي؟');
      expect(Fold.strict.fold('محـــمد'), 'محمد');
    });
  });

  group('harakat', () {
    test('are removed', () {
      expect(Fold.strict.fold('مُحَمَّدٌ'), 'محمد');
      expect(Fold.strict.fold('فَاطِمَة'), 'فاطمة');
    });

    test('superscript alef is removed', () {
      expect(Fold.strict.fold('هٰذا'), 'هذا');
    });
  });

  group('alef forms', () {
    test('fold to bare alef', () {
      expect(Fold.strict.fold('أحمد'), 'احمد');
      expect(Fold.strict.fold('إبراهيم'), 'ابراهيم');
      expect(Fold.strict.fold('آمن'), 'امن');
      expect(Fold.strict.fold('ٱلله'), 'الله');
    });
  });

  group('alef maqsura', () {
    test('becomes yeh', () {
      expect(Fold.strict.fold('على'), 'علي');
      expect(Fold.strict.fold('مصطفى'), 'مصطفي');
    });
  });

  group('teh marbuta', () {
    test('strict leaves it alone', () {
      expect(Fold.strict.fold('فاطمة'), 'فاطمة');
      expect(Fold.strict.has(FoldRule.taMarbuta), isFalse);
    });

    test('loose folds it to heh', () {
      expect(Fold.loose.fold('فاطمة'), 'فاطمه');
      expect(Fold.loose.fold('فاطمه'), 'فاطمه');
    });
  });

  test('pinned from the app this came from', () {
    expect(Fold.loose.fold('فاتحين امتى؟'), 'فاتحين امتي؟');
    expect(Fold.loose.fold('الكفتة متوفرة؟'), 'الكفته متوفره؟');
    expect(Fold.loose.fold('أبو ٣٠ و ۲'), 'ابو 30 و 2');
  });

  test('nothing else is touched', () {
    expect(Fold.loose.changes('café 123 مرحبا'), isFalse);
    expect(Fold.loose.changes('🙂'), isFalse);
    expect(Fold.loose.fold('طلبك'), 'طلبك');
  });

  test('folding is idempotent', () {
    const samples = <String>[
      'مُحَمَّـــدٌ',
      'أَحْمَد ٢٠٢٦',
      'على ۱۲۳',
      'فَاطِمَةُ الزَّهْرَاء',
      '🙂 وَالـباقي؟',
    ];
    for (final sample in samples) {
      for (final fold in <Fold>[
        Fold.none,
        Fold.digitsOnly,
        Fold.strict,
        Fold.loose,
        Fold.all,
      ]) {
        final once = fold.fold(sample);
        expect(fold.fold(once), once, reason: 'fold $fold on "$sample"');
      }
    }
  });

  test('surrogate pairs survive', () {
    expect(Fold.loose.fold('🙂ـ🙂'), '🙂🙂');
  });

  test('none changes nothing', () {
    expect(Fold.none.changes('مُحَمَّد ٦'), isFalse);
  });

  test('description names the rules', () {
    expect(Fold.strict.description,
        'digits, tatweel, harakat, alef, alef maqsura');
    expect(Fold.loose.description, contains('teh marbuta'));
    expect(Fold.none.description, 'no folding');
  });
}
