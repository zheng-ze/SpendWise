import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';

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
        overviewWidgets: [OverviewWidgetKind.today],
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
      final upper = ChosenSourceIDs({'ABCDEF01-2345-4789-ABCD-EF0123456789'});
      final lower = ChosenSourceIDs({'abcdef01-2345-4789-abcd-ef0123456789'});

      expect(upper.ids, {'abcdef01-2345-4789-abcd-ef0123456789'});
      expect(upper, lower);
    });

    test('equality ignores order and instance', () {
      final first = ChosenSourceIDs({'a', 'b'});
      final second = ChosenSourceIDs({'b', 'a'});

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(ChosenSourceIDs({'a'})));
    });
  });

  group('DisplayPreferences accountBalanceIDs', () {
    test('equality and hashCode include the chosen IDs', () {
      final first = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs({'a', 'b'}),
      );
      final same = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs({'b', 'a'}),
      );
      final other = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs({'a'}),
      );

      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(other));
    });

    test('copyWith replaces the chosen IDs and keeps them when omitted', () {
      final chosen = ChosenSourceIDs({'a'});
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

  group('DisplayPreferences safeToSpendAccountIDs', () {
    test('is empty by default', () {
      expect(DisplayPreferences.defaults.safeToSpendAccountIDs.ids, isEmpty);
    });

    test('equality and hashCode include the chosen IDs', () {
      final first = DisplayPreferences(
        safeToSpendAccountIDs: ChosenSourceIDs({'a', 'b'}),
      );
      final same = DisplayPreferences(
        safeToSpendAccountIDs: ChosenSourceIDs({'b', 'a'}),
      );
      final other = DisplayPreferences(
        safeToSpendAccountIDs: ChosenSourceIDs({'a'}),
      );

      expect(first, same);
      expect(first.hashCode, same.hashCode);
      expect(first, isNot(other));
    });

    test('copyWith replaces the chosen IDs and keeps them when omitted', () {
      final chosen = ChosenSourceIDs({'a'});
      final copied = DisplayPreferences.defaults.copyWith(
        safeToSpendAccountIDs: chosen,
      );

      expect(copied.safeToSpendAccountIDs, chosen);
      expect(
        copied.copyWith(appearance: Appearance.dark).safeToSpendAccountIDs,
        chosen,
      );
      expect(copied.accountBalanceIDs.ids, isEmpty);
    });
  });
}
