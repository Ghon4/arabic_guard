/// Fails a test when an Arabic matching literal carries a character that your
/// normaliser would fold away.
///
/// The bug this catches is quiet. You fold the customer's text before you
/// match it: digits, tatweel, `ى` to `ي`. Your phrase list is written by hand,
/// on a phone, and one entry keeps the letter the fold changes. The fold runs
/// on one side only, the comparison returns false, nothing throws, and the
/// customer's message goes unanswered.
///
/// ```dart
/// import 'package:arabic_guard/arabic_guard.dart';
///
/// const phrases = <MatchingLiteral>[
///   MatchingLiteral('تمت الإضافة إلى طلبك', name: 'added-to-order'),
///   MatchingLiteral('والـباقي؟', name: 'ask-for-more'),
/// ];
///
/// void main() {
///   final report = audit(phrases);
///   print(report.describe());
/// }
/// ```
///
/// The fold lives here too, so the guard and the code it guards agree on the
/// rules. Use [Fold.strict] in both places, or whatever fold your app already
/// applies; the guard is only as honest as the fold you hand it.
library;

export 'src/char_names.dart' show describeCharacter, nameOfCodePoint;
export 'src/fold.dart';
export 'src/literal.dart';
export 'src/report.dart';
