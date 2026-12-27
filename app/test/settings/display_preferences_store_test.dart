import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/settings/appearance.dart';
import 'package:spendwise/settings/breakdown_preferences.dart';
import 'package:spendwise/settings/chart_colours.dart';
import 'package:spendwise/settings/chosen_source_ids.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/settings/display_preferences_store.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';

const _idA = 'abcdef01-2345-6789-abcd-ef0123456789';
const _idB = 'bbcdef01-2345-6789-abcd-ef0123456789';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('the scan strip setting', () {
    test('defaults to true when nothing has been saved', () async {
      final prefs = await SharedPreferences.getInstance();

      expect(DisplayPreferencesStore(prefs).load().scanStripEnabled, isTrue);
    });

    test('loads false from the stored key', () async {
      SharedPreferences.setMockInitialValues({'scanStripEnabled': false});
      final prefs = await SharedPreferences.getInstance();

      expect(DisplayPreferencesStore(prefs).load().scanStripEnabled, isFalse);
    });

    test('saves a bool under the stored key and loads it back', () async {
      final prefs = await SharedPreferences.getInstance();
      final store = DisplayPreferencesStore(prefs);

      await store.save(DisplayPreferences(scanStripEnabled: false));
      expect(prefs.get('scanStripEnabled'), isFalse);
      expect(store.load().scanStripEnabled, isFalse);

      await store.save(DisplayPreferences());
      expect(prefs.get('scanStripEnabled'), isTrue);
      expect(store.load().scanStripEnabled, isTrue);
    });

    test('a value of another type loads as true and keeps the rest', () async {
      SharedPreferences.setMockInitialValues({
        'scanStripEnabled': 'false',
        'display.v1.appearance': 'dark',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(loaded.scanStripEnabled, isTrue);
      expect(loaded.appearance, Appearance.dark);
    });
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
        overviewWidgets: const [
          OverviewWidgetKind.comingUp,
          OverviewWidgetKind.today,
        ],
        breakdownChart: BreakdownChart.categoryMap,
        breakdownLevel: BreakdownLevel.subcategories,
        chartColours: ChartColours.contrasting,
        savingsPocketID: 'pocket-1',
        scanStripEnabled: false,
      );

      await DisplayPreferencesStore(prefs).save(saved);

      expect(DisplayPreferencesStore(prefs).load(), saved);
    });

    test('the stored keys and codes load into their preferences', () async {
      SharedPreferences.setMockInitialValues({
        'display.v1.appearance': 'dark',
        'display.v1.overviewWidgets': 'comingUp,today',
        'display.v1.breakdownChart': 'categoryMap',
        'display.v1.breakdownLevel': 'subcategories',
        'display.v1.chartColours': 'themeShades',
        'display.v1.savingsPocket': 'pocket-1',
        'display.v1.accountBalances': '$_idA,$_idB',
      });
      final prefs = await SharedPreferences.getInstance();

      final loaded = DisplayPreferencesStore(prefs).load();

      expect(
        loaded,
        DisplayPreferences(
          appearance: Appearance.dark,
          overviewWidgets: const [
            OverviewWidgetKind.comingUp,
            OverviewWidgetKind.today,
          ],
          breakdownChart: BreakdownChart.categoryMap,
          breakdownLevel: BreakdownLevel.subcategories,
          chartColours: ChartColours.themeShades,
          savingsPocketID: 'pocket-1',
          accountBalanceIDs: ChosenSourceIDs(const {_idA, _idB}),
        ),
      );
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
        overviewWidgets: const [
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
        overviewWidgets: const [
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
          overviewWidgets: const [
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
        accountBalanceIDs: ChosenSourceIDs(const {_idB, _idA}),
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

    test(
      'a stale safe to spend value is ignored on load and removed on save',
      () async {
        SharedPreferences.setMockInitialValues({
          DisplayPreferencesStore.retiredSafeToSpendAccountsKey: 7,
          DisplayPreferencesStore.accountBalancesKey: _idA,
          'display.v1.appearance': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        final store = DisplayPreferencesStore(prefs);

        final loaded = store.load();
        await store.save(loaded);

        expect(loaded.appearance, Appearance.dark);
        expect(loaded.accountBalanceIDs.ids, {_idA});
        expect(
          prefs.containsKey(
            DisplayPreferencesStore.retiredSafeToSpendAccountsKey,
          ),
          isFalse,
        );
        expect(store.load(), loaded);
      },
    );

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
