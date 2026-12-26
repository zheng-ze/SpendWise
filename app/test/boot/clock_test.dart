import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/shell/day_ticker.dart';
import 'package:test_support/test_support.dart';

ProviderContainer _containerWith(DateTime Function() clock) {
  final container = ProviderContainer(
    overrides: [clockProvider.overrideWithValue(clock)],
  );
  addTearDown(container.dispose);
  return container;
}

DayTicker _tickerFor(ProviderContainer container) {
  final ticker = DayTicker(
    clock: container.read(clockProvider),
    onDayChanged: () => container.invalidate(todayProvider),
  );
  addTearDown(ticker.dispose);
  return ticker;
}

void main() {
  test('todayProvider derives UTC midnight from the clock', () {
    final container = _containerWith(() => localDateTime(2026, 10, 3, 15, 30));

    expect(container.read(todayProvider), DateTime.utc(2026, 10, 3));
  });

  test('todayProvider keeps the local calendar day just after midnight', () {
    final container = _containerWith(() => localDateTime(2026, 1, 15, 0, 30));

    expect(container.read(todayProvider), DateTime.utc(2026, 1, 15));
  });

  test('an app resume moves todayProvider to the new day', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    var now = localDateTime(2026, 10, 3, 15, 30);
    final container = _containerWith(() => now);
    final ticker = _tickerFor(container);

    expect(container.read(todayProvider), DateTime.utc(2026, 10, 3));

    now = localDateTime(2026, 10, 4, 1, 15);
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed);

    expect(container.read(todayProvider), DateTime.utc(2026, 10, 4));
  });

  test(
    'the midnight timer re-arms across midnights and stops after dispose',
    () {
      TestWidgetsFlutterBinding.ensureInitialized();
      FakeAsync().run((fake) {
        var now = localDateTime(2026, 10, 3, 23, 59);
        var calls = 0;
        final container = ProviderContainer(
          overrides: [clockProvider.overrideWithValue(() => now)],
        );
        final ticker = DayTicker(
          clock: container.read(clockProvider),
          onDayChanged: () {
            calls++;
            container.invalidate(todayProvider);
          },
        );

        expect(container.read(todayProvider), DateTime.utc(2026, 10, 3));

        now = localDateTime(2026, 10, 4, 0, 1);
        fake.elapse(const Duration(minutes: 2));

        expect(calls, 1);
        expect(container.read(todayProvider), DateTime.utc(2026, 10, 4));

        now = localDateTime(2026, 10, 5, 0, 1);
        fake.elapse(const Duration(days: 1));

        expect(calls, 2);
        expect(container.read(todayProvider), DateTime.utc(2026, 10, 5));

        ticker.dispose();
        now = localDateTime(2026, 10, 6, 0, 1);
        fake.elapse(const Duration(days: 2));

        expect(calls, 2);

        container.dispose();
      });
    },
  );

  test('an unset month follows today into a new month', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    var now = localDateTime(2026, 10, 3, 12);
    final container = _containerWith(() => now);
    final ticker = _tickerFor(container);

    expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 10));

    now = localDateTime(2026, 11, 2, 9);
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed);

    expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 11));
  });

  test('a chosen month stays across a day rollover', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    var now = localDateTime(2026, 10, 3, 12);
    final container = _containerWith(() => now);
    final ticker = _tickerFor(container);
    container.listen(budgetsMonthProvider, (_, _) {});

    container.read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
      2026,
      9,
    );

    now = localDateTime(2026, 11, 2, 9);
    ticker.didChangeAppLifecycleState(AppLifecycleState.resumed);

    expect(container.read(todayProvider), DateTime.utc(2026, 11, 2));
    expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 9));
  });
}
