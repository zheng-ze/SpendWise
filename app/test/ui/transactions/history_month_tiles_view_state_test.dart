import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';

const _upperID = 'ABCDEF01-2345-6789-ABCD-EF0123456789';
final String _lowerID = _upperID.toLowerCase();

BiggestEntryRow _entry({String id = _upperID, String title = 'Lunch'}) =>
    BiggestEntryRow(
      entryId: id,
      date: DateTime.utc(2026, 10, 8),
      title: title,
      caption: 'Food / Card',
      amount: Decimal.parse('12.50'),
    );

AccountActivityRow _account({String id = _upperID}) => AccountActivityRow(
  accountID: id,
  name: 'Card',
  spent: Decimal.parse('12.50'),
  income: Decimal.zero,
  sharePercent: Decimal.parse('100'),
);

void main() {
  group('HistoryMonthTilesKey', () {
    test(
      'local and UTC dates in one month map to the same UTC month start',
      () {
        final local = HistoryMonthTilesKey.forMonth(
          DateTime.utc(2026, 10, 17, 9),
        );
        final utc = HistoryMonthTilesKey.forMonth(DateTime.utc(2026, 10, 31));

        expect(local, utc);
        expect(local.hashCode, utc.hashCode);
        expect(local.month, DateTime.utc(2026, 10));
      },
    );

    test('different months are unequal', () {
      expect(
        HistoryMonthTilesKey.forMonth(DateTime.utc(2026, 10)),
        isNot(HistoryMonthTilesKey.forMonth(DateTime.utc(2026, 11))),
      );
    });
  });

  group('rows', () {
    test('normalize IDs to lowercase', () {
      expect(_entry().entryId, _lowerID);
      expect(_account().accountID, _lowerID);
    });

    test('equal values are equal and a changed field is unequal', () {
      expect(_entry(), _entry(id: _lowerID));
      expect(_entry().hashCode, _entry(id: _lowerID).hashCode);
      expect(_entry(), isNot(_entry(title: 'Dinner')));
      expect(_account(), _account(id: _lowerID));
      expect(_account().hashCode, _account(id: _lowerID).hashCode);
    });
  });

  group('tiles', () {
    test('ready tiles compare list content by value', () {
      final a = SectionReady<List<BiggestEntryRow>>([_entry()]);
      final b = SectionReady<List<BiggestEntryRow>>([_entry()]);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(const SectionReady<List<BiggestEntryRow>>([])));
    });

    test('pending, failed and hidden compare by kind', () {
      expect(const SectionLoading<int>(), const SectionLoading<int>());
      expect(const SectionLoading<int>(), isNot(const SectionFailed<int>()));
      expect(const HistoryMonthTilesHidden(), const HistoryMonthTilesHidden());
    });

    test('shown states compare their tiles', () {
      const pending = SectionLoading<List<BiggestEntryRow>>();
      const accounts = SectionLoading<List<AccountActivityRow>>();
      const failed = SectionFailed<List<AccountActivityRow>>();
      const a = HistoryMonthTilesViewState(
        body: HistoryMonthTilesShown(biggest: pending, byAccount: accounts),
      );
      const b = HistoryMonthTilesViewState(
        body: HistoryMonthTilesShown(biggest: pending, byAccount: accounts),
      );
      const c = HistoryMonthTilesViewState(
        body: HistoryMonthTilesShown(biggest: pending, byAccount: failed),
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });
}
