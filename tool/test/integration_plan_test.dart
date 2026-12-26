import 'dart:convert';

import 'package:test/test.dart';

import '../integration_plan.dart';

String _runtimes(List<(String, bool)> entries) => jsonEncode({
  'runtimes': [
    for (final (version, available) in entries)
      _runtime(version, ['iPhone-17'], available: available),
  ],
});

Map<String, Object> _runtime(
  String version,
  List<String> devices, {
  bool available = true,
}) => {
  'identifier': 'com.apple.CoreSimulator.SimRuntime.iOS-$version',
  'version': version,
  'isAvailable': available,
  'supportedDeviceTypes': [
    for (final device in devices) _deviceType(device, 'iPhone'),
    _deviceType('iPad-Air', 'iPad'),
  ],
};

Map<String, String> _deviceType(String name, String family) => {
  'identifier': 'com.apple.CoreSimulator.SimDeviceType.$name',
  'productFamily': family,
};

void main() {
  group('parseArguments', () {
    test('runs everything when given nothing', () {
      final request = parseArguments([]);

      expect(request.platforms, isEmpty);
      expect(request.target, 'integration_test/app_test.dart');
    });

    test('narrows by platform and flow', () {
      final request = parseArguments([
        '--platform',
        'ios',
        '--platform',
        'macos',
        '--flow',
        'entries',
      ]);

      expect(request.platforms, {FlowPlatform.ios, FlowPlatform.macos});
      expect(request.target, 'integration_test/targets/entries.dart');
    });

    for (final arguments in [
      ['--unknown', 'x'],
      ['--platform'],
      ['--platform', 'web'],
      ['--flow', '../escape'],
    ]) {
      test('rejects $arguments', () {
        expect(() => parseArguments(arguments), throwsFormatException);
      });
    }
  });

  group('platform selection', () {
    const named = RunRequest(platforms: {FlowPlatform.linux});

    test('reports a named platform the machine lacks', () {
      final missing = unavailableRequests(named, {FlowPlatform.macos});

      expect(missing, {FlowPlatform.linux});
    });

    test('runs every available platform by default', () {
      final available = {FlowPlatform.ios, FlowPlatform.macos};

      expect(platformsToRun(const RunRequest(), available), available);
      expect(platformsToRun(named, available), {FlowPlatform.linux});
    });
  });

  group('runPassed', () {
    const all = RunRequest();

    test('fails when nothing ran', () {
      expect(runPassed(all, {}), isFalse);
    });

    test('fails when a platform failed', () {
      expect(runPassed(all, {FlowPlatform.ios: false}), isFalse);
    });

    test('fails an unnarrowed run with no phone layout', () {
      expect(runPassed(all, {FlowPlatform.macos: true}), isFalse);
      expect(runPassed(all, {FlowPlatform.android: true}), isTrue);
    });

    test('passes a narrowed desktop run', () {
      const request = RunRequest(platforms: {FlowPlatform.macos});

      expect(runPassed(request, {FlowPlatform.macos: true}), isTrue);
    });
  });

  group('newestIosTarget', () {
    test('picks a phone on the newest available runtime', () {
      final json = _runtimes([('18.6', true), ('26.5', true), ('27.0', false)]);
      final target = newestIosTarget(json)!;

      expect(target.runtime, endsWith('iOS-26.5'));
      expect(target.deviceType, endsWith('iPhone-17'));
    });

    test('skips foldables and falls back to an older runtime', () {
      final json = jsonEncode({
        'runtimes': [
          _runtime('26.5', ['iPhone-17-Pro', 'iPhone-11']),
          _runtime('27.1', ['iPhone-Duo']),
        ],
      });
      final target = newestIosTarget(json)!;

      expect(target.runtime, endsWith('iOS-26.5'));
      expect(target.deviceType, endsWith('iPhone-17-Pro'));
    });

    test('finds none without an available runtime', () {
      expect(newestIosTarget(_runtimes([('26.5', false)])), isNull);
    });
  });

  group('newestSystemImage', () {
    const images = [
      'android-36/google_apis/arm64-v8a',
      'android-36.1/google_apis_playstore/arm64-v8a',
      'android-37/google_apis/x86_64',
    ];

    test('picks the highest API level for the host', () {
      expect(
        newestSystemImage(images, 'arm64-v8a'),
        'system-images;android-36.1;google_apis_playstore;arm64-v8a',
      );
    });

    test('ignores watch and TV images', () {
      const mixed = [
        'android-36/google_apis/arm64-v8a',
        'android-37/android-wear/arm64-v8a',
        'android-37/google-tv/arm64-v8a',
      ];

      expect(
        newestSystemImage(mixed, 'arm64-v8a'),
        'system-images;android-36;google_apis;arm64-v8a',
      );
    });

    test('finds none for an absent ABI', () {
      expect(newestSystemImage(images, 'riscv64'), isNull);
    });
  });
}
