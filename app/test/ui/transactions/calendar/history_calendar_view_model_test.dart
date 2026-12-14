import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/queries/calendar_days_query.dart';
import 'package:spendwise/ledger/analysis/summaries/calendar.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view_model.dart';
import 'package:spendwise/ui/transactions/calendar/history_calendar_view_state.dart';

const _checkingID = '22222222-2222-2222-2222-222222222222';
const _foodID = '44444444-4444-4444-4444-444444444444';
const _coffeeID = 'ABCDEF01-aaaa-4bbb-8ccc-0123456789ab';
const _teaID = 'bbbbbbbb-0000-4000-8000-000000000002';
const _today = '2027-06-01';
const _settleDelay = Duration(milliseconds: 1);

final _juneKey = HistoryCalendarKey.forMonth(DateTime.utc(2027, 6, 17));
final _gymDay = DateTime.utc(2027, 6, 5);
final _rentDay = DateTime.utc(2027, 6, 20);
final _teaDay = DateTime.utc(2027, 6, 12);

RecurringPlan _plan(String name, String amount, DateTime anchor) {
  return RecurringPlan(
    template: EntryTemplate(
      amount: Decimal.parse(amount),
      name: name,
      categoryID: _foodID,
      sourceID: _checkingID,
    ),
    frequency: RecurrenceFrequency.monthly,
    anchor: anchor,
    lastResolvedDate: anchor.subtract(const Duration(days: 1)),
  );
}

Entry _entry(String id, String amount, String name, DateTime date) {
  return Entry(
    id: id,
    amount: Decimal.parse(amount),
    name: name,
    sourceID: _checkingID,
    categoryID: _foodID,
    date: date,
  );
}

Ledger _ledger({bool withPlans = true}) {
  final ledger = Ledger();
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  ledger.commands.addEntry(_entry(_coffeeID, '-8.00', 'Coffee', _gymDay));
  ledger.commands.addEntry(_entry(_teaID, '-3.00', 'Tea', _teaDay));
  if (!withPlans) return ledger;
  ledger.commands.addPlan(_plan('Rent', '-50.00', _rentDay));
  ledger.commands.addPlan(_plan('Gym', '-20.00', _gymDay));
  return ledger;
}

class _InjectedQueries extends AnalysisQueries {
  _InjectedQueries({required super.ledger, this.injected})
    : super(
        cache: AnalysisCache(runner: syncComputeRunner),
        today: DateTime.parse(_today),
      );

  AnalysisQueryResult<List<CalendarDay>>? injected;
  var retryCount = 0;

  @override
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    final fixed = query is CalendarDaysQuery ? injected : null;
    return fixed as AnalysisQueryResult<T>? ?? super.read(query);
  }

  @override
  Future<void> retry() async {
    retryCount++;
    injected = null;
    notifyListeners();
  }
}

ProviderContainer _container(Ledger ledger, {_InjectedQueries? queries}) {
  final overrides = [
    ledgerProvider.overrideWithValue(ledger),
    clockProvider.overrideWithValue(() => DateTime.parse(_today)),
    analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
    if (queries != null) analysisQueriesProvider.overrideWith((ref) => queries),
  ];
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  return container;
}

SectionState<HistoryCalendarMonth> _stateOf(ProviderContainer container) {
  final provider = historyCalendarViewModelProvider(_juneKey);
  container.listen(provider, (_, _) {});
  return container.read(provider).requireValue;
}

HistoryCalendarMonth _monthOf(ProviderContainer container) {
  return (_stateOf(container) as SectionReady<HistoryCalendarMonth>).value;
}

AnalysisQueryResult<List<CalendarDay>> _result(
  List<CalendarDay>? value, {
  AnalysisQueryState state = AnalysisQueryState.ready,
  required int? revision,
}) {
  return AnalysisQueryResult(
    value: value,
    state: state,
    sourceRevision: revision,
  );
}

void main() {
  group('historyCalendarViewModelProvider', () {
    test('marksRecordedDaysAndPlanDays', () {
      final month = _monthOf(_container(_ledger()));

      expect(month.recordedDays, {_gymDay, _teaDay});
      expect(month.planDays, {_gymDay, _rentDay});
    });

    test('aDaysContentListsItsEntriesAndItsPlans', () {
      final month = _monthOf(_container(_ledger()));

      final day = month.days[_gymDay]!;

      expect(day.entries.single.entryId, _coffeeID.toLowerCase());
      expect(day.entries.single.title, 'Coffee');
      expect(day.entries.single.caption, 'Food / Checking');
      expect(day.plans.single.name, 'Gym');
      expect(day.plans.single.amount, Decimal.parse('-20.00'));
      expect(month.days[_teaDay]!.plans, isEmpty);
      expect(month.days[_rentDay]!.entries, isEmpty);
    });

    test('nextPlanIsTheEarliestOccurrenceInTheMonth', () {
      final month = _monthOf(_container(_ledger()));

      expect(
        month.nextPlan,
        HistoryCalendarPlanRow(
          date: _gymDay,
          name: 'Gym',
          amount: Decimal.parse('-20.00'),
        ),
      );
    });

    test('nextPlanIsNullWithoutPlans', () {
      final month = _monthOf(_container(_ledger(withPlans: false)));

      expect(month.nextPlan, isNull);
      expect(month.planDays, isEmpty);
    });

    test('readsOnlyTheKeysMonth', () {
      final container = _container(_ledger());
      final julyKey = HistoryCalendarKey.forMonth(DateTime.utc(2027, 7, 1));
      final provider = historyCalendarViewModelProvider(julyKey);
      container.listen(provider, (_, _) {});

      final state = container.read(provider).requireValue;

      final month = (state as SectionReady<HistoryCalendarMonth>).value;
      expect(month.recordedDays, isEmpty);
      expect(month.planDays, {
        DateTime.utc(2027, 7, 5),
        DateTime.utc(2027, 7, 20),
      });
    });

    test('readyCollectionsAreUnmodifiable', () {
      final month = _monthOf(_container(_ledger()));

      expect(() => month.recordedDays.add(_rentDay), throwsUnsupportedError);
      expect(() => month.planDays.add(_teaDay), throwsUnsupportedError);
      expect(() => month.days.remove(_gymDay), throwsUnsupportedError);
      expect(month.days[_gymDay]!.entries.removeLast, throwsUnsupportedError);
      expect(month.days[_gymDay]!.plans.removeLast, throwsUnsupportedError);
    });

    test('failureIsFailedAndRetryRecovers', () {
      final ledger = _ledger();
      final queries = _InjectedQueries(
        ledger: ledger,
        injected: _result(
          null,
          state: AnalysisQueryState.failed,
          revision: null,
        ),
      );
      final container = _container(ledger, queries: queries);
      final provider = historyCalendarViewModelProvider(_juneKey);
      container.listen(provider, (_, _) {});
      expect(
        container.read(provider).requireValue,
        isA<SectionFailed<HistoryCalendarMonth>>(),
      );

      container.read(provider.notifier).retry();

      expect(queries.retryCount, 1);
      expect(
        container.read(provider).requireValue,
        isA<SectionReady<HistoryCalendarMonth>>(),
      );
    });

    test('staleRevisionIsPending', () {
      final ledger = _ledger();
      final queries = _InjectedQueries(
        ledger: ledger,
        injected: _result(const [], revision: ledger.revision - 1),
      );
      final container = _container(ledger, queries: queries);

      expect(_stateOf(container), isA<SectionLoading<HistoryCalendarMonth>>());
    });

    test('loadingResultIsPending', () {
      final ledger = _ledger();
      final queries = _InjectedQueries(
        ledger: ledger,
        injected: _result(
          null,
          state: AnalysisQueryState.loading,
          revision: ledger.revision,
        ),
      );
      final container = _container(ledger, queries: queries);

      expect(_stateOf(container), isA<SectionLoading<HistoryCalendarMonth>>());
    });

    test('missingLedgerIsPending', () {
      final container = ProviderContainer(
        overrides: [ledgerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      expect(_stateOf(container), isA<SectionLoading<HistoryCalendarMonth>>());
    });

    test('retryDelegatesWhileMountedAndIsInertAfterDisposal', () async {
      final ledger = _ledger();
      final queries = _InjectedQueries(ledger: ledger);
      final container = _container(ledger, queries: queries);
      final provider = historyCalendarViewModelProvider(_juneKey);
      final subscription = container.listen(provider, (_, _) {});
      final viewModel = container.read(provider.notifier);

      viewModel.retry();
      expect(queries.retryCount, 1);
      subscription.close();
      await Future<void>.delayed(_settleDelay);
      viewModel.retry();

      expect(queries.retryCount, 1);
    });
  });

  group('value equality', () {
    test('keysForTheSameMonthAreEqual', () {
      final first = HistoryCalendarKey.forMonth(DateTime.utc(2027, 6, 3));
      final second = HistoryCalendarKey.forMonth(DateTime.utc(2027, 6, 28));
      final other = HistoryCalendarKey.forMonth(DateTime.utc(2027, 7, 3));

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(other));
    });

    test('equalLedgersGiveEqualReadyStates', () {
      final first = _stateOf(_container(_ledger()));
      final second = _stateOf(_container(_ledger()));
      final withoutPlans = _stateOf(_container(_ledger(withPlans: false)));

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(withoutPlans));
    });
  });
}
