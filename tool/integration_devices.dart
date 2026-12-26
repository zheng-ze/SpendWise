import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'integration_plan.dart';

const _bootTimeout = Duration(minutes: 5);
const _exitTimeout = Duration(seconds: 30);
const _launchTimeout = Duration(minutes: 3);
const _captureTimeout = Duration(seconds: 30);
const _bootPoll = Duration(seconds: 2);
const _connectPoll = Duration(milliseconds: 200);
const _simulatorLogPredicate =
    'process == "Runner" OR '
    '(process == "SpringBoard" AND eventMessage CONTAINS "spendwise")';
const _androidProfile = 'pixel_6';
const _firstEmulatorPort = 5580;
const _lastEmulatorPort = 5680;

class DeviceLease {
  const DeviceLease(this.id, this.release, {this.captureFailure = _nothing});

  final String id;
  final Future<void> Function() release;
  final Future<void> Function() captureFailure;
}

Future<void> _nothing() async {}

String get _deviceName => 'spendwise-flows-$pid';

Future<String> _run(String executable, List<String> arguments) async {
  final result = await Process.run(
    executable,
    arguments,
    runInShell: Platform.isWindows,
  );
  if (result.exitCode != 0) {
    throw ProcessException(
      executable,
      arguments,
      '${result.stderr}',
      result.exitCode,
    );
  }
  return '${result.stdout}'.trim();
}

Future<bool> _succeeds(String executable, List<String> arguments) async {
  try {
    await _run(executable, arguments);
    return true;
  } on ProcessException {
    return false;
  }
}

Future<IosTarget?> _iosTarget() async {
  if (!Platform.isMacOS) return null;
  try {
    final json = await _run('xcrun', ['simctl', 'list', 'runtimes', '--json']);
    return newestIosTarget(json);
  } on ProcessException {
    return null;
  }
}

class AndroidSdk {
  const AndroidSdk(this.root, this.image);

  final Directory root;
  final String image;

  static Future<AndroidSdk?> find() async {
    final root = _sdkRoot();
    if (root == null) return null;

    final images = Directory('${root.path}/system-images');
    if (!images.existsSync()) return null;
    final abi = await hostAbi();
    final image = newestSystemImage(_imageDirectories(images), abi);
    if (image == null) return null;

    final sdk = AndroidSdk(root, image);
    final tools = [sdk.adb, sdk.emulator, sdk.avdManager];
    if (tools.any((tool) => !File(tool).existsSync())) return null;
    return sdk;
  }

  String get adb => _tool('platform-tools/adb', 'exe');
  String get emulator => _tool('emulator/emulator', 'exe');
  String get avdManager => _tool('cmdline-tools/latest/bin/avdmanager', 'bat');

  String _tool(String path, String windowsExtension) => Platform.isWindows
      ? '${root.path}/$path.$windowsExtension'
      : '${root.path}/$path';
}

Directory? _sdkRoot() {
  final environment = Platform.environment;
  final home = environment['HOME'] ?? environment['USERPROFILE'];
  final fallback = switch (Platform.operatingSystem) {
    'macos' => '$home/Library/Android/sdk',
    'windows' => '${environment['LOCALAPPDATA']}/Android/Sdk',
    _ => '$home/Android/Sdk',
  };
  final path =
      environment['ANDROID_HOME'] ??
      environment['ANDROID_SDK_ROOT'] ??
      fallback;
  final root = Directory(path);
  return root.existsSync() ? root : null;
}

Future<String> hostAbi() async {
  if (Platform.isWindows) return 'x86_64';
  final machine = await _run('uname', ['-m']);
  return machine == 'arm64' || machine == 'aarch64' ? 'arm64-v8a' : 'x86_64';
}

Iterable<String> _imageDirectories(Directory images) => images
    .listSync()
    .whereType<Directory>()
    .expand((api) => api.listSync().whereType<Directory>())
    .expand((tag) => tag.listSync().whereType<Directory>())
    .map(_lastThreeSegments);

String _lastThreeSegments(Directory directory) {
  final parts = directory.uri.pathSegments.where((part) => part.isNotEmpty);
  return parts.skip(parts.length - 3).join('/');
}

Future<Set<FlowPlatform>> availablePlatforms() async {
  final environment = Platform.environment;
  final hasDisplay =
      environment.containsKey('DISPLAY') ||
      environment.containsKey('WAYLAND_DISPLAY');
  return {
    if (await _iosTarget() != null) FlowPlatform.ios,
    if (await AndroidSdk.find() != null) FlowPlatform.android,
    if (Platform.isMacOS && await _succeeds('xcodebuild', ['-version']))
      FlowPlatform.macos,
    if (Platform.isLinux && hasDisplay) FlowPlatform.linux,
    if (Platform.isWindows) FlowPlatform.windows,
  };
}

class LeaseInterrupted implements Exception {
  const LeaseInterrupted();

  @override
  String toString() => 'Interrupted while starting the device or the app';
}

Future<DeviceLease> leaseDevice(
  FlowPlatform platform,
  Directory logs,
  Future<void> interrupted,
) => switch (platform) {
  FlowPlatform.ios => _leaseSimulator(logs, interrupted),
  FlowPlatform.android => _leaseEmulator(logs, interrupted),
  _ => Future.syncValue(DeviceLease(platform.name, _nothing)),
};

Future<DeviceLease> _leaseSimulator(
  Directory logs,
  Future<void> interrupted,
) async {
  final target = (await _iosTarget())!;
  final id = await _run('xcrun', [
    'simctl',
    'create',
    _deviceName,
    target.deviceType,
    target.runtime,
  ]);
  var stopLog = _nothing;
  Future<void> release() async {
    try {
      await stopLog();
    } finally {
      await _succeeds('xcrun', ['simctl', 'shutdown', id]);
      await _succeeds('xcrun', ['simctl', 'delete', id]);
    }
  }

  final lease = DeviceLease(
    id,
    release,
    captureFailure: () => _captureSimulator(id, logs),
  );
  Future<void> booted() async {
    await _run('xcrun', ['simctl', 'bootstatus', id, '-b']);
  }

  await _ready(lease, booted, interrupted);
  stopLog = await _logSimulatorApp(id, logs);
  return lease;
}

Future<Future<void> Function()> _logSimulatorApp(
  String id,
  Directory logs,
) async {
  final process = await Process.start('xcrun', [
    'simctl',
    'spawn',
    id,
    'log',
    'stream',
    '--level',
    'debug',
    '--predicate',
    _simulatorLogPredicate,
  ]);
  final log = File.fromUri(logs.uri.resolve('simulator.log')).openWrite();
  final output = [
    process.stdout.listen(log.add),
    process.stderr.listen(log.add),
  ];
  return () async {
    process.kill();
    await process.exitCode.timeout(_exitTimeout, onTimeout: () => 1);
    for (final subscription in output) {
      await subscription.cancel();
    }
    await log.close();
  };
}

Future<Uri> launchOnSimulator(
  String id,
  Uri app,
  Future<void> interrupted,
) async {
  final port = await _unusedPort();
  Future<void> launch() async {
    await _run('xcrun', ['simctl', 'install', id, app.toFilePath()]);
    final bundleID = await _run('plutil', [
      '-extract',
      'CFBundleIdentifier',
      'raw',
      '${app.toFilePath()}/Info.plist',
    ]);
    await _run(
      'xcrun',
      simulatorLaunchArguments(deviceID: id, bundleID: bundleID, port: port),
    );
    await _awaitConnection(port);
  }

  await _unlessInterrupted(
    launch().timeout(
      _launchTimeout,
      onTimeout: () => throw TimeoutException(
        'The app did not open its VM service on port $port',
        _launchTimeout,
      ),
    ),
    interrupted,
  );
  return Uri.http('${InternetAddress.loopbackIPv4.address}:$port', '/');
}

Future<int> _unusedPort() async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = server.port;
  await server.close();
  return port;
}

Future<void> _awaitConnection(int port) async {
  final elapsed = Stopwatch()..start();
  while (elapsed.elapsed < _launchTimeout) {
    if (await _accepts(port)) return;
    await Future<void>.delayed(_connectPoll);
  }
}

Future<bool> _accepts(int port) async {
  try {
    final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
    socket.destroy();
    return true;
  } on SocketException {
    return false;
  }
}

Future<void> _captureSimulator(String id, Directory logs) async {
  final path = logs.uri.resolve('simulator.png').toFilePath();
  await _succeeds('xcrun', [
    'simctl',
    'io',
    id,
    'screenshot',
    path,
  ]).timeout(_captureTimeout, onTimeout: () => false);
}

Future<DeviceLease> _leaseEmulator(
  Directory logs,
  Future<void> interrupted,
) async {
  final sdk = (await AndroidSdk.find())!;
  final avdHome = await Directory.systemTemp.createTemp('spendwise-avd');
  try {
    return await _bootEmulator(sdk, avdHome, logs, interrupted);
  } on Exception {
    await _deleteIfPossible(avdHome);
    rethrow;
  }
}

Future<DeviceLease> _bootEmulator(
  AndroidSdk sdk,
  Directory avdHome,
  Directory logs,
  Future<void> interrupted,
) async {
  final name = _deviceName;
  final environment = {'ANDROID_AVD_HOME': avdHome.path};
  await _createAvd(sdk, name, environment);
  final port = await _freePort(sdk);
  final id = 'emulator-$port';
  final process = await Process.start(sdk.emulator, [
    '-avd',
    name,
    '-port',
    '$port',
    '-no-window',
    '-gpu',
    if (Platform.isMacOS) 'host' else 'swiftshader_indirect',
    '-no-audio',
    '-no-boot-anim',
    '-no-snapshot',
  ], environment: environment);
  final log = File.fromUri(logs.uri.resolve('emulator.log')).openWrite();
  final output = [
    process.stdout.listen(log.add),
    process.stderr.listen(log.add),
  ];
  var exited = false;
  var owned = false;
  Future<void> watchExit() async {
    await process.exitCode;
    exited = true;
  }

  unawaited(watchExit());

  Future<void> release() async {
    if (owned && !exited) {
      await _succeeds(sdk.adb, ['-s', id, 'emu', 'kill']);
    }
    process.kill();
    await process.exitCode.timeout(_exitTimeout, onTimeout: () => 1);
    for (final subscription in output) {
      await subscription.cancel();
    }
    await log.close();
    await _deleteIfPossible(avdHome);
  }

  final lease = DeviceLease(id, release);
  await _ready(
    lease,
    () => _awaitBoot(sdk, id, name, () => exited),
    interrupted,
  );
  owned = true;
  return lease;
}

Future<void> _deleteIfPossible(Directory directory) async {
  try {
    await directory.delete(recursive: true);
  } on FileSystemException catch (error) {
    stderr.writeln('Could not delete ${directory.path}: ${error.message}');
  }
}

Future<void> _unlessInterrupted(
  Future<void> work,
  Future<void> interrupted,
) async {
  Future<void> abandon() async {
    await interrupted;
    throw const LeaseInterrupted();
  }

  await Future.any([work, abandon()]);
}

Future<void> _ready(
  DeviceLease lease,
  Future<void> Function() ready,
  Future<void> interrupted,
) async {
  try {
    await _unlessInterrupted(ready().timeout(_bootTimeout), interrupted);
  } on Exception {
    await lease.release();
    rethrow;
  }
}

Future<void> _createAvd(
  AndroidSdk sdk,
  String name,
  Map<String, String> environment,
) async {
  final process = await Process.start(
    sdk.avdManager,
    [
      'create',
      'avd',
      '--force',
      '--name',
      name,
      '--package',
      sdk.image,
      '--device',
      _androidProfile,
    ],
    environment: environment,
    runInShell: Platform.isWindows,
  );
  await process.stdin.close();
  unawaited(process.stdout.drain<void>());
  final errors = await process.stderr.transform(utf8.decoder).join();
  if (await process.exitCode != 0) {
    throw ProcessException(sdk.avdManager, ['create', 'avd'], errors);
  }
}

Future<int> _freePort(AndroidSdk sdk) async {
  final devices = await _run(sdk.adb, ['devices']);
  for (var port = _firstEmulatorPort; port < _lastEmulatorPort; port += 2) {
    if (!devices.contains('emulator-$port')) return port;
  }
  throw const ProcessException('adb', ['devices'], 'No free emulator port');
}

Future<void> _awaitBoot(
  AndroidSdk sdk,
  String id,
  String name,
  bool Function() exited,
) async {
  final elapsed = Stopwatch()..start();
  while (elapsed.elapsed < _bootTimeout) {
    if (exited()) {
      throw ProcessException(
        sdk.emulator,
        const [],
        'Exited, see emulator.log',
      );
    }
    if (await _hasBooted(sdk, id)) {
      await _requireOwn(sdk, id, name);
      return;
    }
    await Future<void>.delayed(_bootPoll);
  }
  throw TimeoutException('$id did not boot', _bootTimeout);
}

Future<bool> _hasBooted(AndroidSdk sdk, String id) async {
  final result = await Process.run(sdk.adb, [
    '-s',
    id,
    'shell',
    'getprop',
    'sys.boot_completed',
  ]);
  return '${result.stdout}'.trim() == '1';
}

Future<void> _requireOwn(AndroidSdk sdk, String id, String name) async {
  final answer = await _run(sdk.adb, ['-s', id, 'emu', 'avd', 'name']);
  if (answer.split('\n').first.trim() == name) return;

  throw ProcessException(sdk.adb, const [], '$id belongs to another run');
}
