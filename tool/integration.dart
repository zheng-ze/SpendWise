import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'integration_devices.dart';
import 'integration_plan.dart';

const _usageExitCode = 64;
const _interruptExitCode = 130;
const _driveTimeout = Duration(minutes: 45);
const _drainTimeout = Duration(seconds: 30);
const _screenshotsPath = 'build/integration_screenshots';
const _resultsPath = 'build/integration';

final Uri _app = Platform.script.resolve('../app/');

Future<void> main(List<String> arguments) async {
  final RunRequest request;
  try {
    request = parseArguments(arguments);
  } on FormatException catch (error) {
    _fail(error.message);
    return;
  }
  if (!File.fromUri(_app.resolve(request.target)).existsSync()) {
    _fail('No such flow: ${request.flow}');
    return;
  }

  final available = await availablePlatforms();
  final missing = unavailableRequests(request, available);
  if (missing.isNotEmpty) {
    _fail('Not available on this machine: ${_names(missing)}');
    return;
  }

  final selected = platformsToRun(request, available);
  final skipped = FlowPlatform.values.toSet().difference(selected);
  if (Platform.isMacOS) await _keepDisplayAwake();
  final results = <FlowPlatform, bool>{};
  final interrupted = Completer<void>();
  final interrupt = ProcessSignal.sigint.watch().listen((_) {
    if (!interrupted.isCompleted) interrupted.complete();
  });
  for (final platform in selected) {
    if (interrupted.isCompleted) break;
    results[platform] = await _runOn(platform, request, interrupted.future);
  }
  await interrupt.cancel();

  _report(results, skipped);
  exitCode = runPassed(request, results) ? 0 : 1;
  if (interrupted.isCompleted) exitCode = _interruptExitCode;
}

Future<void> _keepDisplayAwake() async {
  await Process.start('caffeinate', [
    '-d',
    '-w',
    '$pid',
  ], mode: ProcessStartMode.detached);
}

void _fail(String message) {
  stderr.writeln(message);
  exitCode = _usageExitCode;
}

String _names(Iterable<FlowPlatform> platforms) =>
    platforms.map((platform) => platform.name).join(', ');

void _report(Map<FlowPlatform, bool> results, Set<FlowPlatform> skipped) {
  for (final MapEntry(:key, :value) in results.entries) {
    stdout.writeln('${key.name}: ${value ? 'passed' : 'FAILED'}');
  }
  if (skipped.isNotEmpty) stdout.writeln('skipped: ${_names(skipped)}');
  if (results.keys.every((platform) => !platform.isPhone)) {
    stdout.writeln('No phone layout ran.');
  }
}

Future<bool> _runOn(
  FlowPlatform platform,
  RunRequest request,
  Future<void> interrupted,
) async {
  stdout.writeln('== ${platform.name}');
  final results = _emptyResults(platform);
  final DeviceLease lease;
  try {
    lease = await leaseDevice(platform, results, interrupted);
  } on Exception catch (error) {
    stderr.writeln('${platform.name}: $error');
    return false;
  }

  try {
    return await _drive(results, lease.id, request.target, interrupted);
  } finally {
    await lease.release();
  }
}

Directory _emptyResults(FlowPlatform platform) {
  final results = Directory.fromUri(
    _app.resolve('$_resultsPath/${platform.name}/'),
  );
  if (results.existsSync()) results.deleteSync(recursive: true);
  return results..createSync(recursive: true);
}

Future<bool> _drive(
  Directory results,
  String deviceID,
  String target,
  Future<void> interrupted,
) async {
  final screenshots = Directory.fromUri(_app.resolve(_screenshotsPath));
  if (screenshots.existsSync()) screenshots.deleteSync(recursive: true);

  final log = File.fromUri(results.uri.resolve('drive.log')).openWrite();
  final process = await Process.start(
    'flutter',
    [
      'drive',
      '--driver=test_driver/integration_test.dart',
      '--target=$target',
      '-d',
      deviceID,
    ],
    workingDirectory: _app.toFilePath(),
    runInShell: Platform.isWindows,
  );
  Future<void> killWhenInterrupted() async {
    await interrupted;
    await _killTree(process);
  }

  unawaited(killWhenInterrupted());
  final output = [
    _copy(process.stdout, stdout, log),
    _copy(process.stderr, stderr, log),
  ];
  final drained = [for (final copy in output) copy.asFuture<void>()];
  final code = await process.exitCode.timeout(
    _driveTimeout,
    onTimeout: () async {
      await _killTree(process);
      return 1;
    },
  );
  await Future.wait(drained).timeout(_drainTimeout, onTimeout: () => []);
  for (final copy in output) {
    await copy.cancel();
  }
  await log.close();

  if (screenshots.existsSync()) {
    screenshots.renameSync(results.uri.resolve('screenshots').toFilePath());
  }
  return code == 0;
}

Future<void> _killTree(Process process) async {
  if (!Platform.isWindows) {
    process.kill();
    return;
  }
  await Process.run('taskkill', ['/T', '/F', '/PID', '${process.pid}']);
}

StreamSubscription<String> _copy(
  Stream<List<int>> source,
  IOSink console,
  IOSink log,
) {
  const decoder = Utf8Decoder(allowMalformed: true);
  return source.transform(decoder).listen((text) {
    console.write(text);
    log.write(text);
  });
}
