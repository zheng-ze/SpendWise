import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/settings/display_preferences.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/overview/overview_attention_mapping.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_section_providers.dart';
import 'package:spendwise/ui/overview/overview_slots.dart';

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

  test('savingsPocket comes right after spendingOverTime', () {
    final spendingIndex = overviewCardKinds.indexOf(
      OverviewWidgetKind.spendingOverTime,
    );
    expect(
      overviewCardKinds[spendingIndex + 1],
      OverviewWidgetKind.savingsPocket,
    );
  });

  test('overviewCardFor savingsPocket carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.savingsPocket)!;
    expect(card.title, overviewSavingsPocketTitle);
    expect(card.subtitle, overviewSavingsPocketSubtitle);
  });

  test('overviewCardFor spendingOverTime carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.spendingOverTime)!;
    expect(card.title, 'Spending over time');
    expect(card.subtitle, 'Your monthly totals for the past year');
  });

  test('overviewCardFor needsAttention carries its title and subtitle', () {
    final card = overviewCardFor(OverviewWidgetKind.needsAttention)!;
    expect(card.title, overviewAttentionTitle);
    expect(card.subtitle, overviewAttentionSubtitle);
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

  group('card visibility', () {
    ProviderContainer containerWith(List<Override> overrides) {
      final container = ProviderContainer(overrides: overrides);
      addTearDown(container.dispose);
      return container;
    }

    bool visible(ProviderContainer container, OverviewWidgetKind kind) =>
        container.read(overviewCardFor(kind)!.visible!);

    test('only insights and needsAttention can be hidden', () {
      final hideable = [
        for (final kind in overviewCardKinds)
          if (overviewCardFor(kind)!.visible != null) kind,
      ];
      expect(hideable, [
        OverviewWidgetKind.insights,
        OverviewWidgetKind.needsAttention,
      ]);
    });

    test('insights is hidden when settled empty', () {
      final container = containerWith([
        overviewInsightsSettledEmptyProvider.overrideWithValue(true),
      ]);
      expect(visible(container, OverviewWidgetKind.insights), isFalse);
    });

    test('insights is shown when not settled empty', () {
      final container = containerWith([
        overviewInsightsSettledEmptyProvider.overrideWithValue(false),
      ]);
      expect(visible(container, OverviewWidgetKind.insights), isTrue);
    });

    test('needsAttention is hidden when nothing needs attention', () {
      final container = containerWith([
        overviewAttentionProvider.overrideWithValue(
          const SectionReady<OverviewAttention?>(null),
        ),
      ]);
      expect(visible(container, OverviewWidgetKind.needsAttention), isFalse);
    });

    test('needsAttention is shown when an item needs attention', () {
      final attention = OverviewAttention(countLabel: '1 item', rows: const []);
      final container = containerWith([
        overviewAttentionProvider.overrideWithValue(
          SectionReady<OverviewAttention?>(attention),
        ),
      ]);
      expect(visible(container, OverviewWidgetKind.needsAttention), isTrue);
    });
  });
}
