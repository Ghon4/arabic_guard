/// The entry point the analysis server loads for this plugin.
///
/// The analysis server imports `lib/main.dart` and reads the top-level
/// `plugin` variable from it, so this file stays and re-exports the library
/// that carries the package's name.
library;

export 'arabic_guard_lint.dart';
