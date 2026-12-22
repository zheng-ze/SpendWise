import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/overview/overview_waterfall_layout.dart';

import '../../support/ui_test_timeout.dart';

const _unit = 10.0;
const _width = 200.0;
const _tapTimeout = Timeout(Duration(seconds: 10));

Widget _waterfall({
  int columnCount = 2,
  double gap = 4,
  double? rowGap,
  int span = 1,
  VoidCallback? onTap,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: _width,
      child: OverviewWaterfall(
        columnCount: columnCount,
        gap: gap,
        rowGap: rowGap,
        children: [
          OverviewWaterfallSlot(
            span: span,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: const SizedBox(height: _unit),
            ),
          ),
        ],
      ),
    ),
  ),
);

RenderOverviewWaterfall _render(WidgetTester tester) => tester
    .renderObject<RenderOverviewWaterfall>(find.byType(OverviewWaterfall));

void main() {
  group('RenderOverviewWaterfall', () {
    testWidgets('a changed gap, row gap or column count schedules layout', (
      tester,
    ) async {
      await tester.pumpWidget(_waterfall());
      final render = _render(tester);

      render.gap = 8;
      expect(render.debugNeedsLayout, isTrue);
      await tester.pumpWidget(_waterfall(gap: 8));
      render.rowGap = 6;
      expect(render.debugNeedsLayout, isTrue);
      await tester.pumpWidget(_waterfall(gap: 8, rowGap: 6));
      render.columnCount = 3;

      expect(render.debugNeedsLayout, isTrue);
    }, timeout: uiTestTimeout);

    testWidgets('setting the same values keeps the layout', (tester) async {
      await tester.pumpWidget(_waterfall(rowGap: 6));
      final render = _render(tester);

      render
        ..columnCount = 2
        ..gap = 4
        ..rowGap = 6;

      expect(render.debugNeedsLayout, isFalse);
    }, timeout: uiTestTimeout);

    testWidgets('a changed slot span relays out the child at the new width', (
      tester,
    ) async {
      await tester.pumpWidget(_waterfall());
      await tester.pumpWidget(_waterfall(span: 2));

      expect(tester.getSize(find.byType(GestureDetector)).width, _width);
    }, timeout: uiTestTimeout);

    testWidgets('a tap reaches a child', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_waterfall(onTap: () => taps++));

      await tester.tap(find.byType(GestureDetector));

      expect(taps, 1);
    }, timeout: _tapTimeout);

    testWidgets('the dry layout matches the real layout', (tester) async {
      await tester.pumpWidget(_waterfall());
      final render = _render(tester);

      final dry = render.getDryLayout(const BoxConstraints(maxWidth: _width));

      expect(dry, render.size);
    }, timeout: uiTestTimeout);

    testWidgets('intrinsic sizes are unsupported', (tester) async {
      await tester.pumpWidget(_waterfall());
      final render = _render(tester);

      expect(() => render.getMinIntrinsicWidth(1), throwsFlutterError);
      expect(() => render.getMaxIntrinsicWidth(1), throwsFlutterError);
      expect(() => render.getMinIntrinsicHeight(1), throwsFlutterError);
      expect(() => render.getMaxIntrinsicHeight(1), throwsFlutterError);
    }, timeout: uiTestTimeout);
  });
}
