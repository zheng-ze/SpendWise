import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'ci_plan.dart';
import 'flow_shards.dart';
import 'git_changed.dart';
import 'integration_devices.dart';
import 'integration_plan.dart';
import 'repo_files.dart';
import 'repo_packages.dart';

const _usage =
    'usage: dart tool/integration.dart [--platform <name>]... '
    '[--flow <name>... | --base <ref>]';
const _usageExitCode = 64;
const _noPackagesExitCode = 1;
const _interruptExitCode = 130;
const _flutterTimeout = Duration(minutes: 45);
const _drainTimeout = Duration(seconds: 30);
const _screenshotsPath = 'build/integration_screenshots';
const _resultsPath = 'build/integration';

final Uri _app = Platform.script.resolve('../app/');

Future<void> main(List<String> arguments) async {
  final RunRequest? request;
  try {
    request = _requestFor(arguments);
  } on FormatException catch (error) {
    _fail('${error.message}\n$_usage');
    return;
  } on GitFailure catch (failure) {
    _fail(failure.message, gitFailureExitCode);
    return;
  }
  if (request == null) return;
  final available = await availablePlatforms();
  final missing = unavailableRequests(request, available);
  if (missing.isNotEmpty) {
    _fail('Not available on this machine: ${_names(missing)}');
    return;
  }

  if (request.flows.isNotEmpty) _writeFlowTarget(request.flows);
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

RunRequest? _requestFor(List<String> arguments) {
  final request = parseArguments(arguments, flowNames: flowGroups.keys);
  final base = request.base;
  return base == null ? request : _affectedSince(request, base);
}

RunRequest? _affectedSince(RunRequest request, String base) {
  const files = DiskFiles();
  final packages = repoPackages(files.read);
  if (packages.isEmpty) {
    _fail(
      'No packages found; run from the repository root',
      _noPackagesExitCode,
    );
    return null;
  }
  final changed = {...filesChangedSince(base, includeDeleted: true)};
  final plan = planFor(changed: changed, packages: packages, files: files);
  final narrowed = request.narrowedTo(plan.flows.selected);
  stdout.writeln(
    narrowed == null
        ? 'No flow group is affected since $base.'
        : 'Flow groups affected since $base: ${narrowed.flows.join(', ')}',
  );
  return narrowed;
}

void _writeFlowTarget(Set<String> flows) {
  final groups = [
    for (final MapEntry(:key, :value) in flowGroups.entries)
      if (flows.contains(key)) value,
  ];
  File.fromUri(_app.resolve(flowTargetPath))
    ..createSync(recursive: true)
    ..writeAsStringSync(flowTargetSource(groups));
}

Future<void> _keepDisplayAwake() async {
  await Process.start('caffeinate', [
    '-d',
    '-w',
    '$pid',
  ], mode: ProcessStartMode.detached);
}

void _fail(String message, [int code = _usageExitCode]) {
  stderr.writeln(message);
  exitCode = code;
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
  final log = File.fromUri(results.uri.resolve('drive.log')).openWrite();
  final flutter = _Flutter(log, interrupted);
  try {
    return await _buildThenDrive(platform, request.target, results, flutter);
  } on Exception catch (error) {
    stderr.writeln('${platform.name}: $error');
    return false;
  } finally {
    await log.close();
  }
}

Future<bool> _buildThenDrive(
  FlowPlatform platform,
  String target,
  Directory results,
  _Flutter flutter,
) async {
  final build = appBuild(platform, target: target, hostAbi: await hostAbi());
  if (build != null) {
    flutter.note('building the app');
    final built = await flutter.run(
      build.arguments,
      environment: build.environment,
    );
    if (!built) return false;
  }

  flutter.note('starting the device');
  final lease = await leaseDevice(platform, results, flutter.interrupted);
  var passed = false;
  try {
    Uri? runningApp;
    if (platform == FlowPlatform.ios) {
      flutter.note('launching the app on ${lease.id}');
      runningApp = await launchOnSimulator(
        lease.id,
        _app.resolve(build!.binary),
        flutter.interrupted,
      );
    }
    flutter.note('driving ${lease.id}');
    final arguments = driveArguments(
      target: target,
      deviceID: lease.id,
      binary: build?.binary,
      runningApp: runningApp,
    );
    return passed = await _drive(flutter, arguments, results);
  } finally {
    if (!passed) await lease.captureFailure();
    flutter.note('releasing the device');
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
  _Flutter flutter,
  List<String> arguments,
  Directory results,
) async {
  final screenshots = Directory.fromUri(_app.resolve(_screenshotsPath));
  if (screenshots.existsSync()) screenshots.deleteSync(recursive: true);

  final passed = await flutter.run(arguments);
  if (screenshots.existsSync()) {
    screenshots.renameSync(results.uri.resolve('screenshots').toFilePath());
  }
  return passed;
}

class _Flutter {
  _Flutter(this.log, this.interrupted);

  final IOSink log;
  final Future<void> interrupted;
  final _spent = Stopwatch();
  final _elapsed = Stopwatch()..start();

  void note(String message) {
    final line = '[integration ${_elapsed.elapsed.inSeconds}s] $message';
    stdout.writeln(line);
    log.writeln(line);
  }

  Future<bool> run(
    List<String> arguments, {
    Map<String, String> environment = const {},
  }) async {
    final process = await Process.start(
      'flutter',
      arguments,
      workingDirectory: _app.toFilePath(),
      environment: environment,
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
    _spent.start();
    final code = await process.exitCode.timeout(
      _flutterTimeout - _spent.elapsed,
      onTimeout: () async {
        note(
          'flutter ${arguments.first} hit the '
          '${_flutterTimeout.inMinutes} minute limit',
        );
        await _killTree(process);
        return 1;
      },
    );
    _spent.stop();
    await Future.wait(drained).timeout(_drainTimeout, onTimeout: () => []);
    for (final copy in output) {
      await copy.cancel();
    }
    return code == 0;
  }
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
