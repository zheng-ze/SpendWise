import 'dart:convert';

import 'integration_plan.dart';

sealed class Failure {
  const Failure();
}

final class FailedTests extends Failure {
  const FailedTests({
    required this.folder,
    required this.file,
    required this.count,
  });

  final String folder;
  final String file;
  final int count;
}

final class FailedFlow extends Failure {
  const FailedFlow({
    required this.platform,
    required this.group,
    required this.name,
  });

  final FlowPlatform platform;
  final String group;
  final String name;
}

class JobResults {
  const JobResults({this.failures = const [], this.finished = false});

  final List<Failure> failures;
  final bool finished;
}

typedef ResultFile = ({String name, int attempt});

final _resultFileName = RegExp(r'^results-(.+)\.(\d+)\.json$');
const _passed = 'success';

Map<String, ResultFile> latestResultFiles(Iterable<String> names) {
  final latest = <String, ResultFile>{};
  for (final match in names.map(_resultFileName.firstMatch).nonNulls) {
    final job = match[1]!;
    final attempt = int.parse(match[2]!);
    if (attempt < (latest[job]?.attempt ?? 0)) continue;
    latest[job] = (name: match.input, attempt: attempt);
  }
  return latest;
}

Object? _decoded(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}

String _repositoryPath(String path, String folder) {
  if (!path.startsWith('/')) return '$folder/$path';
  return path.substring(path.lastIndexOf('/$folder/test/') + 1);
}

JobResults parseTestResults(String text, {required String folder}) {
  final events = const LineSplitter().convert(text).map(_decoded).toList();
  final suitePaths = <int, String>{};
  final testSuites = <int, int>{};
  final failedTests = <int>[];
  var done = false;
  for (final event in events) {
    switch (event) {
      case {
        'type': 'suite',
        'suite': {'id': final int id, 'path': final String path},
      }:
        suitePaths[id] = _repositoryPath(path, folder);
      case {
        'type': 'testStart',
        'test': {'id': final int id, 'suiteID': final int suite},
      }:
        testSuites[id] = suite;
      case {
            'type': 'testDone',
            'testID': final int id,
            'result': final String result,
          }
          when result != _passed:
        failedTests.add(id);
      case {'type': 'done', 'success': bool()}:
        done = true;
    }
  }
  final counts = <String, int>{};
  for (final path in failedTests.map((id) => suitePaths[testSuites[id]])) {
    if (path != null) counts[path] = (counts[path] ?? 0) + 1;
  }
  return JobResults(
    failures: [
      for (final file in counts.keys.toList()..sort())
        FailedTests(folder: folder, file: file, count: counts[file]!),
    ],
    finished: done && !events.contains(null),
  );
}

JobResults parseFlowResults(String text, {required FlowPlatform platform}) {
  if (_decoded(text) case {
    'groups': final Map<String, Object?> groups,
    'passed': final List<Object?> passed,
  }) {
    return JobResults(
      failures: [
        for (final MapEntry(key: group, value: names) in groups.entries)
          for (final name in _strings(names))
            if (!passed.contains(name))
              FailedFlow(platform: platform, group: group, name: name),
      ],
      finished: true,
    );
  }
  return const JobResults();
}

Iterable<String> _strings(Object? list) =>
    list is List<Object?> ? list.whereType<String>() : const [];
