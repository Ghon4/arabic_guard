/// The rule that flags a matching literal a fold would change.
library;

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:arabic_guard/arabic_guard.dart';

import 'fold_config.dart';

/// Flags a literal that is matched against folded text but is not written in
/// its folded form.
///
/// The rule recognises the guard's API by name: `MatchingLiteral('...')`, and
/// the literals listed in `allLiteralsFoldStable([...])` or passed to
/// `foldStable(...)`. Matching by name keeps the rule working in files whose
/// imports have not resolved yet, which is when an editor most wants the
/// warning.
class FoldLiteralRule extends AnalysisRule {
  /// Builds the rule.
  FoldLiteralRule()
    : super(
        name: ruleName,
        description:
            'Finds a matching literal that the configured fold would change.',
      );

  /// The name this rule goes by in analysis options and ignore comments.
  static const String ruleName = 'fold_literal';

  /// The diagnostic this rule reports.
  static const LintCode code = LintCode(
    ruleName,
    'This literal carries {0}, which {1} folding changes, so a folded input '
    'can never match it as written. Write it as "{2}".',
    correctionMessage: 'Rewrite the literal in its folded form.',
  );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _FoldLiteralVisitor(
      this,
      resolveFold(context.package?.root),
    );
    registry.addInstanceCreationExpression(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

class _FoldLiteralVisitor extends SimpleAstVisitor<void> {
  _FoldLiteralVisitor(this.rule, this.fold);

  final FoldLiteralRule rule;
  final Folding fold;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.type.name.lexeme != 'MatchingLiteral') return;
    final arguments = node.argumentList.arguments;
    if (arguments.isEmpty) return;
    _check(arguments.first);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name != 'allLiteralsFoldStable' && name != 'foldStable') return;
    for (final argument in node.argumentList.arguments) {
      if (argument is ListLiteral) {
        for (final element in argument.elements) {
          _check(element);
        }
      } else {
        _check(argument);
      }
    }
  }

  void _check(AstNode node) {
    if (node is! StringLiteral) return;
    final value = node.stringValue;
    if (value == null || value.isEmpty) return;
    final report = auditText(value, fold: fold);
    if (report.issues.isEmpty) return;
    final issue = report.issues.first;
    rule.reportAtNode(
      node,
      arguments: <Object>[
        describeCharacter(issue.character),
        fold.description,
        fold.fold(value),
      ],
    );
  }
}
