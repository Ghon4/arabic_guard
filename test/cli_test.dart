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

  group('--fix', () {
    // A small package on disk, written the way the literals get written. The
    // first literal appears twice, once with a name and once without.
    const unfolded = '''
import 'package:arabic_guard/arabic_guard.dart';

const phrases = <MatchingLiteral>[
  MatchingLiteral('والـباقي؟', name: 'ask-for-more'),
  MatchingLiteral('عايز أضيف ٢ كمان', name: 'add-two-more'),
  MatchingLiteral('والـباقي؟'),
];
''';

    // The same file once every literal the fold changes is written folded.
    // The import, the blank lines and the `name:` labels did not move.
    const folded = '''
import 'package:arabic_guard/arabic_guard.dart';

const phrases = <MatchingLiteral>[
  MatchingLiteral('والباقي؟', name: 'ask-for-more'),
  MatchingLiteral('عايز اضيف 2 كمان', name: 'add-two-more'),
  MatchingLiteral('والباقي؟'),
];
''';

    String fixturePath() => '${workspace.path}/package/lib/phrases.dart';

    void writeFixture() {
      write('package/pubspec.yaml', 'name: phrases\n');
      write('package/lib/phrases.dart', unfolded);
    }

    test('rewrites the literals and leaves the rest of the file alone',
        () async {
      writeFixture();
      final result =
          await guard(<String>['${workspace.path}/package', '--fix']);
      expect(result.exitCode, 0);
      expect(File(fixturePath()).readAsStringSync(), folded);
    });

    test('reports each literal it changed, every copy of it', () async {
      writeFixture();
      final result =
          await guard(<String>['${workspace.path}/package', '--fix']);
      expect(
        result.stdout,
        contains(
          '/package/lib/phrases.dart:4:19: ask-for-more ("والـباقي؟") -> '
          '"والباقي؟"',
        ),
      );
      expect(
        result.stdout,
        contains('/package/lib/phrases.dart:6:19: "والـباقي؟" -> "والباقي؟"'),
      );
      expect(result.stdout, contains('3 literals rewritten in 1 file'));
    });

    test('a second run finds nothing to change', () async {
      writeFixture();
      await guard(<String>['${workspace.path}/package', '--fix']);
      final second =
          await guard(<String>['${workspace.path}/package', '--fix']);
      expect(second.exitCode, 0);
      expect(second.stdout, contains('Nothing to fix'));
      expect(File(fixturePath()).readAsStringSync(), folded);
    });

    test('leaves a package that is already folded alone', () async {
      write('package/lib/phrases.dart', folded);
      final result =
          await guard(<String>['${workspace.path}/package', '--fix']);
      expect(result.exitCode, 0);
      expect(result.stdout, contains('Nothing to fix'));
    });

    test('refuses a SARIF report rather than writing one', () async {
      writeFixture();
      final result = await guard(<String>[
        '${workspace.path}/package',
        '--fix',
        '--format',
        'sarif',
      ]);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('--fix'));
      expect(File(fixturePath()).readAsStringSync(), unfolded);
    });

    test('refuses a JSON report rather than writing one', () async {
      writeFixture();
      final result = await guard(<String>[
        '${workspace.path}/package',
        '--fix',
        '--format',
        'json',
      ]);
      expect(result.exitCode, 2);
      expect(result.stderr, contains('--fix'));
      expect(File(fixturePath()).readAsStringSync(), unfolded);
    });

    test('writes the report where --output points', () async {
      writeFixture();
      final output = '${workspace.path}/fix.log';
      final result = await guard(<String>[
        '${workspace.path}/package',
        '--fix',
        '--output',
        output,
      ]);
      expect(result.exitCode, 0);
      expect(result.stdout, isEmpty);
      expect(File(output).readAsStringSync(), contains('3 literals rewritten'));
      expect(File(fixturePath()).readAsStringSync(), folded);
    });

    test('honours --fold, so a fold that changes nothing changes nothing',
        () async {
      writeFixture();
      final result = await guard(<String>[
        '${workspace.path}/package',
        '--fix',
        '--fold',
        'none',
      ]);
      expect(result.exitCode, 0);
      expect(result.stdout, contains('Nothing to fix'));
      expect(File(fixturePath()).readAsStringSync(), unfolded);
    });
  });
}
