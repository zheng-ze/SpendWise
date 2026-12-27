import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../integration_plan.dart';
import 'support/temp_repo.dart';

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

const _flowNames = ['entries', 'plans'];

RunRequest _parse(List<String> arguments) =>
    parseArguments(arguments, flowNames: _flowNames);

void main() {
  group('parseArguments', () {
    test('runs everything when given nothing', () {
      final request = _parse([]);

      expect(request.platforms, isEmpty);
      expect(request.target, 'integration_test/app_test.dart');
    });

    test('narrows by platform and flow', () {
      final request = _parse([
        '--platform',
        'ios',
        '--platform',
        'macos',
        '--flow',
        'entries',
      ]);

      expect(request.platforms, {FlowPlatform.ios, FlowPlatform.macos});
      expect(request.flows, {'entries'});
      expect(request.target, flowTargetPath);
    });

    test('takes several flows and counts a repeated one once', () {
      final request = _parse([
        '--flow',
        'plans',
        '--flow',
        'entries',
        '--flow',
        'plans',
      ]);

      expect(request.flows, {'plans', 'entries'});
    });

    test('lists the valid names for an unknown flow', () {
      expect(
        () => _parse(['--flow', 'entry']),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            'Unknown flow: entry. Use one of: entries, plans',
          ),
        ),
      );
    });

    for (final arguments in [
      ['--unknown', 'x'],
      ['--platform'],
      ['--platform', 'web'],
      ['--flow'],
      ['--flow', '../escape'],
    ]) {
      test('rejects $arguments', () {
        expect(() => _parse(arguments), throwsFormatException);
      });
    }
  });

  group('--base', () {
    test('is read with the platforms', () {
      final request = _parse(['--base', 'main', '--platform', 'ios']);

      expect(request.base, 'main');
      expect(request.platforms, {FlowPlatform.ios});
      expect(request.flows, isEmpty);
    });

    for (final arguments in [
      ['--base', 'main', '--flow', 'plans'],
      ['--flow', 'plans', '--base', 'main'],
    ]) {
      test('rejects $arguments', () {
        expect(
          () => _parse(arguments),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              '--base cannot be used with --flow',
            ),
          ),
        );
      });
    }

    for (final arguments in [
      ['--base'],
      ['--base', ''],
    ]) {
      test('needs a value in $arguments', () {
        expect(() => _parse(arguments), throwsFormatException);
      });
    }

    test('runs the affected groups on the requested platforms', () {
      final request = _parse(['--base', 'main', '--platform', 'ios']);

      final narrowed = request.narrowedTo({'plans'})!;

      expect(narrowed.flows, {'plans'});
      expect(narrowed.platforms, {FlowPlatform.ios});
      expect(narrowed.target, flowTargetPath);
    });

    test('runs nothing when no group is affected', () {
      expect(_parse(['--base', 'main']).narrowedTo({}), isNull);
    });
  });

  group('appBuild', () {
    AppBuild? build(FlowPlatform platform, {String abi = 'x86_64'}) =>
        appBuild(platform, target: flowTargetPath, hostAbi: abi);

    for (final (abi, targetPlatform) in [
      ('x86_64', 'android-x64'),
      ('arm64-v8a', 'android-arm64'),
    ]) {
      test('builds a debug APK for an $abi emulator only', () {
        final android = build(FlowPlatform.android, abi: abi)!;

        expect(android.arguments, [
          'build',
          'apk',
          '--debug',
          '--target=$flowTargetPath',
          '--target-platform=$targetPlatform',
        ]);
        expect(android.binary, 'build/app/outputs/flutter-apk/app-debug.apk');
        expect(android.environment, isEmpty);
      });
    }

    for (final (abi, arch) in [('x86_64', 'x86_64'), ('arm64-v8a', 'arm64')]) {
      test('builds a debug simulator app for an $abi host only', () {
        final ios = build(FlowPlatform.ios, abi: abi)!;

        expect(ios.arguments, [
          'build',
          'ios',
          '--simulator',
          '--debug',
          '--target=$flowTargetPath',
        ]);
        expect(ios.binary, 'build/ios/iphonesimulator/Runner.app');
        expect(ios.environment, {'FLUTTER_XCODE_ARCHS': arch});
      });
    }

    for (final platform in FlowPlatform.values.where((it) => !it.isPhone)) {
      test('leaves the ${platform.name} build to flutter drive', () {
        expect(build(platform), isNull);
      });
    }
  });

  group('driveArguments', () {
    const plain = [
      'drive',
      '--driver=test_driver/integration_test.dart',
      '--target=integration_test/app_test.dart',
    ];

    List<String> drive({String? binary, Uri? runningApp}) => driveArguments(
      target: 'integration_test/app_test.dart',
      deviceID: 'device-1',
      binary: binary,
      runningApp: runningApp,
    );

    test('lets flutter drive build the app', () {
      expect(drive(), [...plain, '-d', 'device-1']);
    });

    test('drives a prebuilt app and logs each step', () {
      expect(drive(binary: 'app.apk'), [
        ...plain,
        '--use-application-binary=app.apk',
        '--verbose',
        '-d',
        'device-1',
      ]);
    });

    test('connects to an app that is already running', () {
      final address = Uri.parse('http://127.0.0.1:5123/');

      expect(drive(binary: 'Runner.app', runningApp: address), [
        ...plain,
        '--use-existing-app=http://127.0.0.1:5123/',
        '--verbose',
        '-d',
        'device-1',
      ]);
    });
  });

  test('simulatorLaunchArguments fixes the address the app listens on', () {
    final arguments = simulatorLaunchArguments(
      deviceID: 'device-1',
      bundleID: 'com.example.app',
      port: 5123,
    );

    expect(arguments.take(4), [
      'simctl',
      'launch',
      'device-1',
      'com.example.app',
    ]);
    expect(
      arguments,
      containsAll([
        '--start-paused',
        '--disable-service-auth-codes',
        '--vm-service-port=5123',
      ]),
    );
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

  group('drive outputs', () {
    const screenshot = 'build/integration_screenshots/failed.png';
    const results = 'build/integration_results.json';
    const kept = 'build/integration/macos';

    Directory appWith(Map<String, String> files) {
      final app = temporaryDirectory('drive_outputs');
      for (final MapEntry(:key, :value) in files.entries) {
        writeFile(app, key, value);
      }
      return app;
    }

    String? read(Directory app, String path) {
      final file = File.fromUri(app.uri.resolve(path));
      return file.existsSync() ? file.readAsStringSync() : null;
    }

    test('removes what an earlier drive left', () {
      final app = appWith({screenshot: 'old', results: 'old'});

      removeDriveOutputs(app.uri);

      expect(read(app, screenshot), isNull);
      expect(read(app, results), isNull);
    });

    test('moves the screenshots and results of a drive', () {
      final app = appWith({
        screenshot: 'png',
        results: 'json',
        '$kept/drive.log': '',
      });

      keepDriveOutputs(app.uri, app.uri.resolve('$kept/'));

      expect(read(app, '$kept/screenshots/failed.png'), 'png');
      expect(read(app, '$kept/results.json'), 'json');
      expect(read(app, results), isNull);
    });

    test('keeps nothing when a drive left nothing', () {
      final app = appWith({'$kept/drive.log': ''});

      removeDriveOutputs(app.uri);
      keepDriveOutputs(app.uri, app.uri.resolve('$kept/'));

      expect(read(app, '$kept/results.json'), isNull);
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
