import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/settings/chosen_source_ids.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';

void main() {
  group('DisplayPreferences immutability', () {
    test('the default collections reject mutation', () {
      expect(
        () => DisplayPreferences.defaults.overviewWidgets.add(
          OverviewWidgetKind.today,
        ),
        throwsUnsupportedError,
      );
    });

    test('constructed collections reject mutation', () {
      final preferences = DisplayPreferences(
        overviewWidgets: const [OverviewWidgetKind.today],
      );

      expect(
        () => preferences.overviewWidgets.add(OverviewWidgetKind.comingUp),
        throwsUnsupportedError,
      );
    });

    test('loaded collections reject mutation', () async {
      SharedPreferences.setMockInitialValues({
        'display.v1.overviewWidgets': 'today,comingUp',
      });
      final loaded = DisplayPreferencesStore(
        await SharedPreferences.getInstance(),
      ).load();

      expect(
        () => loaded.overviewWidgets.add(OverviewWidgetKind.recentEntries),
        throwsUnsupportedError,
      );
    });

    test('copied collections reject mutation', () {
      final copied = DisplayPreferences.defaults.copyWith(
        overviewWidgets: [OverviewWidgetKind.insights],
      );

      expect(
        () => copied.overviewWidgets.add(OverviewWidgetKind.today),
        throwsUnsupportedError,
      );
    });

    test('the chosen account IDs reject mutation', () {
      final source = {'a'};
      final chosen = ChosenSourceIDs(source);

      source.add('b');

      expect(() => chosen.ids.add('c'), throwsUnsupportedError);
      expect(chosen.ids, {'a'});
    });
  });

  group('ChosenSourceIDs', () {
    test('is empty by default', () {
      expect(ChosenSourceIDs().ids, isEmpty);
      expect(DisplayPreferences.defaults.accountBalanceIDs.ids, isEmpty);
    });

    test('holds lowercase IDs and equals the lowercase-built instance', () {
      final upper = ChosenSourceIDs(const {
        'ABCDEF01-2345-4789-ABCD-EF0123456789',
      });
      final lower = ChosenSourceIDs(const {
        'abcdef01-2345-4789-abcd-ef0123456789',
      });

      expect(upper.ids, {'abcdef01-2345-4789-abcd-ef0123456789'});
      expect(upper, lower);
    });

    test('equality ignores order and instance', () {
      final first = ChosenSourceIDs(const {'a', 'b'});
      final second = ChosenSourceIDs(const {'b', 'a'});

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(ChosenSourceIDs(const {'a'})));
    });
  });

  group('DisplayPreferences accountBalanceIDs', () {
    test('equality and hashCode include the chosen IDs', () {
      final first = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs(const {'a', 'b'}),
      );
      final same = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs(const {'b', 'a'}),
      );
      final other = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs(const {'a'}),
      );

      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(other));
    });

    test('copyWith replaces the chosen IDs and keeps them when omitted', () {
      final chosen = ChosenSourceIDs(const {'a'});
      final copied = DisplayPreferences.defaults.copyWith(
        accountBalanceIDs: chosen,
      );

      expect(copied.accountBalanceIDs, chosen);
      expect(
        copied.copyWith(appearance: Appearance.dark).accountBalanceIDs,
        chosen,
      );
    });
  });

  group('DisplayPreferences scanStripEnabled', () {
    test('is on by default', () {
      expect(DisplayPreferences.defaults.scanStripEnabled, isTrue);
    });

    test('takes part in equality and survives an unrelated copy', () {
      final off = DisplayPreferences.defaults.copyWith(scanStripEnabled: false);

      expect(off, isNot(DisplayPreferences.defaults));
      expect(
        off.copyWith(appearance: Appearance.dark).scanStripEnabled,
        isFalse,
      );
    });
  });

  group('setting codes', () {
    test('every code decodes to its own value', () {
      for (final value in Appearance.values) {
        expect(Appearance.fromCode(value.code), value);
      }
      for (final value in BreakdownChart.values) {
        expect(BreakdownChart.fromCode(value.code), value);
      }
      for (final value in BreakdownLevel.values) {
        expect(BreakdownLevel.fromCode(value.code), value);
      }
      for (final value in ChartColours.values) {
        expect(ChartColours.fromCode(value.code), value);
      }
      for (final value in OverviewWidgetKind.values) {
        expect(OverviewWidgetKind.fromCode(value.code), value);
      }
    });

    test('a missing or unknown code decodes to the default', () {
      expect(Appearance.fromCode(null), Appearance.system);
      expect(Appearance.fromCode('sepia'), Appearance.system);
      expect(BreakdownChart.fromCode(null), BreakdownChart.donut);
      expect(BreakdownChart.fromCode('bars'), BreakdownChart.donut);
      expect(BreakdownLevel.fromCode(null), BreakdownLevel.categories);
      expect(BreakdownLevel.fromCode('items'), BreakdownLevel.categories);
      expect(ChartColours.fromCode(null), ChartColours.categoryColours);
      expect(ChartColours.fromCode('neon'), ChartColours.categoryColours);
    });

    test('an unknown overview widget code decodes to null', () {
      expect(OverviewWidgetKind.fromCode('retired'), isNull);
    });
  });
}
