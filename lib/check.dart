/// Checking a package from the command line.
///
/// ```dart
/// import 'package:arabic_guard/check.dart';
///
/// void main() {
///   final findings = checkSource('lib/phrases.dart', source);
///   for (final finding in findings) {
///     print(finding.message);
///   }
/// }
/// ```
///
/// The command line built on this lives in `bin/arabic_guard.dart`.
library;

export 'src/char_names.dart' show describeCharacter, nameOfCodePoint;
export 'src/config.dart'
    show
        configFileName,
        defaultFold,
        foldByName,
        foldRuleByName,
        parseFoldConfig;
export 'src/fix.dart' show FixEdit, FixedSource, fixSource, foldedLiteralSource;
export 'src/fold.dart' show CustomFold, Fold, FoldRule, Folding;
export 'src/report.dart'
    show FoldCollision, FoldIssue, FoldReport, audit, auditText;
export 'src/sarif.dart' show buildSarif, sarifRuleId;
export 'src/scan.dart' show Finding, SourceLiteral, checkSource, scanSource;
