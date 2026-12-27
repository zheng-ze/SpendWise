import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/settings/overview_widget_kind.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/overview/overview_grid_placement.dart';

const _roomyGridWidth = 1000.0;
const _wideWindowWidth = 1600.0;
const _justBelowDesktopThreshold = 1249.0;
const _desktopThreshold = 1250.0;
const _openThreeColumnMinimumGrid = 680.0;
const _openJustBelowMinimumGrid = 679.0;
const _desktopTwoColumnMinimumGrid = 450.0;
const _desktopJustBelowMinimumGrid = 449.0;

int _columns({
  LayoutMode mode = LayoutMode.open,
  PagePresentation presentation = PagePresentation.fullPage,
  double windowWidth = _wideWindowWidth,
  double gridWidth = _roomyGridWidth,
}) => overviewColumnCount(
  mode: mode,
  presentation: presentation,
  windowWidth: windowWidth,
  gridWidth: gridWidth,
);

void main() {
  group('overviewColumnCount', () {
    test('phone gives one column', () {
      expect(_columns(mode: LayoutMode.phone), 1);
    });

    test('desktop gives two columns below 1250 and three from 1250', () {
      final below = _columns(
        mode: LayoutMode.desktop,
        windowWidth: _justBelowDesktopThreshold,
      );
      final at = _columns(
        mode: LayoutMode.desktop,
        windowWidth: _desktopThreshold,
      );

      expect([below, at], [2, 3]);
    });

    test('open full page gives three columns', () {
      expect(_columns(), 3);
    });

    test('single column presentation gives one column in open and desktop', () {
      final open = _columns(presentation: PagePresentation.singleColumn);
      final desktop = _columns(
        mode: LayoutMode.desktop,
        presentation: PagePresentation.singleColumn,
        windowWidth: _desktopThreshold,
      );

      expect([open, desktop], [1, 1]);
    });

    test('open drops to one column when a column would be under 220', () {
      final atMinimum = _columns(gridWidth: _openThreeColumnMinimumGrid);
      final below = _columns(gridWidth: _openJustBelowMinimumGrid);

      expect([atMinimum, below], [3, 1]);
    });

    test(
      'desktop two columns drop to one when a column would be under 220',
      () {
        final atMinimum = _columns(
          mode: LayoutMode.desktop,
          windowWidth: _justBelowDesktopThreshold,
          gridWidth: _desktopTwoColumnMinimumGrid,
        );
        final below = _columns(
          mode: LayoutMode.desktop,
          windowWidth: _justBelowDesktopThreshold,
          gridWidth: _desktopJustBelowMinimumGrid,
        );

        expect([atMinimum, below], [2, 1]);
      },
    );
  });

  group('overviewColumnSpan', () {
    test('every kind spans one column', () {
      final spans = OverviewWidgetKind.values.map(overviewColumnSpan).toSet();

      expect(spans, {1});
    });
  });
}
