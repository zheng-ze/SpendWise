import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_presenter.dart';

import '../../../support/ui_test_timeout.dart';
import 'new_entry_session_harness.dart';

void main() {
  testWidgets('a framework failure is reported and ends the session', (
    tester,
  ) async {
    final harness = await pumpEntryHost(tester);
    var completed = false;

    final opened = openNewEntry(
      context: tester.element(find.byType(MaterialApp)),
      ref: harness.ref,
    ).whenComplete(() => completed = true);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isA<FlutterError>());
    expect(completed, isTrue);
    await opened;
  }, timeout: uiTestTimeout);

  testWidgets('any other error escapes the presenter', (tester) async {
    final harness = await pumpEntryHost(tester, failPush: true);

    final escaped = <Object>[];

    runZonedGuarded(
      () => unawaited(harness.open()),
      (error, _) => escaped.add(error),
    );
    await tester.pumpAndSettle();

    expect(escaped, [isA<StateError>()]);
  }, timeout: uiTestTimeout);
}
