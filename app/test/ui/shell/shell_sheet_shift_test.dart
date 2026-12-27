import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_occupancy.dart';
import 'package:spendwise/ui/shell/app_shell.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

import '../../support/pump_app.dart';
import '../../support/sheet_routes.dart';
import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';

void main() {
  testWidgets('closing an open detail pane runs its close action', (
    tester,
  ) async {
    var closed = false;
    await _pumpOpenShell(
      tester,
      detail: PaneDetail(
        id: 'account',
        title: 'Account details',
        bodyBuilder: (_) => const Text('Account content'),
        onClose: () => closed = true,
      ),
    );

    expect(find.text('Account content'), findsOneWidget);
    await tester.tap(find.byKey(detailCloseKey));

    expect(closed, isTrue);
  }, timeout: uiTestTimeout);

  const platformLabels = {
    TargetPlatform.iOS: 'iOS',
    TargetPlatform.macOS: 'macOS',
  };
  for (final MapEntry(key: platform, value: label) in platformLabels.entries) {
    testWidgets(
      'retains page and detail State through $label nested sheets',
      (tester) => _verifyRetainedSlots(tester, platform),
      timeout: uiTestTimeout,
    );
    testWidgets(
      'derives $label fallback and re-shift from current detail',
      (tester) => _verifyCurrentDetail(tester, platform),
      timeout: uiTestTimeout,
    );
    testWidgets(
      'a $label foreground page keeps its sheet presentation',
      (tester) => _verifyForeground(tester, platform),
      timeout: uiTestTimeout,
    );
  }
  testWidgets('shell teardown clears installed sheets and the shell route', (
    tester,
  ) async {
    final harness = await _pumpPane(tester, TargetPlatform.macOS);
    final sheet = harness.push();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await sheet.completed.timeout(sheetCompletionTimeout);
    await tester.pump();
    expect(harness.occupancy.hasSheets, isFalse);
  }, timeout: uiTestTimeout);
  testWidgets(
    'phone-open resizing retains sheet draft and mounted detail State',
    _verifyResizing,
    timeout: uiTestTimeout,
  );
}

Future<void> _pumpOpenShell(
  WidgetTester tester, {
  required PaneDetail detail,
}) async {
  final container = ProviderContainer(
    overrides: [layoutModeProvider.overrideWithValue(LayoutMode.open)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: _shellHome(detail)),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _shellHome(PaneDetail detail) => AppShell(
  bodies: {
    ShellDestination.overview: (_) => PaneHost(
      detail: detail,
      pageBuilder: (_, _) => const SizedBox.shrink(),
    ),
  },
);

const ValueKey<String> _pageKey = ValueKey('page-probe');
const ValueKey<String> _sheetKey = ValueKey('sheet-probe');
const ValueKey<String> _nestedKey = ValueKey('nested-probe');
const _openSize = Size(1024, 800);
const _phoneSize = Size(400, 800);
const _shortSize = Size(1024, 400);

class _StateProbe extends StatefulWidget {
  const new({required this.label, super.key});

  final String label;

  @override
  State<_StateProbe> createState() => _StateProbeState();
}

class _StateProbeState extends State<_StateProbe> {
  late final controller = TextEditingController(text: widget.label);
  final focus = FocusNode();

  @override
  void dispose() {
    controller.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TextField(controller: controller, focusNode: focus);
}

class _PaneHarness {
  final selection = ValueNotifier<String?>('first');
  late BuildContext context;
  late ProviderContainer container;

  SheetOccupancy get occupancy => container.read(sheetOccupancyProvider);

  Widget buildHost(BuildContext context) {
    this.context = context;
    return ValueListenableBuilder<String?>(
      valueListenable: selection,
      builder: (_, id, _) {
        final detail = id == null ? null : _probeDetail(id);
        return PaneHost(detail: detail, pageBuilder: _probePage);
      },
    );
  }

  AppSheetRoute<void> push({Key key = _sheetKey}) => pushTestSheet(
    context,
    builder: (_) => AppSheet(
      header: const Text('Draft'),
      body: _StateProbe(key: key, label: 'draft'),
    ),
  );
}

Widget _probePage(BuildContext context, PagePresentation presentation) =>
    const _StateProbe(key: _pageKey, label: 'page');

PaneDetail _probeDetail(String id) => PaneDetail(
  id: id,
  title: id,
  bodyBuilder: (_) => _StateProbe(key: ValueKey('detail-$id'), label: id),
);

Future<_PaneHarness> _pumpPane(
  WidgetTester tester,
  TargetPlatform platform,
) async {
  useWindow(tester, _openSize);
  final container = ProviderContainer(
    overrides: [
      platformInfoProvider.overrideWithValue(
        PlatformInfo(isWeb: false, targetPlatform: platform),
      ),
    ],
  );
  addTearDown(container.dispose);
  final harness = _PaneHarness()..container = container;
  addTearDown(harness.selection.dispose);
  final bodies = {ShellDestination.overview: harness.buildHost};
  await pumpShellApp(tester, container, bodies: bodies);
  return harness;
}

_StateProbeState _probe(WidgetTester tester, Key key) =>
    tester.state<_StateProbeState>(find.byKey(key, skipOffstage: false));

Future<void> _verifyRetainedSlots(
  WidgetTester tester,
  TargetPlatform platform,
) async {
  final harness = await _pumpPane(tester, platform);
  final page = _probe(tester, _pageKey);
  final detail = _probe(tester, const ValueKey('detail-first'));
  final sheet = harness.push();
  await tester.pumpAndSettle();
  final draft = _probe(tester, _sheetKey);
  draft.controller.text = 'kept draft';
  expect(sheet.dimsBackground, isFalse);
  expect(_probe(tester, _pageKey), same(page));
  expect(_probe(tester, const ValueKey('detail-first')), same(detail));
  expect(find.byKey(_pageKey), findsNothing);
  expect(find.byKey(const ValueKey('detail-first')), findsOneWidget);
  expect(page.focus.canRequestFocus, isFalse);
  final nested = harness.push(key: _nestedKey);
  await tester.pumpAndSettle();
  expect(nested.dimsBackground, isFalse);
  await closeTestSheet(tester, nested);
  expect(harness.occupancy.hasSheets, isTrue);
  expect(find.byKey(_pageKey), findsNothing);
  expect(_probe(tester, _sheetKey), same(draft));
  expect(draft.controller.text, 'kept draft');
  await closeTestSheet(tester, sheet);
  expect(find.byKey(_pageKey), findsOneWidget);
  expect(page.focus.canRequestFocus, isTrue);
  expect(_probe(tester, _pageKey), same(page));
  expect(_probe(tester, const ValueKey('detail-first')), same(detail));
}

Future<void> _verifyCurrentDetail(
  WidgetTester tester,
  TargetPlatform platform,
) async {
  final harness = await _pumpPane(tester, platform);
  final initial = _probe(tester, const ValueKey('detail-first'));
  final sheet = harness.push();
  await tester.pumpAndSettle();
  final draft = _probe(tester, _sheetKey);
  draft.controller.text = 'retained';
  harness.selection.value = null;
  await tester.pumpAndSettle();
  expect(initial.mounted, isFalse);
  expect(find.byKey(_pageKey), findsOneWidget);
  expect(sheet.dimsBackground, isFalse);
  harness.selection.value = 'first';
  await tester.pumpAndSettle();
  expect(find.byKey(_pageKey), findsNothing);
  harness.selection.value = 'second';
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('detail-first')), findsNothing);
  expect(find.byKey(const ValueKey('detail-second')), findsOneWidget);
  expect(_probe(tester, _sheetKey), same(draft));
  expect(draft.controller.text, 'retained');
  await closeTestSheet(tester, sheet);
  expect(find.byKey(_pageKey), findsOneWidget);
  expect(find.byKey(const ValueKey('detail-second')), findsOneWidget);
}

Future<void> _verifyResizing(WidgetTester tester) async {
  final harness = await _pumpPane(tester, TargetPlatform.iOS);
  final sheet = harness.push();
  await tester.pumpAndSettle();
  final draft = _probe(tester, _sheetKey);
  final detail = _probe(tester, const ValueKey('detail-first'));
  addTearDown(tester.view.resetPhysicalSize);
  for (final size in [_phoneSize, _openSize, _shortSize, _openSize]) {
    tester.view.physicalSize = size;
    await tester.pumpAndSettle();
    final open = size == _openSize;
    expect(sheet.dimsBackground, !open);
    expect(_probe(tester, _sheetKey), same(draft));
    expect(_probe(tester, const ValueKey('detail-first')), same(detail));
  }
  await closeTestSheet(tester, sheet);
}

Future<void> _verifyForeground(
  WidgetTester tester,
  TargetPlatform platform,
) async {
  final harness = await _pumpPane(tester, platform);
  final navigator = Navigator.of(harness.context, rootNavigator: true);
  final foreground = MaterialPageRoute<void>(
    builder: (_) => const Scaffold(body: Text('foreground')),
  );
  navigator.push(foreground);
  await tester.pumpAndSettle();
  final sheet = harness.push();
  await tester.pumpAndSettle();
  expect(sheet.nearestNonSheetPredecessor, same(foreground));
  final shellRoute = ModalRoute.of(
    tester.element(find.byType(AppShell, skipOffstage: false)),
  );
  expect(harness.occupancy.isCovered(shellRoute), isFalse);
  expect(sheet.dimsBackground, isFalse);
  await closeTestSheet(tester, sheet);
  expect(find.text('foreground'), findsOneWidget);
  navigator.pop();
  await tester.pumpAndSettle();
  await foreground.completed.timeout(sheetCompletionTimeout);
}
