import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/layout/waterfall.dart';

const _gap = 10.0;

({int column, double top}) _place(List<double> bottoms, int span) =>
    placeWaterfallCard(columnBottoms: bottoms, span: span);

WaterfallColumns _columns3() => WaterfallColumns(columnCount: 3, gap: _gap);

void main() {
  group('placeWaterfallCard', () {
    test('empty columns put a one-column card at column 0 top 0', () {
      expect(_place([0, 0, 0], 1), (column: 0, top: 0.0));
    });

    test('a one-column card goes to the shortest column', () {
      expect(_place([300, 100, 200], 1), (column: 1, top: 100.0));
    });

    test('a one-column card takes the leftmost of equal columns', () {
      expect(_place([200, 100, 100], 1), (column: 1, top: 100.0));
    });

    test('a two-column card takes the pair with the least waste', () {
      expect(_place([210, 210, 510], 2), (column: 0, top: 210.0));
    });

    test('a two-column card prefers the lower top on equal waste', () {
      expect(_place([300, 100, 200], 2), (column: 1, top: 200.0));
    });

    test('a two-column card takes the leftmost pair on a full tie', () {
      expect(_place([100, 100, 100], 2), (column: 0, top: 100.0));
    });

    test('a span wider than the grid is clamped to the column count', () {
      expect(_place([120], 2), (column: 0, top: 120.0));
    });

    test('a two-column card leaves an unavoidable gap beside tall columns', () {
      expect(_place([100, 400, 100], 2), (column: 0, top: 400.0));
    });
  });

  group('WaterfallColumns', () {
    test('equal-height cards fill the columns left to right in order', () {
      final columns = _columns3();
      final placed = [
        for (var i = 0; i < 4; i++) columns.place(span: 1, height: 100).column,
      ];

      expect(placed, [0, 1, 2, 0]);
    });

    test('the next card goes under the shortest column', () {
      final columns = _columns3();
      final heights = [300.0, 100.0, 200.0, 50.0, 50.0];
      final placed = [
        for (final height in heights)
          columns.place(span: 1, height: height).column,
      ];

      expect(placed, [0, 1, 2, 1, 1]);
    });

    test('a spanning card sits where it wastes the least space', () {
      final columns = _columns3()
        ..place(span: 1, height: 200)
        ..place(span: 1, height: 200)
        ..place(span: 1, height: 500);

      expect(columns.place(span: 2, height: 100).column, 0);
    });

    test('a spanning card occupies both columns for the next card', () {
      final columns = _columns3()..place(span: 2, height: 100);

      expect(columns.place(span: 1, height: 50), (column: 2, top: 0.0));
      expect(columns.place(span: 1, height: 50), (column: 2, top: 60.0));
    });

    test('the gap is included in top offsets and the total height', () {
      final columns = _columns3()..place(span: 1, height: 100);
      final second = columns.place(span: 1, height: 100);
      columns.place(span: 1, height: 100);
      final below = columns.place(span: 1, height: 40);

      expect([second.top, below.top, columns.height], [0.0, 110.0, 150.0]);
    });

    test('a span wider than the grid occupies every column', () {
      final columns = WaterfallColumns(columnCount: 2, gap: _gap)
        ..place(span: 3, height: 100);

      expect(columns.place(span: 1, height: 10).top, 110.0);
    });

    test('no cards give zero height', () {
      expect(_columns3().height, 0.0);
    });
  });
}
