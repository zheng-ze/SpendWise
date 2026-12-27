import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';

const Set<OverviewWidgetKind> _notInDefaults = {
  OverviewWidgetKind.topCategories,
};

void main() {
  group('repo conventions', () {
    test('every Overview card is in the default list', () {
      final defaults = DisplayPreferences().overviewWidgets.toSet();
      final missing = OverviewWidgetKind.values
          .where((kind) => !defaults.contains(kind))
          .toSet();
      expect(missing, _notInDefaults);
    });
  });
}
