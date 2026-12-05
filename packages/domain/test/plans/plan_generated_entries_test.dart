import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _accountID = '00000000-0000-4000-8000-0000000000aa';
const _categoryID = '00000000-0000-4000-8000-0000000000cc';
const _planID = '00000000-0000-4000-8000-0000000000ab';
const _day = Duration(days: 1);

final _today = DateTime.utc(2026, 3, 20);
final _wideWindow = DateRange(DateTime.utc(2026), DateTime.utc(2027));

LedgerState _ledger() {
  final ledger = LedgerState();
  ledger.addAccount(
    Account(id: _accountID, name: 'wallet', type: AccountType.savings),
  );
  ledger.addCategory(
    TransactionCategory(
      id: _categoryID,
      name: 'rent',
      kind: CategoryKind.expense,
      colorHex: '#888888',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  return ledger;
}

EntryTemplate _template() => EntryTemplate(
  amount: Decimal.fromInt(-25),
  name: 'rent',
  sourceID: _accountID,
);

RecurringPlan _plan({
  String id = _planID,
  required DateTime anchor,
  DateTime? endDate,
  DateTime? lastResolvedDate,
}) => RecurringPlan(
  id: id,
  template: _template(),
  frequency: RecurrenceFrequency.monthly,
  anchor: anchor,
  endDate: endDate,
  lastResolvedDate: lastResolvedDate ?? anchor.subtract(_day),
);

Entry _occurrence(DateTime date, {String planID = _planID, DateTime? movedTo}) {
  final made = _template().makeEntry(planID, date);
  return Entry(
    id: made.id,
    date: movedTo ?? date,
    amount: made.amount,
    name: made.name,
    sourceID: _accountID,
  );
}

Set<String> _found(LedgerState ledger, {DateRange? window, DateTime? today}) =>
    planGeneratedEntryIDs(
      ledger: ledger,
      window: window ?? _wideWindow,
      today: today ?? _today,
    );

String _idOn(DateTime date, {String planID = _planID}) =>
    OccurrenceID.make(planID, date);

Entry _postedOn(LedgerState ledger, DateTime date) {
  final id = _idOn(date);
  final posted = ledger.entries[id];
  if (posted == null) fail('no posted entry with id $id');
  return posted;
}

void main() {
  test('resolved plan entries are found and a manual look-alike is not', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: DateTime.utc(2026, 1, 15)));
    ledger.resolvePlans(_today);
    final manual = Entry(
      date: DateTime.utc(2026, 2, 15),
      amount: Decimal.fromInt(-25),
      name: 'rent',
      sourceID: _accountID,
    );
    ledger.addEntry(manual);

    final found = _found(ledger);

    expect(found, {
      _idOn(DateTime.utc(2026, 1, 15)),
      _idOn(DateTime.utc(2026, 2, 15)),
      _idOn(DateTime.utc(2026, 3, 15)),
    });
    expect(found, isNot(contains(manual.id)));
  });

  test('uppercase plan ids still recognise their entries', () {
    const upperID = '00000000-0000-4000-8000-0000000000AB';
    final ledger = _ledger();
    ledger.addPlan(_plan(id: upperID, anchor: DateTime.utc(2026, 3, 15)));
    ledger.resolvePlans(_today);

    expect(_found(ledger), {_idOn(DateTime.utc(2026, 3, 15))});
  });

  test('an entry edited after posting is found through the schedule walk', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: DateTime.utc(2026, 1, 15)));
    ledger.resolvePlans(_today);
    final posted = _postedOn(ledger, DateTime.utc(2026, 2, 15));
    ledger.updateEntry(
      Entry(
        id: posted.id,
        date: DateTime.utc(2026, 2, 20),
        amount: Decimal.fromInt(-40),
        name: posted.name,
        categoryID: _categoryID,
        sourceID: _accountID,
      ),
    );

    expect(_found(ledger), contains(posted.id));
  });

  test('an entry survives its plan anchor moving, through the date check', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: _today));
    ledger.resolvePlans(_today);
    ledger.updatePlan(
      _plan(anchor: DateTime.utc(2026, 3, 27), lastResolvedDate: _today),
    );

    expect(_found(ledger), {_idOn(_today)});
  });

  test('a shortened end date keeps entries made beyond the stuck cursor', () {
    final ledger = _ledger();
    final januaryCursor = DateTime.utc(2026, 1, 15);
    ledger.addPlan(
      _plan(anchor: januaryCursor, lastResolvedDate: januaryCursor),
    );
    ledger.addEntry(_occurrence(DateTime.utc(2026, 2, 15)));
    ledger.addEntry(_occurrence(DateTime.utc(2026, 3, 15)));
    ledger.updatePlan(
      _plan(
        anchor: januaryCursor,
        endDate: DateTime.utc(2026, 1, 31),
        lastResolvedDate: januaryCursor,
      ),
    );

    expect(_found(ledger), {
      _idOn(DateTime.utc(2026, 2, 15)),
      _idOn(DateTime.utc(2026, 3, 15)),
    });
  });

  test('an entry beyond a stuck cursor of an unchanged plan is found', () {
    final ledger = _ledger();
    final januaryCursor = DateTime.utc(2026, 1, 15);
    ledger.addPlan(
      _plan(anchor: januaryCursor, lastResolvedDate: januaryCursor),
    );
    ledger.addEntry(_occurrence(DateTime.utc(2026, 3, 15)));

    expect(_found(ledger), {_idOn(DateTime.utc(2026, 3, 15))});
  });

  test('an entry with both its date and plan schedule edited is not found', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: _today));
    ledger.resolvePlans(_today);
    ledger.updatePlan(
      _plan(anchor: DateTime.utc(2026, 3, 27), lastResolvedDate: _today),
    );
    final posted = _postedOn(ledger, _today);
    ledger.updateEntry(
      Entry(
        id: posted.id,
        date: DateTime.utc(2026, 3, 18),
        amount: posted.amount,
        name: posted.name,
        sourceID: _accountID,
      ),
    );

    expect(_found(ledger), isEmpty);
  });

  test('a binned plan entry is not found', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: DateTime.utc(2026, 3, 15)));
    ledger.resolvePlans(_today);
    ledger.archiveEntry(_idOn(DateTime.utc(2026, 3, 15)));

    expect(_found(ledger), isEmpty);
  });

  test('an archived entry held among the entries is not found', () {
    final posted = _occurrence(DateTime.utc(2026, 3, 15));
    final ledger = LedgerState(
      entries: {posted.id: posted.settingLifecycle(LifecycleState.archived)},
      plans: {_planID: _plan(anchor: DateTime.utc(2026, 3, 15))},
    );

    expect(_found(ledger), isEmpty);
  });

  test('entries dated outside the half-open window are not returned', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: DateTime.utc(2026, 1, 15)));
    ledger.resolvePlans(_today);
    final window = DateRange(
      DateTime.utc(2026, 2, 15),
      DateTime.utc(2026, 3, 15),
    );

    expect(_found(ledger, window: window), {_idOn(DateTime.utc(2026, 2, 15))});
  });

  test('occurrences after today are ignored by the schedule walk', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: DateTime.utc(2026, 1, 15)));
    ledger.addEntry(
      _occurrence(
        DateTime.utc(2026, 4, 15),
        movedTo: DateTime.utc(2026, 3, 10),
      ),
    );

    expect(_found(ledger), isEmpty);
  });

  test('occurrences after the end date are ignored by the schedule walk', () {
    final ledger = _ledger();
    ledger.addPlan(
      _plan(
        anchor: DateTime.utc(2026, 1, 15),
        endDate: DateTime.utc(2026, 2, 20),
      ),
    );
    ledger.addEntry(
      _occurrence(
        DateTime.utc(2026, 3, 15),
        movedTo: DateTime.utc(2026, 2, 10),
      ),
    );

    expect(_found(ledger), isEmpty);
  });

  test('entries of a deleted plan are not found', () {
    final ledger = _ledger();
    ledger.addPlan(_plan(anchor: DateTime.utc(2026, 1, 15)));
    ledger.resolvePlans(_today);
    ledger.deletePlan(_planID);

    expect(ledger.entries, isNotEmpty);
    expect(_found(ledger), isEmpty);
  });

  test('entries of a plan retired by its end date are not found', () {
    final ledger = _ledger();
    ledger.addPlan(
      _plan(
        anchor: DateTime.utc(2026, 1, 15),
        endDate: DateTime.utc(2026, 2, 15),
      ),
    );
    ledger.resolvePlans(_today);

    expect(ledger.plans, isEmpty);
    expect(ledger.entries, isNotEmpty);
    expect(_found(ledger), isEmpty);
  });

  test('a ledger without plans recognises nothing', () {
    final ledger = _ledger();
    ledger.addEntry(
      Entry(date: _today, amount: Decimal.one, name: 'x', sourceID: _accountID),
    );

    expect(_found(ledger), isEmpty);
  });
}
