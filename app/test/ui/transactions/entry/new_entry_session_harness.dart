import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/app_settings_providers.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/shell/app_shell.dart';
import 'package:spendwise/ui/shell/shell_binding.dart';
import 'package:spendwise/ui/shell/shell_pane_host.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/transactions/entry/entry_form.dart';
import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/entry/new_entry_presenter.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_entry_coordinator.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

import '../../../support/add_sheet_dismiss.dart';

const phoneSize = Size(400, 800);
const openSize = Size(960, 720);
const checkingId = 'a0000000-0000-0000-0000-000000000001';
const coffeeId = 'c0000000-0000-0000-0000-000000000001';
const probeLabel = 'overview probe';
const halfTransition = Duration(milliseconds: 100);

class RouteRecorder extends NavigatorObserver {
  final routes = <Route<dynamic>>[];
  int removals = 0;
  int sheetPushes = 0;

  final pickerRoutes = <Route<dynamic>>[];

  List<AppSheetRoute<dynamic>> get sheets => routes
      .whereType<AppSheetRoute<dynamic>>()
      .where((route) => !pickerRoutes.contains(route))
      .toList();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route);
    if (route is! AppSheetRoute) return;
    if (previousRoute is AppSheetRoute) return pickerRoutes.add(route);
    sheetPushes++;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    removals++;
    routes.remove(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    removals++;
    routes.remove(route);
  }
}

class EntryFaults {
  bool failInit = false;
  Completer<void>? initGate;
  bool swallowScans = false;
  final scans = <ReceiptScanSource>[];
  final crops = <Uint8List>[];
}

class CountingForm extends EntryFormNotifier {
  new(this.faults) : super(null);

  final EntryFaults faults;

  @override
  Future<EntryFormViewState> build() async {
    final built = super.build();
    final gate = faults.initGate;
    if (gate != null) await gate.future;
    if (faults.failInit) throw StateError('deliberate init failure');
    final viewState = await built;
    return viewState;
  }

  @override
  void requestScan(ReceiptScanSource source, {Uint8List? preCapturedBytes}) {
    faults.scans.add(source);
    if (faults.swallowScans) return;
    super.requestScan(source, preCapturedBytes: preCapturedBytes);
  }

  @override
  void applyCroppedDocument(Uint8List bytes) => faults.crops.add(bytes);
}

class HookedLedger extends Ledger {
  new({super.state});

  VoidCallback? onNextRead;

  @override
  LedgerView get state {
    final hook = onNextRead;
    onNextRead = null;
    hook?.call();
    return super.state;
  }
}

class Capture extends ConsumerWidget {
  const new({required this.onBuilt, required this.child, super.key});

  final void Function(BuildContext context, WidgetRef ref) onBuilt;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    onBuilt(context, ref);
    return child;
  }
}

final class LifecycleLog extends ProviderObserver {
  final events = <String>[];

  @override
  void didDisposeProvider(ProviderObserverContext context) {
    if (context.provider == receiptEntryCoordinatorProvider(null)) {
      events.add('coordinator-invalidated');
    }
  }
}

class ThrowingNavigator extends Navigator {
  const new({super.key, super.onGenerateRoute, super.observers});

  @override
  NavigatorState createState() => ThrowingNavigatorState();
}

class ThrowingNavigatorState extends NavigatorState {
  Route<dynamic>? attempted;

  @override
  Future<T?> push<T extends Object?>(Route<T> route) {
    attempted = route;
    throw StateError('deliberate presentation failure');
  }
}

class EntryHarness {
  new(this.container, this.recorder, this.ledger, this.faults, this.log);

  final ProviderContainer container;
  final RouteRecorder recorder;
  final HookedLedger ledger;
  final EntryFaults faults;
  final LifecycleLog log;
  final showShell = ValueNotifier<bool>(true);
  late BuildContext context;
  late WidgetRef ref;
  late Future<void> opened;

  CountingForm get form =>
      container.read(entryFormViewModelProvider(null).notifier) as CountingForm;

  Future<void> open() => openNewEntry(context: context, ref: ref);

  Map<String, Object?> get draft {
    final state = container.read(entryFormViewModelProvider(null)).value!;
    return {
      'amount': state.draft.amountText,
      'name': state.draft.nameText,
      'date': state.draft.date,
      'source': state.draft.sourceId,
      'destination': state.draft.destinationId,
      'category': state.draft.categoryId,
      'recurrence': state.draft.recurrence,
      'endDate': state.draft.endDate,
    };
  }
}

HookedLedger buildEntryLedger() {
  final checking = Account(
    id: checkingId,
    name: 'Checking',
    type: AccountType.checking,
  );
  final coffee = TransactionCategory(
    id: coffeeId,
    name: 'Coffee',
    kind: CategoryKind.expense,
    colorHex: '#FF0000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'local_cafe',
  );
  return HookedLedger(
    state: LedgerState(
      moneySources: {checking.id: MoneySource.account(checking)},
      categories: {coffee.id: coffee},
    ),
  );
}

final entryShellBodies = <ShellDestination, WidgetBuilder>{
  ShellDestination.overview: (_) => ShellPaneHost(
    pageBuilder: (_, _) => const Center(child: Text(probeLabel)),
  ),
  ShellDestination.history: (_) => const Center(child: Text('history probe')),
};

Future<Uint8List> solidPng() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 20, 20),
    Paint()..color = const Color(0xFF0000FF),
  );
  final image = await recorder.endRecording().toImage(20, 20);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

Future<EntryHarness> pumpShell(
  WidgetTester tester, {
  Size size = phoneSize,
  TargetPlatform platform = TargetPlatform.iOS,
  bool failPush = false,
  bool scanEnabled = false,
  HookedLedger? entryLedger,
  ThemeData? theme,
}) async {
  addTearDown(tester.view.resetPhysicalSize);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final recorder = RouteRecorder();
  final ledger = entryLedger ?? buildEntryLedger();
  final faults = EntryFaults();
  final log = LifecycleLog();
  final container = ProviderContainer(
    observers: [log],
    overrides: [
      platformInfoProvider.overrideWithValue(
        PlatformInfo(isWeb: false, targetPlatform: platform),
      ),
      ledgerProvider.overrideWithValue(ledger),
      scanStripEnabledProvider.overrideWith((ref) async => scanEnabled),
      entryFormViewModelProvider(null).overrideWith(() => CountingForm(faults)),
    ],
  );
  addTearDown(container.dispose);
  final harness = EntryHarness(container, recorder, ledger, faults, log);
  final shell = Capture(
    onBuilt: (context, ref) {
      harness
        ..context = context
        ..ref = ref;
    },
    child: AppShell(bodies: entryShellBodies),
  );
  final home = ValueListenableBuilder<bool>(
    valueListenable: harness.showShell,
    builder: (_, show, _) => show ? shell : const SizedBox.shrink(),
  );
  Widget appContent(BuildContext context, Widget? child) {
    final root = failPush
        ? ThrowingNavigator(
            observers: [recorder],
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => home),
          )
        : child;
    return buildShellAppContent(context, root);
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme,
        builder: appContent,
        navigatorObservers: [recorder],
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

Future<void> openAdd(WidgetTester tester, EntryHarness harness) async {
  harness.opened = harness.open();
  await tester.pumpAndSettle();
}

VoidCallback addDismiss(WidgetTester tester) {
  final route = ModalRoute.of(tester.element(find.byType(EntryForm)))!;
  return () => route.navigator!.removeRoute(route);
}

Future<void> resize(WidgetTester tester, Size size) async {
  addTearDown(tester.view.resetPhysicalSize);
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
}

void fillEntry(EntryHarness harness) {
  harness.form
    ..setAmount('12.50')
    ..setName('Lunch')
    ..applyPickedSource(checkingId)
    ..applyPickedCategory(coffeeId);
}

Future<void> saveEntry(WidgetTester tester, EntryHarness harness) async {
  fillEntry(harness);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save entry'));
  await tester.pumpAndSettle();
}

Future<void> cancelEntry(WidgetTester tester, EntryHarness harness) async {
  await dismissAddSheet(tester);
  await tester.pumpAndSettle();
}
