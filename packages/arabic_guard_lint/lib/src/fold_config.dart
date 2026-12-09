/// Reads the fold the lint checks literals against.
library;

import 'package:analyzer/file_system/file_system.dart';
import 'package:arabic_guard/check.dart';

export 'package:arabic_guard/check.dart'
    show
        configFileName,
        defaultFold,
        foldByName,
        foldRuleByName,
        parseFoldConfig;

/// The fold configured at [root], or [defaultFold].
Folding resolveFold(Folder? root) {
  if (root == null) return defaultFold;
  final file = root.getFile(configFileName);
  if (!file.exists) return defaultFold;
  return _parseOr(file.readAsStringSync());
}

/// The fold configured for the package that owns [filePath], or [defaultFold].
///
/// Walks up from the file to the nearest [configFileName], stopping at the
/// first directory that holds a `pubspec.yaml`.
Folding resolveFoldForPath(ResourceProvider provider, String filePath) {
  final context = provider.pathContext;
  var directory = context.dirname(filePath);
  while (true) {
    final config = provider.getFile(context.join(directory, configFileName));
    if (config.exists) return _parseOr(config.readAsStringSync());
    if (provider.getFile(context.join(directory, 'pubspec.yaml')).exists) {
      return defaultFold;
    }
    final parent = context.dirname(directory);
    if (parent == directory) return defaultFold;
    directory = parent;
  }
}

Folding _parseOr(String source) {
  try {
    return parseFoldConfig(source);
  } on FormatException {
    return defaultFold;
  }
}
