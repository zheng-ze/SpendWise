import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

import '../integration_test/support/flow_results.dart';
import '../integration_test/support/report_keys.dart';

const _outputDirectory = 'build/integration_screenshots';
const _resultsFile = 'build/integration_results.json';
const _driverTimeout = Duration(minutes: 40);

Future<void> main() => integrationDriver(
  timeout: _driverTimeout,
  writeResponseOnFailure: true,
  responseDataCallback: _checkReport,
);

Future<void> _checkReport(Map<String, dynamic>? data) async {
  _writeScreenshots(data?[screenshotsKey] as Map<String, dynamic>?);
  _writeResults(flowResults(data));
  final declared = _names(data?[declaredKey]);
  final missing = declared.difference(_names(data?[passedKey]));
  if (declared.isNotEmpty && missing.isEmpty) return;
  throw StateError('Flows declared: ${declared.length}, not passed: $missing');
}

Set<String> _names(Object? value) =>
    (value as List<dynamic>? ?? const []).cast<String>().toSet();

void _writeResults(Map<String, Object?>? results) {
  if (results == null) return;
  File(_resultsFile)
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(results));
}

void _writeScreenshots(Map<String, dynamic>? shots) {
  if (shots == null) return;
  final directory = Directory(_outputDirectory)..createSync(recursive: true);
  for (final MapEntry(key: name, value: png) in shots.entries) {
    final bytes = base64Decode(png as String);
    File('${directory.path}/$name.png').writeAsBytesSync(bytes);
  }
}
