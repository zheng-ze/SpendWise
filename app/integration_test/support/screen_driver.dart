import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settle.dart';

const _scrollStep = 200.0;
const _swipeDistance = 600.0;
const _revealAttempts = 10;
const _revealInterval = Duration(milliseconds: 100);

class ScreenDriver {
  new(this.tester);

  final WidgetTester tester;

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

  Future<void> waitFor(Finder finder) => tester.waitFor(finder);

  Future<void> tap(Finder finder) async {
    await _reveal(finder);
    await tester.tap(finder);
    await tester.settle();
  }

  Future<void> tapLast(Finder finder) async {
    await tester.waitFor(finder);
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
      tap(inside(within, find.byTooltip('Back')).last);

  Future<void> type(Finder field, String text) async {
    await tap(field);
    await tester.enterText(field, text);
    await tester.settle();
  }

  Future<void> typeInto(String hint, String text, {required Type within}) =>
      type(inside(within, find.widgetWithText(TextField, hint)).last, text);

  Future<void> scrollTo(Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      _scrollStep,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.settle();
  }

  Future<void> swipeLeft(Finder row) => _swipe(row, -_swipeDistance);

  Future<void> swipeRight(Finder row) => _swipe(row, _swipeDistance);

  Future<void> _swipe(Finder row, double distance) async {
    await _reveal(row);
    await tester.drag(row, Offset(distance, 0));
    await tester.settle();
  }

  Future<void> _reveal(Finder finder) async {
    await tester.waitFor(finder);
    for (var attempt = 0; attempt < _revealAttempts; attempt++) {
      await tester.ensureVisible(finder);
      await tester.settle();
      if (finder.hitTestable().evaluate().isNotEmpty) return;
      await tester.pump(_revealInterval);
    }
  }
}
