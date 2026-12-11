/// Rewrites the literals a fold changes, in the source text itself.
library;

import 'fold.dart';
import 'scan.dart';

/// One literal the fix rewrote, and what it says now.
class FixEdit {
  /// Builds an edit.
  const FixEdit({
    required this.path,
    required this.value,
    required this.folded,
    required this.line,
    required this.column,
    this.name,
  });

  /// The file the literal is in.
  final String path;

  /// The literal as it was written, escapes decoded.
  final String value;

  /// The literal as it is written now.
  final String folded;

  /// The line the literal starts on, counting from 1.
  final int line;

  /// The column the literal starts at, counting from 1.
  final int column;

  /// The `name:` label of the `MatchingLiteral`, when it has one.
  final String? name;

  /// How the literal is named in a report, the way a finding names it.
  String get label => name == null ? '"$value"' : '$name ("$value")';

  /// A sentence naming the file, the place, the literal and its folded form.
  String get message => '$path:$line:$column: $label -> "$folded"';

  @override
  String toString() => message;
}

/// Source text after a fix, and every literal that changed in it.
class FixedSource {
  /// Builds the result.
  const FixedSource({required this.source, required this.edits});

  /// The source, with each changed literal written in its folded form.
  final String source;

  /// The literals that changed, in the order they appear in the file.
  final List<FixEdit> edits;

  /// Whether anything changed.
  bool get isChanged => edits.isNotEmpty;

  @override
  String toString() => edits.map((edit) => edit.message).join('\n');
}

/// Rewrites every literal in [source] that [fold] would change.
///
/// Only the literal text is replaced. Every other byte of [source] is the byte
/// it was: the same lines, the same comments, the same quote around the
/// literal, the same `name:` beside it. A literal the fold already leaves
/// alone is not touched, so a fold being idempotent means running the fix on
/// its own output changes nothing.
FixedSource fixSource(
  String path,
  String source, {
  Folding fold = Fold.strict,
}) {
  final edits = <FixEdit>[];
  final buffer = StringBuffer();
  var at = 0;
  for (final literal in scanSource(source)) {
    final folded = fold.fold(literal.value);
    if (folded == literal.value) continue;
    final place = sourcePlace(source, literal.offset);
    edits.add(
      FixEdit(
        path: path,
        value: literal.value,
        folded: folded,
        line: place.line,
        column: place.column,
        name: literal.name,
      ),
    );
    buffer.write(source.substring(at, literal.offset));
    buffer.write(foldedLiteralSource(literal.value, fold));
    at = literal.offset + literal.length;
  }
  if (edits.isEmpty) {
    return FixedSource(source: source, edits: const <FixEdit>[]);
  }
  buffer.write(source.substring(at));
  return FixedSource(source: buffer.toString(), edits: edits);
}

/// The source text of [value] written the way [fold] leaves it.
///
/// A single-quoted literal with the backslash, the quote and the dollar
/// escaped, so Dart reads back exactly the folded text. The command line
/// writes this into the file, and so does the editor's quick fix.
String foldedLiteralSource(String value, Folding fold) {
  final escaped = fold
      .fold(value)
      .replaceAll('\\', '\\\\')
      .replaceAll("'", "\\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');
  return "'$escaped'";
}
