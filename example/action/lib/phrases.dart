import 'package:arabic_guard/arabic_guard.dart';

/// The phrases this package answers to, written in the folded form, so a
/// folded message still matches them.
const phrases = <MatchingLiteral>[
  MatchingLiteral('والباقي؟', name: 'ask-for-more'),
  MatchingLiteral('فاتحين امتي؟', name: 'are-you-open'),
  MatchingLiteral('عندك 2 كيلو؟', name: 'two-kilos'),
];

void main() {
  print(audit(phrases).describe());
}
