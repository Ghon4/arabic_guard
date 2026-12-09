import 'package:arabic_guard/arabic_guard.dart';

/// The phrases an ordering bot matches a customer's message against.
///
/// Written the way they are written in the app: typed by hand, on a phone,
/// with the letters that keyboard offered at the time.
const phrases = <MatchingLiteral>[
  MatchingLiteral('تمت الإضافة إلى طلبك', name: 'added-to-order'),
  MatchingLiteral('تم إضافة الصنف', name: 'item-added'),
  MatchingLiteral('والـباقي؟', name: 'ask-for-more'),
  MatchingLiteral('عايز أضيف ٢ كمان', name: 'add-two-more'),
];

void main() {
  final report = audit(phrases, fold: Fold.strict);
  if (report.isClean) {
    print('Nothing to fix: ${report.describe()}');
    return;
  }
  print(report.describe());
  print('');
  print('Fixed literals:');
  for (final literal in phrases) {
    print('  ${literal.name}: "${Fold.strict.fold(literal.value)}"');
  }
}
