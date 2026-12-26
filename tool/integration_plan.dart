import 'dart:convert';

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
const _flowFlag = '--flow';
final _flowName = RegExp(r'^\w+$');
final _standardPhone = RegExp(r'\.iPhone-(\d+)(-Pro)?$');
final _androidImage = RegExp(r'^android-(\d+(?:\.\d+)?)/([^/]+)/([^/]+)$');

class RunRequest {
  const RunRequest({this.platforms = const {}, this.flow});

  final Set<FlowPlatform> platforms;
  final String? flow;

  String get target => flow == null
      ? 'integration_test/app_test.dart'
      : 'integration_test/targets/$flow.dart';
}

RunRequest parseArguments(List<String> arguments) {
  final platforms = <FlowPlatform>{};
  String? flow;
  for (var i = 0; i < arguments.length; i += 2) {
    final flag = arguments[i];
    if (flag != _platformFlag && flag != _flowFlag) {
      throw FormatException('Unknown argument: $flag');
    }
    if (i + 1 == arguments.length) {
      throw FormatException('$flag needs a value');
    }
    final value = arguments[i + 1];
    if (flag == _platformFlag) {
      platforms.add(_platformNamed(value));
      continue;
    }
    if (!_flowName.hasMatch(value)) {
      throw FormatException('Not a flow name: $value');
    }
    flow = value;
  }
  return RunRequest(platforms: platforms, flow: flow);
}

FlowPlatform _platformNamed(String name) {
  final match = FlowPlatform.values.where((value) => value.name == name);
  if (match.isNotEmpty) return match.first;

  final names = FlowPlatform.values.map((value) => value.name).join(', ');
  throw FormatException('Unknown platform: $name. Use one of: $names');
}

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
