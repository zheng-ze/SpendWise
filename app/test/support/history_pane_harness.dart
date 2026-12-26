import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/transactions/daily_list/transaction_cell.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';

import 'edit_entry_harness.dart';
import 'ledger_overrides.dart';
import 'select_destination.dart';
import 'shell_sheet_harness.dart';

const _rowScrollStep = 300.0;

bool _isRegisterScrollable(Element element) {
  final widget = element.widget;
  if (widget is! Scrollable || widget.axisDirection != AxisDirection.down) {
    return false;
  }
  var inPane = false;
  element.visitAncestorElements((ancestor) {
    inPane = ancestor.widget.key == shellDetailPaneKey;
    return !inPane;
  });
  return !inPane;
}

class HistoryPane {
  new(this.container, this.entries);

  final ProviderContainer container;
  final List<Entry> entries;

  Entry get first => entries.first;
  Entry get second => entries.last;

  Finder get pane => find.byKey(shellDetailPaneKey);

  Finder rowOf(Entry entry) => find.descendant(
    of: find.descendant(
      of: find.byType(TransactionsFlow),
      matching: find.byType(TransactionCell),
    ),
    matching: find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == entry.name,
    ),
  );

  Finder get registerScrollable => find
      .descendant(
        of: find.byType(TransactionsFlow),
        matching: find.byElementPredicate(_isRegisterScrollable),
      )
      .last;

  Finder get row => rowOf(first);

  EntryFormNotifier formOf(Entry entry) =>
      container.read(entryFormViewModelProvider(entry.id).notifier);

  String amountTextOf(Entry entry) => container
      .read(entryFormViewModelProvider(entry.id))
      .value!
      .draft
      .amountText;

  String? categoryIdOf(Entry entry) => container
      .read(entryFormViewModelProvider(entry.id))
      .value!
      .draft
      .categoryId;

  WidgetRef flowRef(WidgetTester tester) =>
      tester.element(find.byType(TransactionsFlow)) as WidgetRef;

  BuildContext flowContext(WidgetTester tester) =>
      tester.element(find.byType(TransactionsFlow));
}

Entry secondEditableEntry() => Entry(
  date: DateTime.utc(2026),
  amount: Decimal.parse('-9'),
  name: 'Lunch out',
  sourceID: editChecking.id,
  categoryID: editGroceries.id,
);

Future<HistoryPane> pumpHistoryPane(
  WidgetTester tester, {
  required Size size,
  required TargetPlatform platform,
  List<Entry>? entries,
}) async {
  useShellWindow(tester, size);
  final seeded = entries ?? [editableEntry(), secondEditableEntry()];
  final container = ProviderContainer(
    overrides: [
      ...ledgerOverrides(editLedger(seeded)),
      ...analysisOverrides(),
      clockProvider.overrideWithValue(() => DateTime.utc(2026, 1, 15)),
      analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
      platformInfoProvider.overrideWithValue(
        PlatformInfo(isWeb: false, targetPlatform: platform),
      ),
    ],
  );
  addTearDown(container.dispose);
  selectDestination(container, ShellDestination.history);
  await pumpShellApp(
    tester,
    container,
    bodies: {ShellDestination.history: (_) => const TransactionsFlow()},
  );
  return HistoryPane(container, seeded);
}

Future<void> revealHistoryRow(
  WidgetTester tester,
  HistoryPane history,
  Entry entry,
) async {
  await tester.scrollUntilVisible(
    history.rowOf(entry),
    _rowScrollStep,
    scrollable: history.registerScrollable,
  );
  await tester.pumpAndSettle();
}

Future<void> tapHistoryRow(
  WidgetTester tester,
  HistoryPane history,
  Entry entry,
) async {
  await revealHistoryRow(tester, history, entry);
  await tester.tap(history.rowOf(entry));
  await tester.pumpAndSettle();
}

Future<void> resizeShellWindow(WidgetTester tester, Size size) async {
  addTearDown(tester.view.resetPhysicalSize);
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
}
