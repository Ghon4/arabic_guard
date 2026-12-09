/// One string your code matches Arabic text against.
///
/// A phrase list entry, a map key, a switch case, the source of a [RegExp].
/// Give it a [name] so a failure says where it lives rather than printing a
/// bare string.
class MatchingLiteral {
  /// Declares a literal and, optionally, where it is kept.
  const MatchingLiteral(this.value, {this.name});

  /// The literal exactly as it appears in your code.
  final String value;

  /// Where the literal lives, for the failure message. A file, a constant
  /// name, a key in a phrase list.
  final String? name;

  /// How the literal is named in a failure message.
  String get label => name == null ? '"$value"' : '$name ("$value")';

  @override
  String toString() => 'MatchingLiteral($label)';
}
