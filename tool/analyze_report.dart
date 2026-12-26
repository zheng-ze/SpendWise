import 'dart:convert';
import 'dart:io';

const canaryPath = 'lint_canary/lib/canary.dart';
const canaryCode = 'seam_7';
const _canaryExitCode = 1;
const _pluginDidNotRun =
    'analyze_report: the spendwise_lints analyzer plugin did not run: '
    '$canaryPath did not report $canaryCode, so every plugin rule is off. '
    'Check that packages/spendwise_lints resolves and compiles.';

typedef _Diagnostic = ({
  String severity,
  String code,
  String path,
  int line,
  int column,
  String message,
});

List<String> analysisProblems({
  required String output,
  required int exitCode,
  required String root,
}) {
  final diagnostics = _parse(output);
  if (diagnostics == null) {
    return [
      output,
      'analyze_report: dart analyze exited $exitCode without a readable report',
    ];
  }
  final canary = diagnostics.where(_isCanary).toList();
  final others = [
    for (final diagnostic in diagnostics)
      if (!_isCanary(diagnostic)) _describe(diagnostic, root),
  ];
  final problems = [...others, if (canary.length != 1) _pluginDidNotRun];
  if (problems.isNotEmpty || exitCode == _canaryExitCode) return problems;
  return ['analyze_report: dart analyze exited $exitCode'];
}

List<_Diagnostic>? _parse(String output) {
  try {
    final report = jsonDecode(output);
    if (report case {'diagnostics': final List<Object?> entries}) {
      final diagnostics = entries.map(_diagnostic).nonNulls.toList();
      if (diagnostics.length == entries.length) return diagnostics;
    }
    return null;
  } on FormatException {
    return null;
  }
}

_Diagnostic? _diagnostic(Object? entry) {
  if (entry case {
    'severity': final String severity,
    'code': final String code,
    'problemMessage': final String problem,
    'location': {
      'file': final String path,
      'range': {'start': {'line': final int line, 'column': final int column}},
    },
  }) {
    final correction = entry['correctionMessage'];
    return (
      severity: severity,
      code: code,
      path: path.replaceAll(r'\', '/'),
      line: line,
      column: column,
      message: correction is String ? '$problem $correction' : problem,
    );
  }
  return null;
}

bool _isCanary(_Diagnostic diagnostic) =>
    diagnostic.code == canaryCode && diagnostic.path.endsWith('/$canaryPath');

String _describe(_Diagnostic diagnostic, String root) {
  final (:severity, :code, :path, :line, :column, :message) = diagnostic;
  final prefix = '${root.replaceAll(r'\', '/')}/';
  final shown = path.startsWith(prefix) ? path.substring(prefix.length) : path;
  return '${severity.toLowerCase()} - $shown:$line:$column - $message - $code';
}

Future<void> main(List<String> arguments) async {
  final output = await stdin.transform(utf8.decoder).join();
  final problems = analysisProblems(
    output: output,
    exitCode: int.parse(arguments.single),
    root: Directory.current.resolveSymbolicLinksSync(),
  );
  if (problems.isEmpty) return;
  problems.forEach(stderr.writeln);
  exitCode = 1;
}
