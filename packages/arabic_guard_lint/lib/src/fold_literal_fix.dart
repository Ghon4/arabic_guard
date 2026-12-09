/// The quick fix that rewrites a flagged literal in its folded form.
library;

import 'package:analysis_server_plugin/edit/change_builder/change_builder.dart';
import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:arabic_guard/arabic_guard.dart';

import 'fold_config.dart';

/// Rewrites the literal a [FoldLiteralRule] flagged into its folded form.
class FoldLiteralFix extends ResolvedCorrectionProducer {
  /// Builds the fix.
  FoldLiteralFix({required super.context});

  /// The kind of change this fix makes.
  static const FixKind fix = FixKind(
    'dart fix: fold literal',
    DartFixKindPriority.standard,
    'Rewrite the literal in its folded form',
  );

  @override
  FixKind? get fixKind => fix;

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.acrossSingleFile;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final target = node;
    if (target is! StringLiteral) return;
    final value = target.stringValue;
    if (value == null) return;
    final fold = resolveFoldForPath(
      unitResult.session.resourceProvider,
      unitResult.path,
    );
    final replacement = foldedLiteralSource(value, fold);
    if (replacement == target.toSource()) return;
    await builder.addDartFileEdit(unitResult.file.path, (editBuilder) {
      editBuilder.addSimpleReplacement(
        SourceRange(target.offset, target.length),
        replacement,
      );
    });
  }
}

/// The source text of [value] written in the form [fold] leaves it in.
///
/// Returns a single-quoted literal with the quote, backslash and dollar
/// escaped, which is what [FoldLiteralFix] writes into the file.
String foldedLiteralSource(String value, Folding fold) {
  final folded = fold.fold(value);
  final escaped = folded
      .replaceAll('\\', '\\\\')
      .replaceAll("'", "\\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');
  return "'$escaped'";
}
