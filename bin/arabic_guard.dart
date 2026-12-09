/// Checks the guard's literals in a package.
///
/// ```sh
/// dart run arabic_guard . --format text
/// dart run arabic_guard . --format sarif --output arabic-guard.sarif
/// ```
library;

import 'dart:convert';
import 'dart:io';

import 'package:arabic_guard/check.dart';

const String _version = '0.2.0';

const Set<String> _skippedDirectories = <String>{
  '.dart_tool',
  '.git',
  '.pub-cache',
  'build',
  'doc',
};

const String _usage = '''
Checks matching literals against the fold they will be compared under.

Usage: dart run arabic_guard [options] [paths...]

Options:
  --fold <name>      Fold to check against: none, digits, strict, loose, all.
                     Defaults to the fold in arabic_guard.yaml, else strict.
  --config <file>    Read the fold from this file instead of arabic_guard.yaml.
  --format <name>    text (default), sarif, or json.
  --output <file>    Write the report to this file instead of stdout.
  --exclude <name>   Skip a directory with this name. Repeatable.
  -h, --help         Show this message.
  --version          Show the version.

Exits 0 when every literal survives the fold, 1 when one does not, and 2 when
the arguments or the configuration cannot be read.
''';

Future<void> main(List<String> arguments) async {
  List<String> paths = <String>[];
  String? foldName;
  String? configPath;
  var format = 'text';
  String? outputPath;
  final excluded = <String>{};

  for (var i = 0; i < arguments.length; i++) {
    final argument = arguments[i];
    String next(String name) {
      if (i + 1 >= arguments.length) {
        stderr.writeln('arabic_guard: $name needs a value');
        exit(2);
      }
      return arguments[++i];
    }

    switch (argument) {
      case '-h':
      case '--help':
        stdout.write(_usage);
        return;
      case '--version':
        stdout.writeln(_version);
        return;
      case '--fold':
        foldName = next('--fold');
      case '--config':
        configPath = next('--config');
      case '--format':
        format = next('--format');
      case '--output':
        outputPath = next('--output');
      case '--exclude':
        excluded.add(next('--exclude'));
      default:
        if (argument.startsWith('-')) {
          stderr.writeln('arabic_guard: unknown option $argument');
          stderr.write(_usage);
          exit(2);
        }
        paths.add(argument);
    }
  }

  if (format != 'text' && format != 'sarif' && format != 'json') {
    stderr.writeln('arabic_guard: unknown format $format');
    exit(2);
  }
  if (paths.isEmpty) paths = <String>['.'];

  final Folding fold;
  try {
    fold = _resolveFold(foldName, configPath, paths.first);
  } on FormatException catch (error) {
    stderr.writeln('arabic_guard: ${error.message}');
    exit(2);
  } on FileSystemException catch (error) {
    stderr.writeln('arabic_guard: ${error.message}');
    exit(2);
  }

  final findings = <Finding>[];
  final files = <String>[];
  for (final path in paths) {
    final entity = FileSystemEntity.typeSync(path);
    if (entity == FileSystemEntityType.notFound) {
      stderr.writeln('arabic_guard: no such file or directory: $path');
      exit(2);
    }
    final candidates = entity == FileSystemEntityType.directory
        ? _dartFilesUnder(path, excluded)
        : <String>[path];
    for (final file in candidates) {
      final source = File(file).readAsStringSync();
      files.add(file);
      findings.addAll(checkSource(file, source, fold: fold));
    }
  }

  final report = switch (format) {
    'sarif' => const JsonEncoder.withIndent(
        '  ',
      ).convert(
          buildSarif(findings, toolVersion: _version, rootPath: _root(paths))),
    'json' => const JsonEncoder.withIndent('  ').convert(<String, Object?>{
        'fold': fold.description,
        'files': files.length,
        'findings': <Map<String, Object?>>[
          for (final finding in findings)
            <String, Object?>{
              'path': finding.path,
              'line': finding.line,
              'column': finding.column,
              'character': finding.issue.character,
              'characterName': describeCharacter(finding.issue.character),
              'folded': finding.issue.folded,
              'literal': finding.literal.value,
              'kind': finding.literal.kind,
              'name': finding.literal.name,
              'message': finding.issue.message,
            },
        ],
      }),
    _ => _text(findings, fold),
  };

  if (outputPath == null) {
    stdout.writeln(report);
  } else {
    File(outputPath).writeAsStringSync('$report\n');
  }
  if (format != 'text') {
    stderr.writeln(
      'arabic_guard: ${findings.length} findings in ${files.length} files '
      '(${fold.description} folding)',
    );
  }
  exit(findings.isEmpty ? 0 : 1);
}

Folding _resolveFold(String? foldName, String? configPath, String firstPath) {
  if (foldName != null) {
    final named = foldByName(foldName);
    if (named == null) throw FormatException('unknown fold "$foldName"');
    return named;
  }
  if (configPath != null) {
    return parseFoldConfig(File(configPath).readAsStringSync());
  }
  final root = FileSystemEntity.isDirectorySync(firstPath)
      ? firstPath
      : File(firstPath).parent.path;
  final config = File(_join(root, configFileName));
  if (config.existsSync()) return parseFoldConfig(config.readAsStringSync());
  return defaultFold;
}

String _root(List<String> paths) {
  if (paths.length != 1) return Directory.current.path;
  final path = paths.first;
  return FileSystemEntity.isDirectorySync(path)
      ? Directory(path).absolute.path
      : File(path).absolute.parent.path;
}

String _join(String directory, String name) {
  if (directory.endsWith('/')) return '$directory$name';
  return '$directory/$name';
}

Iterable<String> _dartFilesUnder(String path, Set<String> excluded) sync* {
  final directory = Directory(path);
  final entries = directory.listSync(recursive: true, followLinks: false);
  final files = <String>[];
  for (final entry in entries) {
    if (entry is! File) continue;
    if (!entry.path.endsWith('.dart')) continue;
    final parts = entry.path.split('/');
    final skipped = parts.any(
      (part) => _skippedDirectories.contains(part) || excluded.contains(part),
    );
    if (skipped) continue;
    files.add(entry.path);
  }
  files.sort();
  yield* files;
}

String _text(List<Finding> findings, Folding fold) {
  if (findings.isEmpty) {
    return 'Every matching literal survives ${fold.description} folding.';
  }
  final buffer = StringBuffer();
  for (final finding in findings) {
    buffer.writeln(finding.message);
  }
  buffer.write(
    '${findings.length} findings under ${fold.description} folding.',
  );
  return buffer.toString();
}
