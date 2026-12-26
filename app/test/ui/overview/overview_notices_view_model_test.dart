import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/boot/save_state.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/overview/overview_notices.dart';
import 'package:spendwise/ui/overview/overview_notices_view_model.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:test_support/test_support.dart';

import 'overview_fixture.dart';

void main() {
  ProviderContainer buildContainer() {
    final container = ProviderContainer(
      overrides: [
        ledgerProvider.overrideWithValue(Ledger(state: LedgerState())),
      ],
    );
    addTearDown(container.dispose);
    container.listen(overviewNoticesProvider, (previous, next) {});
    return container;
  }

  List<OverviewNoticeKind> kinds(ProviderContainer container) => [
    for (final notice in container.read(overviewNoticesProvider)) notice.kind,
  ];

  void receive(ProviderContainer container, SaveBannerState state) =>
      container.read(saveStateProvider.notifier).value = state;

  test('a clear save state shows no notice', () {
    final container = buildContainer();

    expect(kinds(container), isEmpty);
  });

  test('retrying shows the save notice', () {
    final container = buildContainer();

    receive(container, SaveBannerState.retrying);

    expect(kinds(container), [OverviewNoticeKind.saveRetrying]);
  });

  test('failedWillRetry still shows the save notice', () {
    final container = buildContainer();

    receive(container, SaveBannerState.failedWillRetry);

    expect(kinds(container), [OverviewNoticeKind.saveRetrying]);
  });

  test('clear removes the save notice', () {
    final container = buildContainer();
    receive(container, SaveBannerState.retrying);

    receive(container, SaveBannerState.clear);

    expect(kinds(container), isEmpty);
  });

  group('plan needs attention', () {
    final anchor = DateTime.utc(2026, 9, 15);
    final octoberClock = DateTime.utc(2026, 10, 20);
    final novemberClock = DateTime.utc(2026, 11, 20);

    late Ledger ledger;
    late String categoryID;
    late String accountID;
    late DateTime now;
    late ProviderContainer container;
    late ProviderSubscription<List<OverviewNotice>> noticesSubscription;

    RecurringPlan planNamed(String name, {String? onCategoryID}) =>
        RecurringPlan(
          template: EntryTemplate(
            amount: Decimal.fromInt(-25),
            name: name,
            sourceID: accountID,
            categoryID: onCategoryID ?? categoryID,
          ),
          frequency: RecurrenceFrequency.monthly,
          anchor: anchor,
          lastResolvedDate: anchor,
        );

    void keepNoticesAlive() {
      noticesSubscription = container.listen(
        overviewNoticesProvider,
        (previous, next) {},
      );
    }

    void dismissPlanNotice() => container
        .read(overviewViewModelProvider.notifier)
        .runNoticeAction(OverviewNoticeAction.dismissPlans);

    OverviewNotice? planNotice() => container
        .read(overviewNoticesProvider)
        .where((notice) => notice.kind == OverviewNoticeKind.planAttention)
        .firstOrNull;

    setUp(() {
      now = octoberClock;
      final account = testAccount();
      final category = testCategory(name: 'Rent');
      accountID = account.id;
      categoryID = category.id;
      ledger = Ledger();
      ledger.commands.addAccount(account);
      ledger.commands.addCategory(category);
      ledger.commands.addPlan(planNamed('Rent plan'));
      container = overviewContainer(ledger, clock: () => now)
        ..listen(overviewViewModelProvider, (previous, next) {});
      keepNoticesAlive();
    });

    test('a plan blocked by a binned category shows the notice', () {
      expect(planNotice(), isNull);

      ledger.commands.deleteCategory(categoryID);

      final notice = planNotice()!;
      expect(notice.title, 'A plan needs attention');
      expect(notice.body, contains('Rent plan'));
    });

    test('dismissing hides the notice', () {
      ledger.commands.deleteCategory(categoryID);

      dismissPlanNotice();

      expect(planNotice(), isNull);
    });

    test('the dismissal survives disposing the notices provider', () async {
      ledger.commands.deleteCategory(categoryID);
      dismissPlanNotice();

      noticesSubscription.close();
      await container.pump();
      keepNoticesAlive();

      expect(planNotice(), isNull);
    });

    test('resolving the block removes the notice without a dismissal', () {
      ledger.commands.deleteCategory(categoryID);
      expect(planNotice(), isNotNull);

      ledger.commands.restoreCategory(categoryID);
      ledger.commands.resolvePlans(now);

      expect(planNotice(), isNull);
      expect(container.read(planNoticeDismissalsProvider), isEmpty);
    });

    test('a block on a new missed date shows the notice again', () {
      ledger.commands.deleteCategory(categoryID);
      dismissPlanNotice();
      ledger.commands.restoreCategory(categoryID);
      ledger.commands.resolvePlans(now);
      now = novemberClock;
      container.invalidate(todayProvider);
      expect(planNotice(), isNull);

      ledger.commands.deleteCategory(categoryID);

      expect(planNotice(), isNotNull);
    });

    test('two blocked plans use the count form', () {
      ledger.commands.addPlan(planNamed('Gym plan'));

      ledger.commands.deleteCategory(categoryID);

      final notice = planNotice()!;
      expect(notice.title, '2 plans need attention');
      expect(notice.body, isNull);
    });

    test('a plan blocking after a dismissal shows only itself', () {
      final phoneCategory = testCategory(name: 'Phone');
      ledger.commands.addCategory(phoneCategory);
      ledger.commands.addPlan(planNamed('Gym plan'));
      ledger.commands.addPlan(
        planNamed('Phone plan', onCategoryID: phoneCategory.id),
      );
      ledger.commands.deleteCategory(categoryID);
      dismissPlanNotice();

      ledger.commands.deleteCategory(phoneCategory.id);

      final notice = planNotice()!;
      expect(notice.title, 'A plan needs attention');
      expect(notice.body, contains('Phone plan'));
      expect(notice.body, isNot(contains('Rent plan')));
      expect(notice.body, isNot(contains('Gym plan')));
    });
  });
}
