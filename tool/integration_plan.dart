import 'dart:convert';
import 'dart:io';

enum FlowPlatform {
  ios(isPhone: true),
  android(isPhone: true),
  macos(isPhone: false),
  linux(isPhone: false),
  windows(isPhone: false);

  const FlowPlatform({required this.isPhone});

  final bool isPhone;
}

const _platformFlag = '--platform';
const fullSuitePath = 'integration_test/app_test.dart';
const flowDriverPath = 'test_driver/integration_test.dart';
const _apkPath = 'build/app/outputs/flutter-apk/app-debug.apk';
const _simulatorAppPath = 'build/ios/iphonesimulator/Runner.app';
const _flowFlag = '--flow';
const _baseFlag = '--base';
const Set<String> _flags = {_platformFlag, _flowFlag, _baseFlag};
const flowTargetPath = 'build/integration/flow_target.dart';
const _driveOutputs = {
  'build/integration_screenshots': 'screenshots',
  'build/integration_results.json': 'results.json',
};
final _standardPhone = RegExp(r'\.iPhone-(\d+)(-Pro)?$');
final _androidImage = RegExp(r'^android-(\d+(?:\.\d+)?)/([^/]+)/([^/]+)$');

class RunRequest {
  const RunRequest({
    this.platforms = const {},
    this.flows = const {},
    this.base,
  });

  final Set<FlowPlatform> platforms;
  final Set<String> flows;
  final String? base;

  String get target => flows.isEmpty ? fullSuitePath : flowTargetPath;

  RunRequest? narrowedTo(Set<String> affected) => affected.isEmpty
      ? null
      : RunRequest(platforms: platforms, flows: affected);
}

RunRequest parseArguments(
  List<String> arguments, {
  required Iterable<String> flowNames,
}) {
  final platforms = <FlowPlatform>{};
  final flows = <String>{};
  String? base;
  for (var i = 0; i < arguments.length; i += 2) {
    final flag = arguments[i];
    if (!_flags.contains(flag)) {
      throw FormatException('Unknown argument: $flag');
    }
    if (i + 1 == arguments.length || arguments[i + 1].isEmpty) {
      throw FormatException('$flag needs a value');
    }
    final value = arguments[i + 1];
    switch (flag) {
      case _platformFlag:
        platforms.add(_platformNamed(value));
      case _baseFlag:
        base = value;
      default:
        flows.add(_flowNamed(value, flowNames));
    }
  }
  if (base != null && flows.isNotEmpty) {
    throw const FormatException('$_baseFlag cannot be used with $_flowFlag');
  }
  return RunRequest(platforms: platforms, flows: flows, base: base);
}

String _flowNamed(String name, Iterable<String> valid) {
  if (valid.contains(name)) return name;
  throw _unknownName('flow', name, valid);
}

FlowPlatform _platformNamed(String name) {
  final match = FlowPlatform.values.where((value) => value.name == name);
  if (match.isNotEmpty) return match.first;

  final names = FlowPlatform.values.map((value) => value.name);
  throw _unknownName('platform', name, names);
}

FormatException _unknownName(
  String kind,
  String name,
  Iterable<String> valid,
) => FormatException('Unknown $kind: $name. Use one of: ${valid.join(', ')}');

class AppBuild {
  const AppBuild({
    required this.arguments,
    required this.binary,
    this.environment = const {},
  });

  final List<String> arguments;
  final String binary;
  final Map<String, String> environment;
}

AppBuild? appBuild(
  FlowPlatform platform, {
  required String target,
  required String hostAbi,
}) {
  final isIntel = hostAbi == 'x86_64';
  return switch (platform) {
    FlowPlatform.android => AppBuild(
      arguments: [
        'build',
        'apk',
        '--debug',
        '--target=$target',
        '--target-platform=${isIntel ? 'android-x64' : 'android-arm64'}',
      ],
      binary: _apkPath,
    ),
    FlowPlatform.ios => AppBuild(
      arguments: ['build', 'ios', '--simulator', '--debug', '--target=$target'],
      binary: _simulatorAppPath,
      environment: {'FLUTTER_XCODE_ARCHS': isIntel ? 'x86_64' : 'arm64'},
    ),
    _ => null,
  };
}

List<String> driveArguments({
  required String target,
  required String deviceID,
  String? binary,
  Uri? runningApp,
}) => [
  'drive',
  '--driver=$flowDriverPath',
  '--target=$target',
  if (runningApp != null)
    '--use-existing-app=$runningApp'
  else if (binary != null)
    '--use-application-binary=$binary',
  if (binary != null) '--verbose',
  '-d',
  deviceID,
];

List<String> simulatorLaunchArguments({
  required String deviceID,
  required String bundleID,
  required int port,
}) => [
  'simctl',
  'launch',
  deviceID,
  bundleID,
  '--enable-dart-profiling',
  '--enable-checked-mode',
  '--verify-entry-points',
  '--start-paused',
  '--disable-vm-service-publication',
  '--disable-service-auth-codes',
  '--vm-service-port=$port',
];

Set<FlowPlatform> unavailableRequests(
  RunRequest request,
  Set<FlowPlatform> available,
) => request.platforms.difference(available);

Set<FlowPlatform> platformsToRun(
  RunRequest request,
  Set<FlowPlatform> available,
) => request.platforms.isEmpty ? available : request.platforms;

bool runPassed(RunRequest request, Map<FlowPlatform, bool> results) {
  if (results.isEmpty || results.containsValue(false)) return false;
  if (request.platforms.isNotEmpty) return true;
  return results.keys.any((platform) => platform.isPhone);
}

void removeDriveOutputs(Uri app) {
  for (final source in _driveOutputs.keys) {
    _entityAt(app.resolve(source))?.deleteSync(recursive: true);
  }
}

void keepDriveOutputs(Uri app, Uri results) {
  for (final MapEntry(:key, :value) in _driveOutputs.entries) {
    final kept = results.resolve(value).toFilePath();
    _entityAt(app.resolve(key))?.renameSync(kept);
  }
}

FileSystemEntity? _entityAt(Uri location) {
  final path = location.toFilePath();
  return switch (FileSystemEntity.typeSync(path)) {
    FileSystemEntityType.directory => Directory(path),
    FileSystemEntityType.file => File(path),
    _ => null,
  };
}

class IosTarget {
  const IosTarget({required this.runtime, required this.deviceType});

  final String runtime;
  final String deviceType;
}

IosTarget? newestIosTarget(String simctlRuntimesJson) {
  final decoded = jsonDecode(simctlRuntimesJson) as Map<String, dynamic>;
  final runtimes =
      (decoded['runtimes'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .where(_isUsableIos)
          .toList()
        ..sort((a, b) => _compareVersions(_versionOf(b), _versionOf(a)));
  for (final runtime in runtimes) {
    final phone = _newestStandardPhone(runtime);
    if (phone == null) continue;

    return IosTarget(
      runtime: runtime['identifier'] as String,
      deviceType: phone,
    );
  }
  return null;
}

String? _newestStandardPhone(Map<String, dynamic> runtime) {
  final phones =
      (runtime['supportedDeviceTypes'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((type) => type['identifier'] as String)
          .map(_standardPhone.firstMatch)
          .nonNulls
          .toList()
        ..sort((a, b) => int.parse(a[1]!).compareTo(int.parse(b[1]!)));
  return phones.isEmpty ? null : phones.last.input;
}

String _versionOf(Map<String, dynamic> runtime) => runtime['version'] as String;

bool _isUsableIos(Map<String, dynamic> runtime) =>
    runtime['isAvailable'] == true &&
    (runtime['identifier'] as String).contains('.iOS-');

String? newestSystemImage(Iterable<String> directories, String abi) {
  final matches =
      directories
          .map(_androidImage.firstMatch)
          .nonNulls
          .where((match) => match[3] == abi && _isPhoneImage(match[2]!))
          .toList()
        ..sort((a, b) => _compareVersions(a[1]!, b[1]!));
  if (matches.isEmpty) return null;

  final best = matches.last;
  return 'system-images;android-${best[1]};${best[2]};${best[3]}';
}

bool _isPhoneImage(String tag) =>
    tag == 'default' || tag.startsWith('google_apis') || tag.endsWith('_atd');

int _compareVersions(String a, String b) {
  final left = a.split('.').map(int.parse).toList();
  final right = b.split('.').map(int.parse).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    if (left[i] != right[i]) return left[i].compareTo(right[i]);
  }
  return left.length.compareTo(right.length);
}
