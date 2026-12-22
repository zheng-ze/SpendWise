import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/insights/matched_day_insights.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

final String _groceriesID = testId(1);
final String _diningID = testId(2);
final String _transportID = testId(3);
final String _hobbiesID = testId(4);

final _today = DateTime.utc(2026, 10, 3);
final _julyFirst = DateTime.utc(2026, 7);
final _septemberFirst = DateTime.utc(2026, 9);

const _baselineMonths = [7, 8, 9, 7, 8];
const _baselineAmount = '20';

LedgerView _state() {
  final state = LedgerState();
  for (final id in [_groceriesID, _diningID, _transportID, _hobbiesID]) {
    state.addCategory(
      TransactionCategory(
        id: id,
        name: id,
        kind: CategoryKind.expense,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
  }
  return state;
}

AnalysisItem _expense(String? bucketID, String amount, DateTime date) =>
    AnalysisItem(
      bucketID: bucketID,
      amount: Decimal.parse(amount),
      date: date,
      kind: CategoryKind.expense,
    );

List<AnalysisItem> _baseline(String? bucketID) => [
  for (final month in _baselineMonths)
    _expense(bucketID, _baselineAmount, DateTime.utc(2026, month, 2)),
];

List<AnalysisItem> _history(String? bucketID, {required String observed}) => [
  ..._baseline(bucketID),
  _expense(bucketID, observed, _today),
];

List<AnalysisItem> _threeRisers() => [
  ..._history(_groceriesID, observed: '200'),
  ..._history(_diningID, observed: '150'),
  ..._history(_transportID, observed: '120'),
];

InsightRules _rules({int maximumCategoryChanges = 2}) =>
    InsightRules(maximumCategoryChanges: maximumCategoryChanges);

MatchedDayInsights _movers(
  List<AnalysisItem> items, {
  DateTime? firstRecord,
  bool neverRecorded = false,
}) => categoryMovers(
  items: items,
  state: _state(),
  firstRecordMonth: neverRecorded ? null : firstRecord ?? _julyFirst,
  today: _today,
  rules: _rules(),
);

MatchedDayInsights _capped(List<AnalysisItem> items) => matchedDayInsights(
  items: items,
  state: _state(),
  firstRecordMonth: _julyFirst,
  today: _today,
  rules: _rules(),
);

List<String?> _ids(MatchedDayInsights result) =>
    result.changes.map((change) => change.bucketID).toList();

void main() {
  group('categoryMovers', () {
    test(
      'returns every qualifying category and the capped query is a prefix',
      () {
        final items = _threeRisers();

        final all = _ids(_movers(items));
        final capped = _ids(_capped(items));

        expect(all, [_groceriesID, _diningID, _transportID]);
        expect(capped, all.take(2).toList());
      },
    );

    test('the capped query keeps the uncapped state and windows', () {
      final items = _threeRisers();

      final all = _movers(items);
      final capped = _capped(items);

      expect(capped.state, all.state);
      expect(capped.baselineWindows, all.baselineWindows);
      expect(capped.observedWindow, all.observedWindow);
      expect(capped.changes, all.changes.take(2).toList());
    });

    test('a rise and a fall appear together with signed changes', () {
      final items = [
        ..._history(_groceriesID, observed: '100'),
        ..._history(_diningID, observed: '0'),
      ];

      final changes = _movers(items).changes;

      expect(_ids(_movers(items)), [_groceriesID, _diningID]);
      expect(changes[0].difference, greaterThan(Decimal.zero));
      expect(changes[0].relativeChangePercent, greaterThan(Decimal.zero));
      expect(changes[1].difference, lessThan(Decimal.zero));
      expect(changes[1].relativeChangePercent, lessThan(Decimal.zero));
    });

    test('equal changes sort by bucket ID with the null bucket last', () {
      final items = [
        ..._history(null, observed: '100'),
        ..._history(_diningID, observed: '100'),
        ..._history(_groceriesID, observed: '100'),
      ];

      expect(_ids(_movers(items)), [_groceriesID, _diningID, null]);
    });

    test('a category below a threshold is excluded', () {
      final items = [
        ..._history(_groceriesID, observed: '50'),
        ..._history(_diningID, observed: '150'),
      ];

      expect(_ids(_movers(items)), [_diningID]);
    });

    test('a category present only in the current window never qualifies', () {
      final items = [
        ..._history(_diningID, observed: '150'),
        _expense(_hobbiesID, '500', _today),
      ];

      expect(_ids(_movers(items)), [_diningID]);
    });

    test('a complete baseline with no qualifying change is available', () {
      final result = _movers(const []);

      expect(result.state, InsightState.available);
      expect(result.changes, isEmpty);
      expect(result.baselineWindows, hasLength(baselineWindowCount));
    });

    test('a missing baseline needs history', () {
      final result = _movers(_threeRisers(), neverRecorded: true);

      expect(result.state, InsightState.historyNeeded);
      expect(result.changes, isEmpty);
    });

    test('an incomplete baseline needs history', () {
      final result = _movers(_threeRisers(), firstRecord: _septemberFirst);

      expect(result.state, InsightState.historyNeeded);
      expect(result.changes, isEmpty);
    });
  });
}
