import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  test('Decimal is nameable through the barrel alone', () {
    final Decimal amount = Decimal.fromInt(-25);

    expect(amount, Decimal.parse('-25'));
    expect(
      Entry(amount: amount, name: 'rent', sourceID: _accountID).amount,
      isA<Decimal>(),
    );
  });

  test('the accounting types are nameable through the barrel alone', () {
    final NetWorth worth = NetWorth(Decimal.zero, Decimal.zero);
    final DateRange window = DateRange(
      DateTime.utc(2026, 4),
      DateTime.utc(2026, 5),
    );
    final AnalysisItem item = AnalysisItem(
      bucketID: null,
      amount: Decimal.fromInt(1),
      date: DateTime.utc(2026, 4, 15),
      kind: CategoryKind.expense,
    );
    const CategoryResolution resolution = Uncategorized();

    expect(worth.asset, Decimal.zero);
    expect(window.contains(item.date), isTrue);
    expect(resolution, isA<CategoryResolution>());
    expect(Accounting.netWorth(LedgerState()), worth);
  });

  test('the plans cash flow is nameable through the barrel alone', () {
    final PlansCashFlow flow = plansCashFlow(
      ledger: LedgerState(),
      today: DateTime.utc(2026, 10, 3),
    );
    final CashFlowPoint first = flow.days.first;

    expect(first.balance, Decimal.zero);
    expect(flow.days, hasLength(31));
  });

  test('the subscriptions types are nameable through the barrel alone', () {
    final Subscriptions result = subscriptions(
      ledger: LedgerState(),
      today: DateTime.utc(2026, 10, 3),
    );
    final List<SubscriptionPlan> plans = result.plans;
    final List<UpcomingCharge> charges = result.nextCharges;

    expect(plans, isEmpty);
    expect(charges, isEmpty);
    expect(result.planCount, 0);
  });

  test('the safe to spend types are nameable through the barrel alone', () {
    final SafeToSpend result = safeToSpend(
      ledger: LedgerState(),
      today: DateTime.utc(2026, 10, 3),
    );
    final DateRange window = result.window;

    expect(result.amount, Decimal.zero);
    expect(result.incomeAnchor, isNull);
    expect(window.start, DateTime.utc(2026, 10, 3));
  });

  test('the net worth series types are nameable through the barrel alone', () {
    final NetWorthSeries series = netWorthSeries(
      ledger: LedgerState(),
      today: DateTime.utc(2026, 10, 3),
    );
    final List<NetWorthPoint> points = series.points;
    final NetWorthChange? change = series.change;

    expect(points, isEmpty);
    expect(change, isNull);
  });

  test('planGeneratedEntryIDs is nameable through the barrel alone', () {
    final Set<String> ids = planGeneratedEntryIDs(
      ledger: LedgerState(),
      window: DateRange(DateTime.utc(2026, 4), DateTime.utc(2026, 5)),
      today: DateTime.utc(2026, 4, 15),
    );

    expect(ids, isEmpty);
  });

  test('replay is nameable through the barrel alone', () {
    final LedgerState state = LedgerState.replaying([
      UpsertAccount(
        Account(id: _accountID, name: 'wallet', type: AccountType.savings),
      ),
      UpsertEntry(
        Entry(amount: Decimal.one, name: 'rent', sourceID: _accountID),
      ),
    ]);
    state.apply([UpsertCategory(_category)]);

    expect(state.entries.values.single.name, 'rent');
    expect(state.categories[_category.id], _category);
  });
}

final _category = TransactionCategory(
  id: '00000000-0000-4000-8000-000000000002',
  name: 'food',
  kind: CategoryKind.expense,
  colorHex: '#888888',
  includeInAnalysis: true,
  parentID: null,
  symbol: 'tag',
);

const _accountID = '00000000-0000-4000-8000-000000000001';
