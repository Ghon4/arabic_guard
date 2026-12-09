/// Readable names for the characters an Arabic fold changes.
///
/// The guard uses these in messages so a failure says `ـ (U+0640 TATWEEL)`
/// rather than a character you cannot see.
library;

/// A readable name for [character], such as `"ـ" (U+0640 TATWEEL)`.
///
/// Returns `U+XXXX` when the character has no name here, and the character in
/// quotes when it is not a single code point.
String describeCharacter(String character) {
  final runes = character.runes.toList();
  if (runes.length != 1) return '"$character"';
  final rune = runes.single;
  final hex = rune.toRadixString(16).toUpperCase().padLeft(4, '0');
  final name = nameOfCodePoint(rune);
  if (name == null) return 'U+$hex';
  return '"${String.fromCharCode(rune)}" (U+$hex $name)';
}

/// The Unicode name of [rune] for the characters a fold touches, or `null`.
String? nameOfCodePoint(int rune) {
  if (rune >= 0x0660 && rune <= 0x0669) {
    return 'ARABIC-INDIC DIGIT ${_digitNames[rune - 0x0660]}';
  }
  if (rune >= 0x06F0 && rune <= 0x06F9) {
    return 'EXTENDED ARABIC-INDIC DIGIT ${_digitNames[rune - 0x06F0]}';
  }
  if (rune >= 0xFEF5 && rune <= 0xFEFC) return 'LAM-ALEF LIGATURE';
  return _names[rune];
}

const List<String> _digitNames = <String>[
  'ZERO',
  'ONE',
  'TWO',
  'THREE',
  'FOUR',
  'FIVE',
  'SIX',
  'SEVEN',
  'EIGHT',
  'NINE',
];

const Map<int, String> _names = <int, String>{
  0x0621: 'HAMZA',
  0x0622: 'ALEF WITH MADDA ABOVE',
  0x0623: 'ALEF WITH HAMZA ABOVE',
  0x0624: 'WAW WITH HAMZA ABOVE',
  0x0625: 'ALEF WITH HAMZA BELOW',
  0x0626: 'YEH WITH HAMZA ABOVE',
  0x0629: 'TEH MARBUTA',
  0x0640: 'TATWEEL',
  0x0649: 'ALEF MAKSURA',
  0x064B: 'ARABIC FATHATAN',
  0x064C: 'ARABIC DAMMATAN',
  0x064D: 'ARABIC KASRATAN',
  0x064E: 'ARABIC FATHA',
  0x064F: 'ARABIC DAMMA',
  0x0650: 'ARABIC KASRA',
  0x0651: 'ARABIC SHADDA',
  0x0652: 'ARABIC SUKUN',
  0x0653: 'ARABIC MADDAH ABOVE',
  0x0654: 'ARABIC HAMZA ABOVE',
  0x0655: 'ARABIC HAMZA BELOW',
  0x0656: 'ARABIC SUBSCRIPT ALEF',
  0x0657: 'ARABIC INVERTED DAMMA',
  0x0658: 'ARABIC MARK NOON GHUNNA',
  0x0659: 'ARABIC ZWARAKAY',
  0x065A: 'ARABIC VOWEL SIGN SMALL V ABOVE',
  0x065B: 'ARABIC VOWEL SIGN INVERTED SMALL V ABOVE',
  0x065C: 'ARABIC VOWEL SIGN DOT BELOW',
  0x065D: 'ARABIC REVERSED DAMMA',
  0x065E: 'ARABIC FATHA WITH TWO DOTS',
  0x065F: 'ARABIC WAVY HAMZA BELOW',
  0x0670: 'ARABIC LETTER SUPERSCRIPT ALEF',
  0x0671: 'ARABIC LETTER ALEF WASLA',
  0x06A9: 'ARABIC LETTER KEHEH',
  0x06C0: 'ARABIC LETTER HEH WITH YEH ABOVE',
  0x06CC: 'ARABIC LETTER FARSI YEH',
  0x06D5: 'ARABIC LETTER AE',
  0x200C: 'ZERO WIDTH NON-JOINER',
  0x200D: 'ZERO WIDTH JOINER',
  0x200E: 'LEFT-TO-RIGHT MARK',
  0x200F: 'RIGHT-TO-LEFT MARK',
  0x202A: 'LEFT-TO-RIGHT EMBEDDING',
  0x202B: 'RIGHT-TO-LEFT EMBEDDING',
  0x202C: 'POP DIRECTIONAL FORMATTING',
  0x202D: 'LEFT-TO-RIGHT OVERRIDE',
  0x202E: 'RIGHT-TO-LEFT OVERRIDE',
  0x2066: 'LEFT-TO-RIGHT ISOLATE',
  0x2067: 'RIGHT-TO-LEFT ISOLATE',
  0x2068: 'FIRST STRONG ISOLATE',
  0x2069: 'POP DIRECTIONAL ISOLATE',
  0xFEFF: 'ZERO WIDTH NO-BREAK SPACE',
};
