import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/transactions/entry/edit_entry_host.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_chrome.dart';

import '../../../support/edit_entry_harness.dart';
import '../../../support/pump_app.dart';
import '../../../support/ui_test_timeout.dart';

const _loadError = "Couldn't load the entry form";

class _LedgerHolder extends Notifier<Ledger?> {
  @override
  Ledger? build() => null;

  Ledger? get ledger => state;

  set ledger(Ledger? value) => state = value;
}

final _ledgerHolder = NotifierProvider<_LedgerHolder, Ledger?>(
  _LedgerHolder.new,
);

const ValueKey<String> _supersededKey = ValueKey('superseded-host');
const ValueKey<String> _ownerKey = ValueKey('owner-host');
const ValueKey<String> _supersededSlotKey = ValueKey('superseded-slot');
const ValueKey<String> _ownerSlotKey = ValueKey('owner-slot');

class _TwoHosts extends StatelessWidget {
  const new({required this.entryId, required this.showSuperseded});

  final String entryId;
  final ValueListenable<bool> showSuperseded;

  @override
  Widget build(BuildContext context) {
    final superseded = EditEntryHost(
      key: _supersededKey,
      entryId: entryId,
      frame: EntryFormFrame.pane,
      onDismiss: () {},
    );
    final owner = EditEntryHost(
      key: _ownerKey,
      entryId: entryId,
      frame: EntryFormFrame.pane,
      onDismiss: () {},
    );
    final supersededSlot = Expanded(key: _supersededSlotKey, child: superseded);
    final ownerSlot = Expanded(key: _ownerSlotKey, child: owner);
    final column = ValueListenableBuilder<bool>(
      valueListenable: showSuperseded,
      builder: (_, show, _) =>
          Column(children: [if (show) supersededSlot, ownerSlot]),
    );
    return Material(child: column);
  }
}

void main() {
  testWidgets('a failed load shows Retry, and Retry with the ledger restored '
      'shows the form', (tester) async {
    final entry = editableEntry();
    final ledger = editLedger([entry]);
    await pumpApp(
      tester,
      Material(
        child: EditEntryHost(
          entryId: entry.id,
          frame: EntryFormFrame.pane,
          onDismiss: () {},
        ),
      ),
      overrides: [
        ledgerProvider.overrideWith((ref) => ref.watch(_ledgerHolder)),
      ],
      settle: false,
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text(_loadError), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditEntryHost)),
    );
    container.read(_ledgerHolder.notifier).ledger = ledger;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(_loadError), findsNothing);
    expect(find.text('Update entry'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('only the host that owns the entry dispatches a Step', (
    tester,
  ) async {
    final entry = editableEntry();
    final ledger = editLedger([entry]);
    final showSuperseded = ValueNotifier(true);
    addTearDown(showSuperseded.dispose);
    await pumpApp(
      tester,
      _TwoHosts(entryId: entry.id, showSuperseded: showSuperseded),
      ledger: ledger,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(_ownerKey)),
    );
    final provider = entryFormViewModelProvider(entry.id);

    container.read(provider.notifier).requestPickCategory();
    await tester.pumpAndSettle();
    showSuperseded.value = false;
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet), findsOneWidget);
    await tester.tap(find.text('Coffee'));
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet), findsNothing);
    expect(container.read(provider).value!.draft.categoryId, editCoffee.id);
  }, timeout: uiTestTimeout);

  Future<ProviderContainer> pumpHost(
    WidgetTester tester, {
    required Entry entry,
    required Ledger ledger,
    required VoidCallback onDismiss,
  }) async {
    final host = EditEntryHost(
      entryId: entry.id,
      frame: EntryFormFrame.pane,
      onDismiss: onDismiss,
    );
    await pumpApp(tester, Material(child: host), ledger: ledger);
    return ProviderScope.containerOf(
      tester.element(find.byType(EditEntryHost)),
    );
  }

  final exits = <String, Future<void> Function(EntryFormNotifier, Ledger)>{
    'a save': (form, _) => form.save(),
    'a delete': (form, _) => form.delete(),
  };
  for (final MapEntry(key: name, value: leave) in exits.entries) {
    testWidgets('$name dismisses the host exactly once', (tester) async {
      final entry = editableEntry();
      final ledger = editLedger([entry]);
      var dismissals = 0;
      final container = await pumpHost(
        tester,
        entry: entry,
        ledger: ledger,
        onDismiss: () => dismissals++,
      );
      final provider = entryFormViewModelProvider(entry.id);

      await leave(container.read(provider.notifier), ledger);
      await tester.pumpAndSettle();

      expect(dismissals, 1);
    }, timeout: uiTestTimeout);
  }

  testWidgets('an entry removed elsewhere dismisses the host once', (
    tester,
  ) async {
    final entry = editableEntry();
    final ledger = editLedger([entry]);
    var dismissals = 0;
    final container = await pumpHost(
      tester,
      entry: entry,
      ledger: ledger,
      onDismiss: () => dismissals++,
    );

    ledger.commands.archiveEntry(entry.id);
    container.invalidate(entryFormViewModelProvider(entry.id));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(dismissals, 1);
  }, timeout: uiTestTimeout);

  testWidgets('a system entry offers no transfer', (tester) async {
    final semantics = tester.ensureSemantics();
    final opening = Entry(
      date: DateTime.utc(2026),
      amount: Decimal.fromInt(250),
      name: 'Opening balance',
      sourceID: editChecking.id,
      includeInAnalysis: false,
      systemKind: SystemEntryKind.openingBalance,
    );
    await pumpHost(
      tester,
      entry: opening,
      ledger: editLedger([opening]),
      onDismiss: () {},
    );

    expect(
      tester.getSemantics(find.text('Transfer')),
      isSemantics(isEnabled: false),
    );
    expect(
      tester.getSemantics(find.text('Income')),
      isSemantics(isEnabled: true),
    );
    semantics.dispose();
  }, timeout: uiTestTimeout);
}
