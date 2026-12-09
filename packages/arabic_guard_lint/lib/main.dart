/// The analysis server entry point for the arabic_guard lint.
library;

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/fold_literal_fix.dart';
import 'src/fold_literal_rule.dart';

/// The plugin the analysis server loads.
final plugin = ArabicGuardPlugin();

/// Registers the guard's rule and its quick fix.
class ArabicGuardPlugin extends Plugin {
  @override
  String get name => 'arabic_guard';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(FoldLiteralRule());
    registry.registerFixForRule(FoldLiteralRule.code, FoldLiteralFix.new);
  }
}
