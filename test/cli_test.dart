import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  late Directory workspace;

  setUp(() {
    workspace = Directory.systemTemp.createTempSync('arabic_guard_cli');
  });

  tearDown(() {
    workspace.deleteSync(recursive: true);
  });

  Future<ProcessResult> guard(List<String> arguments) => Process.run(
        Platform.resolvedExecutable,
        <String>['run', 'bin/arabic_guard.dart', ...arguments],
      );

  void write(String name, String content) {
    final file = File('${workspace.path}/$name');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  test('exits 1 and points at the literal that cannot match', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والـباقي؟');");
    final result = await guard(<String>[workspace.path]);
    expect(result.exitCode, 1);
    expect(result.stdout, contains('U+0640'));
    expect(result.stdout, contains('lib/phrases.dart:1:27'));
  });

  test('exits 0 when every literal survives the fold', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والباقي؟');");
    final result = await guard(<String>[workspace.path]);
    expect(result.exitCode, 0);
    expect(result.stdout, contains('survives'));
  });

  test('writes SARIF where it is told', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والـباقي؟');");
    final output = '${workspace.path}/report.sarif';
    final result = await guard(<String>[
      workspace.path,
      '--format',
      'sarif',
      '--output',
      output,
    ]);
    expect(result.exitCode, 1);
    final sarif =
        jsonDecode(File(output).readAsStringSync()) as Map<String, Object?>;
    expect(sarif['version'], '2.1.0');
    final run = (sarif['runs'] as List<Object?>).single as Map<String, Object?>;
    expect(run['results'], hasLength(1));
  });

  test('--fold overrides the configured fold', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والـباقي؟');");
    final result = await guard(<String>[workspace.path, '--fold', 'none']);
    expect(result.exitCode, 0);
  });

  test('reads arabic_guard.yaml', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والـباقي؟');");
    write('arabic_guard.yaml', 'fold: none\n');
    final result = await guard(<String>[workspace.path]);
    expect(result.exitCode, 0);
  });

  test('an unknown fold exits 2', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والباقي؟');");
    final result = await guard(<String>[workspace.path, '--fold', 'nope']);
    expect(result.exitCode, 2);
    expect(result.stderr, contains('unknown fold'));
  });

  test('a missing path exits 2', () async {
    final result = await guard(<String>['${workspace.path}/nope']);
    expect(result.exitCode, 2);
  });

  test('a config typo exits 2 rather than passing quietly', () async {
    write('lib/phrases.dart', "const a = MatchingLiteral('والباقي؟');");
    write('arabic_guard.yaml', 'fold: losse\n');
    final result = await guard(<String>[workspace.path]);
    expect(result.exitCode, 2);
    expect(result.stderr, contains('unknown fold'));
  });
}
