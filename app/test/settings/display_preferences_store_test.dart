import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';

const _idA = 'abcdef01-2345-6789-abcd-ef0123456789';
const _idB = 'bbcdef01-2345-6789-abcd-ef0123456789';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('DisplayPreferencesStore.load', () {
    test('empty storage loads the defaults', () async {
      final prefs = await SharedPreferences.getInstance();

      expect(
        DisplayPreferencesStore(prefs).load(),
        DisplayPreferences.defaults,
      );
    });

    test('every field round-trips, including the savings pocket', () async {
      final prefs = await SharedPreferences.getInstance();
      final saved = DisplayPreferences(
        appearance: Appearance.dark,
        overviewWidgets: [
          OverviewWidgetKind.comingUp,
          OverviewWidgetKind.today,
        ],
        breakdownChart: BreakdownChart.categoryMap,
        breakdownLevel: BreakdownLevel.subcategories,
        chartColours: ChartColours.contrasting,
        savingsPocketID: 'pocket-1',
      );

      await DisplayPreferencesStore(prefs).save(saved);

      expect(DisplayPreferencesStore(prefs).load(), saved);
    });

    test('retired insight keys are ignored and load the defaults', () async {
      SharedPreferences.setMockInitialValues({
        'display.v1.insights.categoryChanges': false,
        'display.v1.insights.usualPace': false,
        'display.v1.insights.dismissed': ['2026-10:abc'],
      });
      final prefs = await SharedPreferences.getInstance();

      expect(
        DisplayPreferencesStore(prefs).load(),
        DisplayPreferences.defaults,
      );
    });

    test('an empty widget value loads an empty set', () async {
      SharedPreferences.setMockInitialValues({
        'display.v1.overviewWidgets': '',
      });
      final prefs = await SharedPreferences.getInstance();

      expect(DisplayPreferencesStore(prefs).load().overviewWidgets, isEmpty);
    });

    test('the safeToSpend kind code round-trips in overviewWidgets', () async {
      final prefs = await SharedPreferences.getInstance();
      final saved = DisplayPreferences(
        overviewWidgets: [
          OverviewWidgetKind.safeToSpend,
          OverviewWidgetKind.today,
        ],
      );

      await DisplayPreferencesStore(prefs).save(saved);

      expect(
        prefs.getString('display.v1.overviewWidgets'),
        'safeToSpend,today',
      );
      expect(DisplayPreferencesStore(prefs).load(), saved);
    });

    test('the paceVsUsual kind code round-trips in overviewWidgets', () async {
      final prefs = await SharedPreferences.getInstance();
      final saved = DisplayPreferences(
        overviewWidgets: [
          OverviewWidgetKind.paceVsUsual,
          OverviewWidgetKind.today,
        ],
      );

      await DisplayPreferencesStore(prefs).save(saved);

      expect(
        prefs.getString('display.v1.overviewWidgets'),
        'paceVsUsual,today',
      );
      expect(DisplayPreferencesStore(prefs).load(), saved);
    });

    test(
      'the subscriptions kind code round-trips in overviewWidgets',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final saved = DisplayPreferences(
          overviewWidgets: [
            OverviewWidgetKind.subscriptions,
            OverviewWidgetKind.today,
          ],
        );

        await DisplayPreferencesStore(prefs).save(saved);

        expect(
          prefs.getString('display.v1.overviewWidgets'),
          'subscriptions,today',
        );
        expect(DisplayPreferencesStore(prefs).load(), saved);
      },
    );

    test('unknown and duplicate widget codes are dropped', () async {
      SharedPreferences.setMockInitialValues({
        'display.v1.overviewWidgets': 'today,nope,today,comingUp,also-nope',
      });
      final prefs = await SharedPreferences.getInstance();

      expect(DisplayPreferencesStore(prefs).load().overviewWidgets, [
        OverviewWidgetKind.today,
        OverviewWidgetKind.comingUp,
      ]);
    });

    test('a missing account balances key loads an empty set', () async {
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.accountBalanceIDs.ids, isEmpty);
    });

    test('chosen account balance IDs round-trip', () async {
      final prefs = await SharedPreferences.getInstance();
      final saved = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs({_idB, _idA}),
      );

      await DisplayPreferencesStore(prefs).save(saved);

      expect(DisplayPreferencesStore(prefs).load(), saved);
      expect(
        prefs.getString(DisplayPreferencesStore.accountBalancesKey),
        '$_idA,$_idB',
      );
    });

    test('a non-string account balances value loads an empty set', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.accountBalancesKey: 7,
        'display.v1.appearance': 'dark',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.accountBalanceIDs.ids, isEmpty);
      expect(loaded.appearance, Appearance.dark);
    });

    test('an empty account balances string loads an empty set', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.accountBalancesKey: '',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.accountBalanceIDs.ids, isEmpty);
    });

    test('account balance IDs are lowercased and cleaned', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.accountBalancesKey:
            '${_idA.toUpperCase()},,$_idA,$_idB,',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.accountBalanceIDs.ids, {_idA, _idB});
    });

    test('saving an empty account balance set removes the key', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.accountBalancesKey: _idA,
      });
      final prefs = await SharedPreferences.getInstance();

      await DisplayPreferencesStore(prefs).save(DisplayPreferences());

      expect(
        prefs.containsKey(DisplayPreferencesStore.accountBalancesKey),
        isFalse,
      );
    });

    test('a missing safe to spend key loads an empty set', () async {
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.safeToSpendAccountIDs.ids, isEmpty);
    });

    test('a non-string safe to spend value loads an empty set', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.safeToSpendAccountsKey: 7,
        'display.v1.appearance': 'dark',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.safeToSpendAccountIDs.ids, isEmpty);
      expect(loaded.appearance, Appearance.dark);
    });

    test('an empty safe to spend string loads an empty set', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.safeToSpendAccountsKey: '',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.safeToSpendAccountIDs.ids, isEmpty);
    });

    test('safe to spend IDs are lowercased and cleaned', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.safeToSpendAccountsKey:
            '${_idA.toUpperCase()},,$_idA,$_idB,',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.safeToSpendAccountIDs.ids, {_idA, _idB});
    });

    test('safe to spend IDs save sorted and round-trip', () async {
      final prefs = await SharedPreferences.getInstance();
      final saved = DisplayPreferences(
        safeToSpendAccountIDs: ChosenSourceIDs({_idB, _idA}),
      );

      await DisplayPreferencesStore(prefs).save(saved);

      expect(DisplayPreferencesStore(prefs).load(), saved);
      expect(
        prefs.getString(DisplayPreferencesStore.safeToSpendAccountsKey),
        '$_idA,$_idB',
      );
    });

    test('saving an empty safe to spend set removes the key', () async {
      SharedPreferences.setMockInitialValues({
        DisplayPreferencesStore.safeToSpendAccountsKey: _idA,
      });
      final prefs = await SharedPreferences.getInstance();

      await DisplayPreferencesStore(prefs).save(DisplayPreferences());

      expect(
        prefs.containsKey(DisplayPreferencesStore.safeToSpendAccountsKey),
        isFalse,
      );
    });

    test('the two chosen sets save and load independently', () async {
      final prefs = await SharedPreferences.getInstance();
      final saved = DisplayPreferences(
        accountBalanceIDs: ChosenSourceIDs({_idA}),
        safeToSpendAccountIDs: ChosenSourceIDs({_idB}),
      );

      await DisplayPreferencesStore(prefs).save(saved);
      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.accountBalanceIDs.ids, {_idA});
      expect(loaded.safeToSpendAccountIDs.ids, {_idB});
      expect(prefs.getString(DisplayPreferencesStore.accountBalancesKey), _idA);
    });

    test('unknown enum codes fall back to their defaults', () async {
      SharedPreferences.setMockInitialValues({
        'display.v1.appearance': 'neon',
        'display.v1.breakdownChart': 'pie',
        'display.v1.breakdownLevel': 'streets',
        'display.v1.chartColours': 'rainbow',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.appearance, Appearance.system);
      expect(loaded.breakdownChart, BreakdownChart.donut);
      expect(loaded.breakdownLevel, BreakdownLevel.categories);
      expect(loaded.chartColours, ChartColours.categoryColours);
    });
  });
}
