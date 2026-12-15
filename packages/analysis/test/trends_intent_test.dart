import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/trends/trends_calendar.dart';
import 'package:analysis/trends/trends_intent.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _today = DateTime.utc(2026, 10, 15);
final _currentMonth = monthSerial(_today);
final _context = TrendsContext(
  currentMonth: _currentMonth,
  bounds: TrendsBounds.fromFirstRecord(DateTime.utc(2020, 3), _currentMonth),
);

TrendsIntent _initial() => TrendsIntent.initial(_today);

TrendsIntent _inYear() =>
    _initial().withMode(AnalysisPeriodMode.year, _context);

void main() {
  group('opening', () {
    test('starts on expense and the current month, following the clock', () {
      final intent = _initial();

      expect(intent.kind, CategoryKind.expense);
      expect(intent.mode, AnalysisPeriodMode.month);
      expect(intent.followsCurrent, isTrue);
      expect(intent.rememberedMonth, 10);
      expect(intent.effective(_context).selected, _currentMonth);
    });

    test('a pinned intent keeps its own basis', () {
      final intent = _initial().withSlot(2, _context);

      expect(intent.followsCurrent, isFalse);
      expect(
        monthStartOf(intent.effective(_context).selected),
        DateTime.utc(2026, 3),
      );
      expect(intent.rememberedMonth, 3);
    });
  });

  group('kind', () {
    test('the same kind returns the same intent', () {
      final intent = _initial();

      expect(
        identical(intent.withKind(CategoryKind.expense, _context), intent),
        isTrue,
      );
    });

    test('a new kind adopts the displayed basis and keeps following', () {
      final intent = _initial().withKind(CategoryKind.income, _context);

      expect(intent.kind, CategoryKind.income);
      expect(intent.followsCurrent, isTrue);
      expect(intent.selected, _currentMonth);
      expect(intent.rememberedMonth, 10);
    });

    test('a new kind in year mode keeps the remembered month', () {
      final intent = _inYear().withKind(CategoryKind.income, _context);

      expect(intent.kind, CategoryKind.income);
      expect(intent.mode, AnalysisPeriodMode.year);
      expect(intent.rememberedMonth, 10);
    });
  });

  group('mode', () {
    test('the same mode returns the same intent', () {
      final intent = _initial();

      expect(
        identical(intent.withMode(AnalysisPeriodMode.month, _context), intent),
        isTrue,
      );
    });

    test('month to year saves the month basis and selects its year', () {
      final intent = _inYear();

      expect(intent.mode, AnalysisPeriodMode.year);
      expect(intent.followsCurrent, isFalse);
      expect(intent.selected, 2026);
      expect(intent.rememberedBasis?.selected, _currentMonth);
    });

    test('a mode round trip restores the saved month basis', () {
      final back = _inYear().withMode(AnalysisPeriodMode.month, _context);

      expect(back.mode, AnalysisPeriodMode.month);
      expect(back.selected, _currentMonth);
      expect(back.rememberedBasis, isNull);
    });

    test('year to month applies the remembered month to the selected year', () {
      final earlier = _inYear().withSlot(1, _context);
      final month = earlier.withMode(AnalysisPeriodMode.month, _context);

      expect(earlier.rememberedBasis, isNull);
      expect(monthStartOf(month.selected), DateTime.utc(2025, 10));
    });
  });

  group('slots and paging', () {
    test('an invalid slot index returns the same intent', () {
      final intent = _initial();

      expect(identical(intent.withSlot(-1, _context), intent), isTrue);
      expect(identical(intent.withSlot(12, _context), intent), isTrue);
    });

    test('a month slot keeps the saved basis and a year slot consumes it', () {
      final month = _initial().withSlot(0, _context);
      final saved = _inYear();
      final year = saved.withSlot(1, _context);

      expect(month.rememberedBasis, isNull);
      expect(saved.withSlot(2, _context).rememberedBasis, isNull);
      expect(year.selected, 2025);
      expect(year.rememberedMonth, saved.rememberedMonth);
    });

    test('month paging moves a calendar year and keeps the month', () {
      final previous = _initial().pagedPrevious(_context);
      final next = previous.pagedNext(_context);

      expect(monthStartOf(previous.selected), DateTime.utc(2025, 10));
      expect(monthStartOf(next.selected), DateTime.utc(2026, 10));
    });

    test('blocked paging returns the same intent', () {
      final intent = _inYear();
      final oldest = _inYear().pagedPrevious(_context).pagedPrevious(_context);

      expect(identical(intent.pagedNext(_context), intent), isTrue);
      expect(identical(oldest.pagedPrevious(_context), oldest), isTrue);
    });

    test('year paging steps three years and consumes the saved basis', () {
      final previous = _inYear().pagedPrevious(_context);

      expect(previous.selected, 2023);
      expect(previous.rememberedBasis, isNull);
    });
  });

  test('intents with the same fields are equal', () {
    expect(_initial(), _initial());
    expect(_initial(), isNot(_inYear()));
    expect(_inYear().props, contains(2026));
  });
}
