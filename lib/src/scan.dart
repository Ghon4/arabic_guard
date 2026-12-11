/// Finds the literals the guard checks in Dart source.
library;

import 'char_names.dart';
import 'fold.dart';
import 'report.dart';

/// A literal the guard would check, and where it sits in its file.
class SourceLiteral {
  /// Builds a literal.
  const SourceLiteral({
    required this.value,
    required this.offset,
    required this.length,
    required this.kind,
    this.name,
  });

  /// The literal's text, with escapes decoded.
  final String value;

  /// Where the literal starts, in UTF-16 code units.
  final int offset;

  /// How many code units the literal occupies, quotes included.
  final int length;

  /// The guard call it belongs to: `MatchingLiteral`, `allLiteralsFoldStable`
  /// or `foldStable`.
  final String kind;

  /// The `name:` label of a [MatchingLiteral], when it has one.
  final String? name;
}

/// One character a fold would change, in one literal, at one place.
class Finding {
  /// Builds a finding.
  const Finding({
    required this.path,
    required this.literal,
    required this.issue,
    required this.line,
    required this.column,
  });

  /// The file the literal is in.
  final String path;

  /// The literal.
  final SourceLiteral literal;

  /// The character the fold changes.
  final FoldIssue issue;

  /// The line the literal starts on, counting from 1.
  final int line;

  /// The column the literal starts at, counting from 1.
  final int column;

  /// A sentence naming the file, the place, the character and the fix.
  String get message {
    final change = issue.folded.isEmpty
        ? 'which is removed by'
        : 'which becomes "${issue.folded}" under';
    return '$path:$line:$column: ${issue.literal.label} carries '
        '${describeCharacter(issue.character)} $change ${issue.ruleName} '
        'folding, so a folded input can never match it as written.';
  }

  /// A stable key for the same problem in the same place, for tooling that
  /// tracks a finding across runs.
  String get fingerprint => '$path|$line|$column|${issue.character}';
}

/// Finds every literal the guard would check in [source].
List<SourceLiteral> scanSource(String source) {
  final tokens = _tokenize(source);
  final found = <SourceLiteral>[];
  final seen = <int>{};
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (token.kind != _TokenKind.identifier) continue;
    final kind = token.text;
    if (kind != 'MatchingLiteral' &&
        kind != 'allLiteralsFoldStable' &&
        kind != 'foldStable') {
      continue;
    }
    if (i + 1 >= tokens.length || tokens[i + 1].text != '(') continue;
    final close = _closingParen(tokens, i + 1);
    if (close < 0) continue;
    final strings = _stringsIn(tokens, i + 1, close);
    if (kind == 'MatchingLiteral') {
      if (strings.isEmpty) continue;
      final value = strings.first;
      if (!seen.add(value.offset)) continue;
      found.add(
        SourceLiteral(
          value: value.value,
          offset: value.offset,
          length: value.end - value.offset,
          kind: kind,
          name: _labelOf(tokens, i + 1, close),
        ),
      );
      continue;
    }
    for (final value in strings) {
      if (!seen.add(value.offset)) continue;
      found.add(
        SourceLiteral(
          value: value.value,
          offset: value.offset,
          length: value.end - value.offset,
          kind: kind,
        ),
      );
    }
  }
  return found;
}

/// Checks [source] against [fold], reporting each literal that changes.
///
/// A literal with several characters the fold touches is reported once, on the
/// first of them, so a tool sees one problem per literal.
List<Finding> checkSource(
  String path,
  String source, {
  Folding fold = Fold.strict,
}) {
  final findings = <Finding>[];
  for (final literal in scanSource(source)) {
    final report = auditText(literal.value, fold: fold);
    if (report.issues.isEmpty) continue;
    final place = sourcePlace(source, literal.offset);
    findings.add(
      Finding(
        path: path,
        literal: literal,
        issue: report.issues.first,
        line: place.line,
        column: place.column,
      ),
    );
  }
  return findings;
}

/// The line and column of [offset] in [source], both counting from 1.
({int line, int column}) sourcePlace(String source, int offset) {
  var line = 1;
  var lineStart = 0;
  for (var i = 0; i < offset && i < source.length; i++) {
    if (source.codeUnitAt(i) == 0x0A) {
      line++;
      lineStart = i + 1;
    }
  }
  return (line: line, column: offset - lineStart + 1);
}

enum _TokenKind { identifier, string, punctuation }

class _Token {
  _Token(this.kind, this.text, this.offset, this.end, {this.value});
  final _TokenKind kind;
  final String text;
  final int offset;
  final int end;
  final String? value;
}

class _StringSpan {
  _StringSpan(this.value, this.offset, this.end);
  final String value;
  final int offset;
  final int end;
}

List<_StringSpan> _stringsIn(List<_Token> tokens, int open, int close) {
  final spans = <_StringSpan>[];
  var i = open + 1;
  while (i < close) {
    final token = tokens[i];
    if (token.kind != _TokenKind.string || token.value == null) {
      i++;
      continue;
    }
    // A `name:` label is a label, not matched text.
    if (i >= 1 &&
        tokens[i - 1].text == ':' &&
        i >= 2 &&
        tokens[i - 2].text == 'name') {
      i++;
      continue;
    }
    var value = token.value!;
    var end = token.end;
    var next = i + 1;
    while (next < close && tokens[next].kind == _TokenKind.string) {
      final other = tokens[next];
      if (other.value == null) break;
      value += other.value!;
      end = other.end;
      next++;
    }
    spans.add(_StringSpan(value, token.offset, end));
    i = next;
  }
  return spans;
}

String? _labelOf(List<_Token> tokens, int open, int close) {
  for (var i = open + 1; i + 2 < close; i++) {
    if (tokens[i].text == 'name' &&
        tokens[i + 1].text == ':' &&
        tokens[i + 2].kind == _TokenKind.string) {
      return tokens[i + 2].value;
    }
  }
  return null;
}

int _closingParen(List<_Token> tokens, int open) {
  var depth = 0;
  for (var i = open; i < tokens.length; i++) {
    final text = tokens[i].text;
    if (tokens[i].kind != _TokenKind.punctuation) continue;
    if (text == '(') depth++;
    if (text == ')') {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

List<_Token> _tokenize(String source) {
  final tokens = <_Token>[];
  final length = source.length;
  var i = 0;
  while (i < length) {
    final unit = source.codeUnitAt(i);
    if (unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D) {
      i++;
      continue;
    }
    if (unit == 0x2F && i + 1 < length) {
      final next = source.codeUnitAt(i + 1);
      if (next == 0x2F) {
        final newline = source.indexOf('\n', i);
        i = newline < 0 ? length : newline + 1;
        continue;
      }
      if (next == 0x2A) {
        var depth = 1;
        i += 2;
        while (i < length && depth > 0) {
          if (source.startsWith('/*', i)) {
            depth++;
            i += 2;
          } else if (source.startsWith('*/', i)) {
            depth--;
            i += 2;
          } else {
            i++;
          }
        }
        continue;
      }
    }
    if ((unit == 0x72 || unit == 0x52) && i + 1 < length) {
      final next = source.codeUnitAt(i + 1);
      if (next == 0x27 || next == 0x22) {
        i = _readString(source, i + 1, tokens, raw: true, prefix: i);
        continue;
      }
    }
    if (unit == 0x27 || unit == 0x22) {
      i = _readString(source, i, tokens, raw: false);
      continue;
    }
    if (_isIdentifierStart(unit)) {
      final start = i;
      i++;
      while (i < length && _isIdentifierPart(source.codeUnitAt(i))) {
        i++;
      }
      tokens.add(
        _Token(_TokenKind.identifier, source.substring(start, i), start, i),
      );
      continue;
    }
    tokens.add(_Token(_TokenKind.punctuation, source[i], i, i + 1));
    i++;
  }
  return tokens;
}

bool _isIdentifierStart(int unit) =>
    (unit >= 0x41 && unit <= 0x5A) ||
    (unit >= 0x61 && unit <= 0x7A) ||
    unit == 0x5F ||
    unit == 0x24 ||
    unit > 0x7F;

bool _isIdentifierPart(int unit) =>
    _isIdentifierStart(unit) || (unit >= 0x30 && unit <= 0x39);

int _readString(
  String source,
  int quoteAt,
  List<_Token> tokens, {
  required bool raw,
  int? prefix,
}) {
  final length = source.length;
  final quote = source.codeUnitAt(quoteAt);
  var triple = false;
  var i = quoteAt + 1;
  if (i + 1 < length &&
      source.codeUnitAt(i) == quote &&
      source.codeUnitAt(i + 1) == quote) {
    triple = true;
    i += 2;
  }
  final buffer = StringBuffer();
  var interpolated = false;
  while (i < length) {
    final unit = source.codeUnitAt(i);
    if (!raw && unit == 0x5C) {
      final escape = _readEscape(source, i);
      buffer.write(escape.text);
      i = escape.end;
      continue;
    }
    if (unit == quote) {
      if (!triple) {
        i++;
        break;
      }
      if (i + 2 < length &&
          source.codeUnitAt(i + 1) == quote &&
          source.codeUnitAt(i + 2) == quote) {
        i += 3;
        break;
      }
      buffer.writeCharCode(unit);
      i++;
      continue;
    }
    if (!triple && (unit == 0x0A || unit == 0x0D)) break;
    if (!raw && unit == 0x24) interpolated = true;
    buffer.writeCharCode(unit);
    i++;
  }
  final start = prefix ?? quoteAt;
  tokens.add(
    _Token(
      _TokenKind.string,
      source.substring(start, i),
      start,
      i,
      value: interpolated ? null : buffer.toString(),
    ),
  );
  return i;
}

({String text, int end}) _readEscape(String source, int at) {
  final length = source.length;
  if (at + 1 >= length) return (text: '\\', end: at + 1);
  final unit = source.codeUnitAt(at + 1);
  switch (unit) {
    case 0x6E:
      return (text: '\n', end: at + 2);
    case 0x72:
      return (text: '\r', end: at + 2);
    case 0x74:
      return (text: '\t', end: at + 2);
    case 0x62:
      return (text: '\b', end: at + 2);
    case 0x66:
      return (text: '\f', end: at + 2);
    case 0x76:
      return (text: '\v', end: at + 2);
    case 0x78:
      if (at + 3 < length) {
        final value = int.tryParse(
          source.substring(at + 2, at + 4),
          radix: 16,
        );
        if (value != null) {
          return (text: String.fromCharCode(value), end: at + 4);
        }
      }
      return (text: 'x', end: at + 2);
    case 0x75:
      if (at + 2 < length && source.codeUnitAt(at + 2) == 0x7B) {
        final close = source.indexOf('}', at + 3);
        if (close > 0) {
          final value = int.tryParse(
            source.substring(at + 3, close),
            radix: 16,
          );
          if (value != null) {
            return (text: String.fromCharCode(value), end: close + 1);
          }
        }
        return (text: 'u', end: at + 2);
      }
      if (at + 5 < length) {
        final value = int.tryParse(
          source.substring(at + 2, at + 6),
          radix: 16,
        );
        if (value != null) {
          return (text: String.fromCharCode(value), end: at + 6);
        }
      }
      return (text: 'u', end: at + 2);
    default:
      return (text: String.fromCharCode(unit), end: at + 2);
  }
}
