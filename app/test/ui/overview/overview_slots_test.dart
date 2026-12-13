import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_card_statement_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_insights_mapping.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_section.dart';
import 'package:spendwise/ui/overview/overview_slots.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';
import 'package:spendwise/ui/overview/overview_top_categories_mapping.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

class _FakeOverviewViewModel implements OverviewViewModel {
  @override
  void clearStep() {}

  @override
  void openBudget(String budgetID) {}

  @override
  void openEntry(String id) {}

  @override
  void requestBudgets() {}

  @override
  void requestTrends() {}

  @override
  void requestEditOverview() {}

  @override
  void requestHistory() {}

  int accountPickerRequests = 0;
  int pocketPickerRequests = 0;

  @override
  void requestAccountPicker() => accountPickerRequests++;

  @override
  void requestPocketPicker() => pocketPickerRequests++;

  @override
  void setSavingsPocket(String id) {}

  @override
  void requestPlans() {}

  @override
  void requestAddPlan() {}

  @override
  void setChosenAccounts(Set<String> ids) {}

  @override
  void retryReads() {}

  @override
  void runNoticeAction(OverviewNoticeAction action) {}
}

final _day = DateTime.utc(2026, 5, 20);

SectionState<T> _section<T>(T? value, {bool failed = false}) {
  if (failed) return const SectionFailed();
  return value == null ? const SectionLoading() : SectionReady(value);
}

OverviewViewState _viewState({
  OverviewInsights? insights,
  OverviewWeekSoFar? weekSoFar,
  bool insightsFailed = false,
  bool insightsSettledEmpty = false,
  List<OverviewCardStatementRow>? cardStatements,
  OverviewTopCategories? topCategories,
  OverviewSpendingOverTime? spendingOverTime,
  bool spendingOverTimeFailed = false,
  OverviewSavingsPocket? savingsPocket,
  OverviewAttention? attention,
}) => OverviewViewState(
  day: _day,
  today: const SectionLoading(),
  recent: null,
  upcoming: null,
  thisMonth: const SectionLoading(),
  insights: _section(insights, failed: insightsFailed),
  weekSoFar: _section(weekSoFar),
  insightsSettledEmpty: insightsSettledEmpty,
  cardStatements: cardStatements,
  topCategories: _section(topCategories),
  spendingOverTime: _section(spendingOverTime, failed: spendingOverTimeFailed),
  accountBalances: const [],
  savingsPocket: savingsPocket,
  attention: attention,
);

void main() {
  const defaultKinds = [
    OverviewWidgetKind.needsAttention,
    OverviewWidgetKind.today,
    OverviewWidgetKind.thisMonth,
    OverviewWidgetKind.recentEntries,
    OverviewWidgetKind.cardStatement,
    OverviewWidgetKind.comingUp,
    OverviewWidgetKind.accountBalances,
    OverviewWidgetKind.budgetWatch,
    OverviewWidgetKind.insights,
    OverviewWidgetKind.spendingOverTime,
    OverviewWidgetKind.savingsPocket,
    OverviewWidgetKind.weekSoFar,
    OverviewWidgetKind.safeToSpend,
    OverviewWidgetKind.paceVsUsual,
    OverviewWidgetKind.subscriptions,
  ];
  const cardKinds = [
    OverviewWidgetKind.today,
    OverviewWidgetKind.thisMonth,
    OverviewWidgetKind.recentEntries,
    OverviewWidgetKind.topCategories,
    OverviewWidgetKind.cardStatement,
    OverviewWidgetKind.comingUp,
    OverviewWidgetKind.accountBalances,
    OverviewWidgetKind.spendingOverTime,
    OverviewWidgetKind.savingsPocket,
    OverviewWidgetKind.budgetWatch,
    OverviewWidgetKind.insights,
    OverviewWidgetKind.weekSoFar,
    OverviewWidgetKind.safeToSpend,
    OverviewWidgetKind.paceVsUsual,
    OverviewWidgetKind.subscriptions,
    OverviewWidgetKind.needsAttention,
  ];

  test('overviewCardKinds lists the card kinds in declaration order', () {
    expect(overviewCardKinds, cardKinds);
  });

  test('overviewCardFor subscriptions carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.subscriptions)!;
    expect(card.title, overviewSubscriptionsTitle);
    expect(card.subtitle, overviewSubscriptionsSubtitle);
  });

  test('overviewCardFor paceVsUsual carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.paceVsUsual)!;
    expect(card.title, overviewPaceTitle);
    expect(card.subtitle, overviewPaceSubtitle);
  });

  test('overviewCardFor safeToSpend carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.safeToSpend)!;
    expect(card.title, overviewSafeToSpendTitle);
    expect(card.subtitle, overviewSafeToSpendSubtitle);
  });

  test('accountBalances comes right after comingUp', () {
    final comingUpIndex = overviewCardKinds.indexOf(
      OverviewWidgetKind.comingUp,
    );
    expect(
      overviewCardKinds[comingUpIndex + 1],
      OverviewWidgetKind.accountBalances,
    );
  });

  test('overviewCardFor accountBalances carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.accountBalances)!;
    expect(card.title, 'Account balances');
    expect(card.subtitle, 'Balances of the accounts you choose');
  });

  test('topCategories comes right after recentEntries', () {
    final recentIndex = overviewCardKinds.indexOf(
      OverviewWidgetKind.recentEntries,
    );
    expect(
      overviewCardKinds[recentIndex + 1],
      OverviewWidgetKind.topCategories,
    );
  });

  group('overviewCardFor topCategories', () {
    final viewModel = _FakeOverviewViewModel();
    final card = overviewCardFor(OverviewWidgetKind.topCategories);

    Widget? buildSlot(OverviewTopCategories? topCategories) =>
        card!.build(_viewState(topCategories: topCategories), viewModel);

    test('builds a widget while the read is pending', () {
      expect(buildSlot(null), isA<Widget>());
    });

    test('builds a widget with no rows', () {
      final empty = OverviewTopCategories(
        caption: 'May so far',
        rows: const [],
      );
      expect(buildSlot(empty), isA<Widget>());
    });

    test('builds a widget with rows', () {
      final withRows = OverviewTopCategories(
        caption: 'May so far',
        rows: const [
          OverviewTopCategoryRow(
            name: 'Food',
            symbolName: 'fork.knife',
            savedHex: null,
            amount: '10.00',
            barRatio: 1,
          ),
        ],
      );
      expect(buildSlot(withRows), isA<Widget>());
    });
  });

  test('savingsPocket comes right after spendingOverTime', () {
    final spendingIndex = overviewCardKinds.indexOf(
      OverviewWidgetKind.spendingOverTime,
    );
    expect(
      overviewCardKinds[spendingIndex + 1],
      OverviewWidgetKind.savingsPocket,
    );
  });

  group('overviewCardFor savingsPocket', () {
    final card = overviewCardFor(OverviewWidgetKind.savingsPocket)!;

    test('carries its title and subtitle', () {
      expect(card.title, overviewSavingsPocketTitle);
      expect(card.subtitle, overviewSavingsPocketSubtitle);
    });

    test('passes a null pocket to the tray while none is chosen', () {
      final built = card.build(_viewState(), _FakeOverviewViewModel());
      expect((built as SavingsPocketTray).pocket, isNull);
    });

    test('passes the chosen pocket to the tray', () {
      const chosen = OverviewSavingsPocket(name: 'Holiday', balance: '10.00');
      final built = card.build(
        _viewState(savingsPocket: chosen),
        _FakeOverviewViewModel(),
      );
      expect((built as SavingsPocketTray).pocket, chosen);
    });

    test('choosing requests the pocket picker, not the account picker', () {
      final viewModel = _FakeOverviewViewModel();
      final built = card.build(_viewState(), viewModel) as SavingsPocketTray;

      built.onChoose();

      expect(viewModel.pocketPickerRequests, 1);
      expect(viewModel.accountPickerRequests, 0);
    });
  });

  group('overviewCardFor spendingOverTime', () {
    final viewModel = _FakeOverviewViewModel();
    final card = overviewCardFor(OverviewWidgetKind.spendingOverTime)!;

    Widget? buildSlot({
      OverviewSpendingOverTime? spendingOverTime,
      bool failed = false,
    }) => card.build(
      _viewState(
        spendingOverTime: spendingOverTime,
        spendingOverTimeFailed: failed,
      ),
      viewModel,
    );

    test('carries its title and subtitle', () {
      expect(card.title, 'Spending over time');
      expect(card.subtitle, 'Your monthly totals for the past year');
    });

    test('builds a widget while the read is pending', () {
      expect(buildSlot(), isA<Widget>());
    });

    test('builds a widget when the read failed', () {
      expect(buildSlot(failed: true), isA<Widget>());
    });

    test('builds a widget with no spending', () {
      final empty = OverviewSpendingOverTime(
        rangeTitle: 'Jun 2025 - May 2026',
        months: const [],
        isEmpty: true,
      );
      expect(buildSlot(spendingOverTime: empty), isA<Widget>());
    });

    test('builds a widget with months', () {
      final withMonths = OverviewSpendingOverTime(
        rangeTitle: 'Jun 2025 - May 2026',
        months: const [
          OverviewSpendingMonth(
            label: 'May',
            semanticLabel: 'May 2026, 10.00',
            value: 10,
          ),
        ],
        isEmpty: false,
      );
      expect(buildSlot(spendingOverTime: withMonths), isA<Widget>());
    });
  });

  group('overviewWidgetsOrDefault', () {
    test('an empty list becomes the defaults', () {
      expect(
        overviewWidgetsOrDefault(const []),
        DisplayPreferences.defaults.overviewWidgets,
      );
    });

    test('the defaults are the fifteen card kinds', () {
      expect(DisplayPreferences.defaults.overviewWidgets, defaultKinds);
    });

    test(
      'savingsPocket is at index 10 of the defaults, between spendingOverTime '
      'and weekSoFar',
      () {
        final kinds = DisplayPreferences.defaults.overviewWidgets;
        expect(kinds[9], OverviewWidgetKind.spendingOverTime);
        expect(kinds[10], OverviewWidgetKind.savingsPocket);
        expect(kinds[11], OverviewWidgetKind.weekSoFar);
      },
    );

    test('needsAttention is first in the defaults', () {
      expect(
        DisplayPreferences.defaults.overviewWidgets.first,
        OverviewWidgetKind.needsAttention,
      );
    });

    test('subscriptions is last in the defaults, after paceVsUsual', () {
      final defaults = DisplayPreferences.defaults.overviewWidgets;
      expect(defaults.last, OverviewWidgetKind.subscriptions);
      expect(defaults[defaults.length - 2], OverviewWidgetKind.paceVsUsual);
    });

    test('a stored list without the newer kinds does not gain them', () {
      const stored = [OverviewWidgetKind.today, OverviewWidgetKind.comingUp];
      expect(overviewWidgetsOrDefault(stored), stored);
    });

    test('a list with a card kind is returned unchanged', () {
      const stored = [
        OverviewWidgetKind.topCategories,
        OverviewWidgetKind.comingUp,
      ];
      expect(overviewWidgetsOrDefault(stored), stored);
    });

    test('a stored list without accountBalances does not gain it', () {
      const stored = [OverviewWidgetKind.today, OverviewWidgetKind.comingUp];
      expect(overviewWidgetsOrDefault(stored), stored);
    });

    test('a stored list without savingsPocket does not gain it', () {
      const stored = [OverviewWidgetKind.today, OverviewWidgetKind.comingUp];
      expect(overviewWidgetsOrDefault(stored), stored);
    });

    test('a stored list without insights or weekSoFar does not gain them', () {
      const stored = [OverviewWidgetKind.today, OverviewWidgetKind.budgetWatch];
      expect(overviewWidgetsOrDefault(stored), stored);
    });
  });

  group('overviewSlotFor cardStatement', () {
    final viewModel = _FakeOverviewViewModel();

    test('is present while the read is pending', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.cardStatement,
        viewState: _viewState(),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });

    test('is present when no card owes anything', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.cardStatement,
        viewState: _viewState(cardStatements: const []),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });

    test('is present with rows', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.cardStatement,
        viewState: _viewState(
          cardStatements: const [
            OverviewCardStatementRow(
              cardName: 'Amex Card',
              payable: 'S\$399.60',
              daysToCut: '12 days',
              cutDate: 'Closes 15 October',
              cycleAmount: 'S\$285.10',
            ),
          ],
        ),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });
  });

  group('overviewSlotFor insights', () {
    final viewModel = _FakeOverviewViewModel();

    test('is null when settled empty without a failure', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.insights,
        viewState: _viewState(insightsSettledEmpty: true),
        viewModel: viewModel,
      );
      expect(slot, isNull);
    });

    test('is present when history is needed', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.insights,
        viewState: _viewState(insights: const OverviewInsightsHistoryNeeded()),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });

    test('is present when the read failed', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.insights,
        viewState: _viewState(insightsFailed: true),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });

    test('is present while the read is pending', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.insights,
        viewState: _viewState(),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });
  });

  group('overviewSlotFor weekSoFar', () {
    final viewModel = _FakeOverviewViewModel();

    test('is present when history is needed', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.weekSoFar,
        viewState: _viewState(weekSoFar: const OverviewWeekHistoryNeeded()),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });

    test('is present when available', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.weekSoFar,
        viewState: _viewState(
          weekSoFar: const OverviewWeekAvailable(
            range: 'Mon - Wed',
            total: '10.00',
            comparison: null,
            totalTone: null,
            usualNote: 'note',
          ),
        ),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });

    test('is present while the read is pending', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.weekSoFar,
        viewState: _viewState(),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });
  });
  group('needsAttention', () {
    final viewModel = _FakeOverviewViewModel();

    test('carries its title and subtitle', () {
      final card = overviewCardFor(OverviewWidgetKind.needsAttention)!;
      expect(card.title, overviewAttentionTitle);
      expect(card.subtitle, overviewAttentionSubtitle);
    });

    test('is null when nothing needs attention', () {
      final slot = overviewSlotFor(
        OverviewWidgetKind.needsAttention,
        viewState: _viewState(),
        viewModel: viewModel,
      );
      expect(slot, isNull);
    });

    test('is present when an item needs attention', () {
      final attention = OverviewAttention(countLabel: '1 item', rows: const []);
      final slot = overviewSlotFor(
        OverviewWidgetKind.needsAttention,
        viewState: _viewState(attention: attention),
        viewModel: viewModel,
      );
      expect(slot, isNotNull);
    });
  });
}
