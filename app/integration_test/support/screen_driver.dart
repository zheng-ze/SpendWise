import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settle.dart';

const _scrollStep = 200.0;
const _swipeDistance = 600.0;
const _dragTime = Duration(milliseconds: 600);
const _revealAttempts = 10;
const _revealInterval = Duration(milliseconds: 100);

class ScreenDriver {
  new(this._tester);

  final WidgetTester _tester;

  Finder inside(Type? scope, Finder finder) => scope == null
      ? finder
      : find.descendant(of: find.byType(scope), matching: finder);

  Finder shownText(String text, {Type? within}) {
    final shown = find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == text,
    );
    return inside(within, shown);
  }

  Finder keyed(String key, {Type? within}) =>
      inside(within, find.byKey(ValueKey(key)));

  Future<void> waitFor(Finder finder) => _tester.waitFor(finder);

  Future<void> tap(Finder finder) async {
    await _reveal(finder);
    await _tester.tap(finder);
    await _tester.settle();
  }

  Future<void> tapLast(Finder finder) async {
    await _tester.waitFor(finder);
    await tap(finder.last);
  }

  Future<void> tapText(String text, {Type? within}) =>
      tapLast(inside(within, find.text(text)));

  Future<void> tapButton(String label, {Type? within}) =>
      tapLast(inside(within, find.widgetWithText(FilledButton, label)));

  Future<void> tapKey(String key, {Type? within}) =>
      tap(keyed(key, within: within));

  Future<void> confirmDelete() => tapButton('Delete');

  Future<void> back({required Type within}) =>
      tapLast(inside(within, find.byTooltip('Back')));

  Future<void> type(Finder field, String text) async {
    await tap(field);
    await _tester.enterText(field, text);
    await _tester.settle();
  }

  Future<void> typeInto(
    String hint,
    String text, {
    required Type within,
  }) async {
    final fields = inside(within, find.widgetWithText(TextField, hint));
    await waitFor(fields);
    await type(fields.last, text);
  }

  Future<void> scrollTo(
    Finder finder, {
    required Type within,
    Type? list,
  }) async {
    final vertical = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axis == Axis.vertical,
    );
    final lists = inside(within, inside(list, vertical));
    await waitFor(lists);
    if (finder.evaluate().isEmpty) await _scrollToStart(lists.last);
    await _tester.scrollUntilVisible(
      finder,
      _scrollStep,
      scrollable: lists.last,
    );
    await _tester.settle();
  }

  Future<void> _scrollToStart(Finder list) async {
    final position = _tester.state<ScrollableState>(list).position;
    position.jumpTo(position.minScrollExtent);
    await _tester.settle();
  }

  Future<void> scrollToAndTapText(String text, {required Type within}) async {
    await scrollTo(shownText(text, within: within), within: within);
    await tapText(text, within: within);
  }

  Future<void> dragPast(Finder from, Finder to, Offset past) async {
    final start = _tester.getCenter(from);
    final end = _tester.getCenter(to) + past;
    await _tester.timedDragFrom(start, end - start, _dragTime);
    await _tester.settle();
  }

  T widgetOf<T extends Widget>(Finder finder) => _tester.widget<T>(finder);

  Future<void> swipeLeft(Finder row) => _swipe(row, -_swipeDistance);

  Future<void> swipeRight(Finder row) => _swipe(row, _swipeDistance);

  Future<void> _swipe(Finder row, double distance) async {
    await _reveal(row);
    await _tester.drag(row, Offset(distance, 0));
    await _tester.settle();
  }

  Future<void> _reveal(Finder finder) async {
    await _tester.waitFor(finder);
    for (var attempt = 0; attempt < _revealAttempts; attempt++) {
      await _tester.ensureVisible(finder);
      await _tester.settle();
      if (finder.hitTestable().evaluate().isNotEmpty) return;
      await _tester.pump(_revealInterval);
    }
  }
}
