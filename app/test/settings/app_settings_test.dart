import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/settings/app_settings.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppSettings.scanStripEnabled', () {
    test('defaults to true when nothing has been saved', () async {
      const settings = AppSettings();

      expect(await settings.scanStripEnabled(), isTrue);
    });

    test('loads the value saved under the stored key', () async {
      SharedPreferences.setMockInitialValues({'scanStripEnabled': false});

      expect(await const AppSettings().scanStripEnabled(), isFalse);
    });

    test('round-trips a value written with setScanStripEnabled', () async {
      const settings = AppSettings();

      await settings.setScanStripEnabled(value: false);
      expect(await settings.scanStripEnabled(), isFalse);

      await settings.setScanStripEnabled(value: true);
      expect(await settings.scanStripEnabled(), isTrue);
    });
  });
}
