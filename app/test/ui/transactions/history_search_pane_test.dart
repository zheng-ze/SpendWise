// Widget test because the guarded behavior is state lifetime across the detail
// pane opening, which a view model test cannot prove. A past defect moved the
// search field's slot when an entry was selected, which rebuilt the field and
// dropped its text and focus.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/transactions/search/history_search_field.dart';
import 'package:spendwise/ui/transactions/search/history_search_results.dart';

import '../../support/history_pane_harness.dart';
import '../../support/ui_test_timeout.dart';

const _openSize = Size(960, 720);
const _typedQuery = 'Lunch';
const _extraText = ' out';

Finder get _input => find.descendant(
  of: find.byType(HistorySearchField),
  matching: find.byType(EditableText),
);

TextEditingController _inputController(WidgetTester tester) =>
    tester.widget<EditableText>(_input).controller;

String _inputText(WidgetTester tester) => _inputController(tester).text;

bool _inputHasFocus(WidgetTester tester) =>
    tester.widget<EditableText>(_input).focusNode.hasFocus;

void main() {
  testWidgets(
    'the search field keeps its text and focus while the pane opens, and Clear restores the list',
    (tester) async {
      final history = await pumpHistoryPane(
        tester,
        size: _openSize,
        platform: TargetPlatform.android,
      );
      await tester.enterText(_input, _typedQuery);
      await tester.pumpAndSettle();
      final controllerBefore = _inputController(tester);
      final result = find.descendant(
        of: find.byType(HistorySearchResults),
        matching: find.text(history.second.name),
      );
      expect(result, findsOneWidget);

      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(history.pane, findsOneWidget);
      expect(_inputText(tester), _typedQuery);
      expect(_inputController(tester), same(controllerBefore));

      await tester.enterText(_input, _typedQuery + _extraText);
      await tester.pumpAndSettle();
      expect(_inputText(tester), _typedQuery + _extraText);
      expect(_inputHasFocus(tester), isTrue);

      await tester.tap(find.byTooltip(HistorySearchField.clearTooltip));
      await tester.pumpAndSettle();

      expect(_inputText(tester), isEmpty);
      await revealHistoryRow(tester, history, history.first);
      expect(history.rowOf(history.first), findsOneWidget);
      await revealHistoryRow(tester, history, history.second);
      expect(history.rowOf(history.second), findsOneWidget);
    },
    timeout: uiTestTimeout,
  );
}
