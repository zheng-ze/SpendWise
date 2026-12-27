import 'dart:async';
import 'dart:typed_data';

import 'package:domain/domain.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/analysis_runtime.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/inputs/number_pad.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/pickers/date_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/two_column_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_step.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_presenter.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_entry_coordinator.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';
import 'package:spendwise/ui/transactions/transactions_flow.dart';

import '../../../support/add_sheet_dismiss.dart';
import '../../../support/image_picker_channel.dart';
import '../../../support/layout_scope_builder.dart';
import '../../../support/ledger_overrides.dart';
import '../../../support/phone_shell.dart';
import '../../../support/pump_until.dart';
import '../../../support/step_recorder.dart';
import '../../../support/ui_test_timeout.dart';
import '../stub_trends_route.dart';

const _mlKitChannel = MethodChannel('spendwise/android_text_recognizer');
const _cameraDenied = 'camera_access_denied';
const _documentScannerChannel = MethodChannel('spendwise/document_scanner');

class _PresenterHost extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Column(
      children: [
        TextButton(
          onPressed: () => unawaited(openNewEntry(context: context, ref: ref)),
          child: const Text('Open Add'),
        ),
        const Expanded(
          child: TransactionsFlow(trendsRouteBuilder: stubTrendsRoute),
        ),
      ],
    ),
  );
}

class _RecurrenceCountingForm extends EntryFormNotifier {
  new() : super(null);

  int recurrenceRequests = 0;

  @override
  void requestPickRecurrence() {
    recurrenceRequests++;
    super.requestPickRecurrence();
  }
}

List<Override> _recurrenceOverrides(Ledger ledger) => [
  ...ledgerOverrides(ledger),
  ...analysisBindings(),
  scanStripEnabledProvider.overrideWithValue(false),
  entryFormViewModelProvider(null).overrideWith(_RecurrenceCountingForm.new),
];

class _StashedHost {
  late WidgetRef ref;
  late BuildContext context;
}

Future<_StashedHost> _pumpStashedHost(
  WidgetTester tester, {
  required List<Override> overrides,
  required Widget child,
}) async {
  final host = _StashedHost();
  final consumer = Consumer(
    builder: (context, ref, _) {
      host
        ..context = context
        ..ref = ref;
      return child;
    },
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: phoneShell(consumer)),
    ),
  );
  await tester.pumpAndSettle();
  return host;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final checking = Account(
    id: 'a0000000-0000-0000-0000-000000000001',
    name: 'Checking',
    type: AccountType.checking,
  );
  final coffee = TransactionCategory(
    id: 'c0000000-0000-0000-0000-000000000001',
    name: 'Coffee',
    kind: CategoryKind.expense,
    colorHex: '#FF0000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'local_cafe',
  );

  Ledger buildLedger({Map<String, Entry> entries = const {}}) {
    return Ledger(
      state: LedgerState(
        moneySources: {checking.id: MoneySource.account(checking)},
        categories: {coffee.id: coffee},
        entries: entries,
      ),
    );
  }

  void registerSheetTearDown(WidgetTester tester) {
    addTearDown(() async {
      final sheets = find.byType(AppSheet, skipOffstage: false);
      while (sheets.evaluate().isNotEmpty) {
        Navigator.of(tester.element(sheets.last), rootNavigator: true).pop();
        await tester.pumpAndSettle();
      }
    });
  }

  Future<void> pumpFlow(
    WidgetTester tester, {
    required Ledger ledger,
    LayoutMode? mode,
    bool scanStripEnabled = true,
  }) async {
    registerSheetTearDown(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...ledgerOverrides(ledger),
          ...analysisBindings(),
          scanStripEnabledProvider.overrideWithValue(scanStripEnabled),
          if (mode != null) layoutModeProvider.overrideWithValue(mode),
        ],
        child: MaterialApp(
          builder: mode == null ? null : layoutScopeBuilder(mode),
          home: phoneShell(const _PresenterHost()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final addFormFields = find.descendant(
    of: find.byType(AppSheet),
    matching: find.byType(TextField),
  );

  Future<void> openAdd(WidgetTester tester) async {
    await tester.tap(find.text('Open Add'));
    await tester.pumpAndSettle();
  }

  Future<void> closeAdd(WidgetTester tester) async {
    await dismissAddSheet(tester);
    await tester.pumpAndSettle();
  }

  Future<void> revealRow(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> pickCoffee(WidgetTester tester) async {
    await revealRow(tester, 'Category');
    await tester.tap(find.text('Category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coffee'));
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.text('Add entry')));

  Future<void> popTopSheet(WidgetTester tester, Type content) async {
    await Navigator.of(tester.element(find.byType(content))).maybePop();
    await tester.pumpAndSettle();
  }

  Future<void> saveOneEntry(WidgetTester tester, Ledger ledger) async {
    await openAdd(tester);
    await tester.enterText(addFormFields.at(0), '12.50');
    await tester.enterText(addFormFields.at(1), 'New expense');
    await tester.pumpAndSettle();
    await revealRow(tester, 'Account');
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checking'));
    await tester.pumpAndSettle();
    await pickCoffee(tester);
    await tester.tap(find.text('Save entry'));
    await tester.pumpAndSettle();
    expect(ledger.state.entries.length, 1);
  }

  testWidgets('reopening after save starts with a fresh form', (tester) async {
    final ledger = buildLedger();
    await pumpFlow(tester, ledger: ledger);
    await saveOneEntry(tester, ledger);

    await openAdd(tester);
    final state = containerOf(tester)
        .read(entryFormViewModelProvider(null))
        .value!;
    expect(state.dismissed, isFalse);
    expect(state.draft.amountText, isEmpty);
    expect(state.draft.nameText, isEmpty);
    expect(state.draft.sourceId, isNull);

    await closeAdd(tester);
  }, timeout: uiTestTimeout);

  testWidgets('reopening after cancel starts with a fresh form', (
    tester,
  ) async {
    await pumpFlow(tester, ledger: buildLedger());
    await openAdd(tester);
    await tester.enterText(addFormFields.at(1), 'Draft name');
    await tester.pumpAndSettle();
    await closeAdd(tester);

    await openAdd(tester);
    final state = containerOf(tester)
        .read(entryFormViewModelProvider(null))
        .value!;
    expect(state.draft.nameText, isEmpty);

    await closeAdd(tester);
  }, timeout: uiTestTimeout);

  testWidgets('phone input surface keeps the Add form alive', (tester) async {
    await pumpFlow(
      tester,
      ledger: buildLedger(),
      mode: LayoutMode.phone,
      scanStripEnabled: false,
    );
    await openAdd(tester);
    containerOf(tester)
        .read(entryFormViewModelProvider(null).notifier)
        .setName('Draft entry');
    tester.widget<TextField>(addFormFields.first).focusNode!.requestFocus();
    await tester.pumpAndSettle();

    final state = containerOf(tester)
        .read(entryFormViewModelProvider(null))
        .value!;
    expect(find.byType(NumberPad), findsOneWidget);
    expect(find.byType(AppSheet, skipOffstage: false), findsOneWidget);
    expect(state.draft.nameText, 'Draft entry');

    await closeAdd(tester);
  }, timeout: uiTestTimeout);

  testWidgets('open input surface keeps the Add form alive', (tester) async {
    await pumpFlow(
      tester,
      ledger: buildLedger(),
      mode: LayoutMode.open,
      scanStripEnabled: false,
    );
    await openAdd(tester);
    containerOf(tester)
        .read(entryFormViewModelProvider(null).notifier)
        .setName('Draft entry');
    tester.widget<TextField>(addFormFields.first).focusNode!.requestFocus();
    await tester.pumpAndSettle();

    final state = containerOf(tester)
        .read(entryFormViewModelProvider(null))
        .value!;
    expect(find.byType(NumberPad), findsOneWidget);
    expect(find.byType(AppSheet, skipOffstage: false), findsOneWidget);
    final sheet = tester.element(find.byType(AppSheet));
    expect(
      AppSheetAlertSlot.maybeOf(sheet)?.presentation,
      AppSheetPresentation.open,
    );
    expect(state.draft.nameText, 'Draft entry');

    await closeAdd(tester);
  }, timeout: uiTestTimeout);

  testWidgets('duplicate requests open a single sheet', (tester) async {
    registerSheetTearDown(tester);
    final host = await _pumpStashedHost(
      tester,
      overrides: [
        ...ledgerOverrides(buildLedger()),
        ...analysisBindings(),
        scanStripEnabledProvider.overrideWithValue(true),
      ],
      child: const TransactionsFlow(trendsRouteBuilder: stubTrendsRoute),
    );
    final stashedContext = host.context;
    final stashedRef = host.ref;

    final firstOpen = openNewEntry(context: stashedContext, ref: stashedRef);
    final duplicateOpen = openNewEntry(
      context: stashedContext,
      ref: stashedRef,
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSheet, skipOffstage: false), findsOneWidget);
    await duplicateOpen;

    final form = containerOf(tester)
        .read(entryFormViewModelProvider(null).notifier);
    for (var i = 0; i < 2; i++) {
      form.requestPickSource();
      await tester.pumpAndSettle();
      expect(find.byType(PickerGroupBody, skipOffstage: false), findsOneWidget);
      await popTopSheet(tester, PickerGroupBody);
      expect(find.byType(PickerGroupBody, skipOffstage: false), findsNothing);
    }

    await closeAdd(tester);
    await firstOpen;
    expect(find.text('Add entry'), findsNothing);

    final reopened = openNewEntry(context: stashedContext, ref: stashedRef);
    await tester.pumpAndSettle();
    expect(find.byType(AppSheet, skipOffstage: false), findsOneWidget);

    await closeAdd(tester);
    await reopened;
  }, timeout: uiTestTimeout);

  Future<_RecurrenceCountingForm> openWithPickRecurrence(
    WidgetTester tester, {
    required bool pickRecurrence,
  }) async {
    registerSheetTearDown(tester);
    final host = await _pumpStashedHost(
      tester,
      overrides: _recurrenceOverrides(buildLedger()),
      child: const SizedBox.shrink(),
    );
    unawaited(
      openNewEntry(
        context: host.context,
        ref: host.ref,
        pickRecurrence: pickRecurrence,
      ),
    );
    await tester.pumpAndSettle();
    return containerOf(tester).read(entryFormViewModelProvider(null).notifier)
        as _RecurrenceCountingForm;
  }

  testWidgets('pickRecurrence requests the Repeat picker once with no '
      'frequency chosen', (tester) async {
    final form = await openWithPickRecurrence(tester, pickRecurrence: true);

    final state = containerOf(tester)
        .read(entryFormViewModelProvider(null))
        .value!;
    expect(form.recurrenceRequests, 1);
    expect(state.draft.recurrence, isNull);
    expect(find.byType(AppSheet, skipOffstage: false), findsNWidgets(2));
  }, timeout: uiTestTimeout);

  testWidgets('a step emitted before the first mounted frame opens its picker '
      'once after that frame', (tester) async {
    registerSheetTearDown(tester);
    final host = await _pumpStashedHost(
      tester,
      overrides: _recurrenceOverrides(buildLedger()),
      child: const SizedBox.shrink(),
    );
    unawaited(
      openNewEntry(context: host.context, ref: host.ref, pickRecurrence: true),
    );
    final container = ProviderScope.containerOf(host.context);
    final form = container.read(
      entryFormViewModelProvider(null).notifier,
    ) as _RecurrenceCountingForm;
    final steps = StepRecorder(form);
    await tester.idle();

    expect(steps.steps.whereType<PickRecurrenceRequested>(), hasLength(1));
    expect(find.byType(AppSheet, skipOffstage: false), findsNothing);

    await tester.pumpAndSettle();

    expect(form.recurrenceRequests, 1);
    expect(find.byType(AppSheet, skipOffstage: false), findsNWidgets(2));
  }, timeout: uiTestTimeout);

  testWidgets('opening without pickRecurrence never requests the picker', (
    tester,
  ) async {
    final form = await openWithPickRecurrence(tester, pickRecurrence: false);

    expect(form.recurrenceRequests, 0);
    expect(find.byType(AppSheet, skipOffstage: false), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('pickRecurrence while Add is open requests nothing', (
    tester,
  ) async {
    registerSheetTearDown(tester);
    final host = await _pumpStashedHost(
      tester,
      overrides: _recurrenceOverrides(buildLedger()),
      child: const SizedBox.shrink(),
    );
    unawaited(openNewEntry(context: host.context, ref: host.ref));
    await tester.pumpAndSettle();

    unawaited(
      openNewEntry(context: host.context, ref: host.ref, pickRecurrence: true),
    );
    await tester.pumpAndSettle();

    final form = containerOf(tester).read(
      entryFormViewModelProvider(null).notifier,
    ) as _RecurrenceCountingForm;
    expect(form.recurrenceRequests, 0);
    expect(find.byType(AppSheet, skipOffstage: false), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('a step emitted after close pushes nothing', (tester) async {
    await pumpFlow(tester, ledger: buildLedger());
    await openAdd(tester);
    await closeAdd(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TransactionsFlow)),
    );
    container.read(entryFormViewModelProvider(null).notifier).requestPickDate();
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerSheet), findsNothing);
    expect(tester.takeException(), isNull);
  }, timeout: uiTestTimeout);

  testWidgets('reopening resets a finished receipt session', (tester) async {
    mockImagePickerResult(errorCode: _cameraDenied);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_mlKitChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_documentScannerChannel, null);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_documentScannerChannel, (call) async {
          if (call.method == 'isAvailable') return false;
          return null;
        });

    await pumpFlow(
      tester,
      ledger: buildLedger(),
      mode: LayoutMode.phone,
      scanStripEnabled: false,
    );
    await openAdd(tester);
    final container = containerOf(tester);
    ReceiptScanStop? stopAfterScan;
    container.listen(receiptEntryCoordinatorProvider(null), (_, next) {
      stopAfterScan = next.scanStop ?? stopAfterScan;
    });
    await tester.runAsync(() async {
      container
          .read(entryFormViewModelProvider(null).notifier)
          .requestScan(ReceiptScanSource.camera);
      bool scanning() =>
          container.read(receiptEntryCoordinatorProvider(null)).scanning;
      await pumpUntil(scanning, reason: 'the scan did not start');
      await pumpUntil(() => !scanning(), reason: 'the scan did not finish');
    });
    expect(stopAfterScan, ReceiptScanStop.permissionDenied);
    await closeAdd(tester);

    await openAdd(tester);
    final fresh = containerOf(tester)
        .read(receiptEntryCoordinatorProvider(null));
    expect(fresh.scanning, isFalse);
    expect(fresh.scanStop, isNull);

    await closeAdd(tester);
  }, timeout: uiTestTimeout);

  test(
    'a stale scan finishing after a newer scan starts writes nothing',
    () async {
      final gates = <Completer<void>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('spendwise/android_text_recognizer'),
            (call) async {
              final gate = Completer<void>();
              gates.add(gate);
              await gate.future;
              return [
                _line('Coffee Shop'),
                _line(r'Total $12.50'),
                _line('01/15/2026'),
              ];
            },
          );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('spendwise/android_text_recognizer'),
              null,
            );
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(receiptEntryCoordinatorProvider(null), (_, _) {});
      ReceiptOrchestrationState read() =>
          container.read(receiptEntryCoordinatorProvider(null));
      final draft = <String, Object?>{
        'name': 'fresh',
        'amount': '',
        'date': null,
      };

      Future<void> scan() async {
        final expected = gates.length + 1;
        unawaited(
          container
              .read(receiptEntryCoordinatorProvider(null).notifier)
              .requestScan(
                ReceiptScanSource.camera,
                preCapturedBytes: Uint8List(0),
                onPrefill: ({required date, name, amount}) {
                  draft['name'] = name;
                  draft['amount'] = amount;
                  draft['date'] = date;
                },
              ),
        );
        await pumpUntil(
          () => gates.length >= expected,
          reason: 'the recognizer was not called',
        );
        expect(gates, hasLength(expected));
      }

      await scan();
      container.invalidate(receiptEntryCoordinatorProvider(null));
      await scan();
      expect(read().scanning, isTrue);

      gates[0].complete();
      await pumpEventQueue();
      expect(read().scanning, isTrue);
      expect(draft, {'name': 'fresh', 'amount': '', 'date': null});

      gates[1].complete();
      await pumpUntil(
        () => !read().scanning,
        reason: 'the newer scan did not finish',
      );
      expect(read().scanning, isFalse);
      expect(draft['name'], 'Coffee Shop');
      expect(draft['amount'], Decimal.parse('12.50'));
      expect(draft['date'], isA<DateTime>());
    },
  );
}

Map<String, dynamic> _line(String text) => {
  'text': text,
  'left': 0.0,
  'top': 0.0,
  'right': 100.0,
  'bottom': 100.0,
  'confidence': 0.9,
};
