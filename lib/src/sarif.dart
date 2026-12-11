/// Writes findings as SARIF, the format GitHub code scanning reads.
library;

import 'scan.dart';

/// The id the rule is reported under, matching the lint's diagnostic name.
const String sarifRuleId = 'fold_literal';

/// Builds a SARIF 2.1.0 log for [findings].
///
/// When [rootPath] is given, file paths are written relative to it and tagged
/// with the `%SRCROOT%` base id, which is what code scanning expects.
Map<String, Object?> buildSarif(
  List<Finding> findings, {
  String toolVersion = '0.3.0',
  String? rootPath,
  String informationUri = 'https://github.com/Ghon4/arabic_guard',
}) {
  final results = <Map<String, Object?>>[];
  for (final finding in findings) {
    results.add(<String, Object?>{
      'ruleId': sarifRuleId,
      'level': 'warning',
      'message': <String, Object?>{'text': finding.issue.message},
      'locations': <Map<String, Object?>>[
        <String, Object?>{
          'physicalLocation': <String, Object?>{
            'artifactLocation': <String, Object?>{
              'uri': _uriOf(finding.path, rootPath),
              if (rootPath != null) 'uriBaseId': '%SRCROOT%',
            },
            'region': <String, Object?>{
              'startLine': finding.line,
              'startColumn': finding.column,
              'endLine': finding.line,
              'endColumn': finding.column + finding.literal.length,
            },
          },
        },
      ],
      'partialFingerprints': <String, Object?>{
        'arabicGuard/v1': finding.fingerprint,
      },
    });
  }
  return <String, Object?>{
    r'$schema': 'https://json.schemastore.org/sarif-2.1.0.json',
    'version': '2.1.0',
    'runs': <Map<String, Object?>>[
      <String, Object?>{
        'tool': <String, Object?>{
          'driver': <String, Object?>{
            'name': 'arabic_guard',
            'informationUri': informationUri,
            'version': toolVersion,
            'rules': <Map<String, Object?>>[
              <String, Object?>{
                'id': sarifRuleId,
                'name': 'FoldLiteral',
                'shortDescription': <String, Object?>{
                  'text':
                      'A matching literal carries a character the fold would '
                          'change.',
                },
                'fullDescription': <String, Object?>{
                  'text':
                      'The literal is compared against folded text, but it is '
                          'not written in its folded form, so a folded input can '
                          'never match it as written.',
                },
                'helpUri': informationUri,
                'defaultConfiguration': <String, Object?>{'level': 'warning'},
              },
            ],
          },
        },
        'results': results,
      },
    ],
  };
}

String _uriOf(String path, String? rootPath) {
  var relative = path;
  if (rootPath != null) {
    final prefix = rootPath.endsWith('/') ? rootPath : '$rootPath/';
    if (path.startsWith(prefix)) relative = path.substring(prefix.length);
  }
  return relative.replaceAll('\\', '/');
}
