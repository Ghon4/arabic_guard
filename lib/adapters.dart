/// Folds that match the normalisers other Arabic packages ship.
///
/// The guard only knows what the fold tells it, so the fold has to be the one
/// your matching code actually applies. Each adapter below takes that
/// normaliser's own function and returns a [Folding] that calls it, so the
/// guard and your matching code cannot drift apart.
///
/// ```dart
/// import 'package:arabic_guard/adapters.dart';
/// import 'package:arabic_text_search/arabic_text_search.dart';
///
/// const normalizer = ArabicNormalizer();
/// final fold = arabicTextSearchFold(normalizer.normalize);
/// ```
///
/// The package does not depend on any of these libraries. Pass the function
/// yourself; the adapter is a name, a place to hang the documentation, and a
/// label that shows up in failure messages.
library;

import 'src/fold.dart';

/// A fold that runs [normalize], named [name] in messages.
Folding foldingFrom(String Function(String) normalize,
        {required String name}) =>
    CustomFold(normalize, name: name);

/// The fold `package:arabic_text_search` applies.
///
/// Pass its normaliser's method: `arabicTextSearchFold(const
/// ArabicNormalizer().normalize)`. Turn its options off and pass the same
/// configuration to both, or the guard will check a fold you do not use.
Folding arabicTextSearchFold(String Function(String) normalize) =>
    foldingFrom(normalize, name: 'ArabicNormalizer');

/// The fold `package:nass` applies.
///
/// Pass the level your search uses: `nassFold((text) => normalize(text, level:
/// Level.loose))`. `Level.loose` is the one that folds letters; the other
/// levels leave them alone.
Folding nassFold(String Function(String) normalize) =>
    foldingFrom(normalize, name: 'nass');

/// The fold `package:dartarabic` applies.
///
/// dartarabic ships steps rather than one normaliser, so pass the pipeline you
/// run before matching, for example:
///
/// ```dart
/// final fold = dartArabicFold((text) => DartArabic.normalizeLetters(
///       DartArabic.stripTatweel(DartArabic.stripTashkeel(text)),
///     ));
/// ```
Folding dartArabicFold(String Function(String) normalize) =>
    foldingFrom(normalize, name: 'dartarabic');
