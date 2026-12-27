import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/feedback/confirmation_route.dart';
import 'package:spendwise/ui/common/feedback/delete_confirmation.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/sheet_presentation.dart';
import 'package:spendwise/ui/settings/category/confirm_move_category_to_bin.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_purge_dialog.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_view_model.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

import '../../support/pump_app.dart';
import '../../support/select_destination.dart';
import '../../support/shell_sheet_harness.dart';
import '../../support/ui_test_timeout.dart';

const _openSize = Size(960, 720);
const _phoneSize = Size(400, 800);

class _ProbeSteps extends Notifier<int> with StepEmitter<String> {
  @override
  int build() => 0;
}

final _probeStepsProvider = NotifierProvider<_ProbeSteps, int>(_ProbeSteps.new);

class _ProbeFlow extends FlowBase<String> {
  const new({required this.label});

  final String label;

  @override
  ConsumerState<_ProbeFlow> createState() => _ProbeFlowState();
}

class _ProbeFlowState extends FlowBaseState<String, _ProbeFlow> {
  @override
  StepSource<String> get stepNotifier => _probeStepsProvider.notifier;

  @override
  void handleStepIn(BuildContext context, String step) {}

  @override
  Widget buildRoot(BuildContext context) => Text(widget.label);
}

Map<ShellDestination, WidgetBuilder> _probeBodies() => {
  ShellDestination.overview: (context) =>
      const _ProbeFlow(label: 'overview probe'),
  ShellDestination.history: (context) =>
      const _ProbeFlow(label: 'history probe'),
  ShellDestination.money: (context) => const _ProbeFlow(label: 'money probe'),
  ShellDestination.settings: (context) =>
      const _ProbeFlow(label: 'settings probe'),
};

Future<ProviderContainer> _pumpBoundShell(
  WidgetTester tester, {
  required Size size,
  Map<ShellDestination, WidgetBuilder>? bodies,
}) async {
  useWindow(tester, size);
  final container = ProviderContainer(
    overrides: [
      platformInfoProvider.overrideWith(
        (ref) => const PlatformInfo(
          isWeb: false,
          targetPlatform: TargetPlatform.iOS,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  await pumpShellApp(tester, container, bodies: bodies ?? _probeBodies());
  return container;
}

Widget _confirmationDetail(BuildContext context) => const Text('detail probe');

Future<bool?> _openTestDialog(BuildContext context) {
  return showConfirmation<bool>(
    context,
    builder: (_) => const Dialog(
      child: SizedBox(width: 200, height: 100, child: Text('confirm body')),
    ),
  );
}

class _DeleteConfirmation {
  new(this.context) {
    result = _confirm();
  }

  final BuildContext context;
  late final Future<bool> result;
  bool mutated = false;

  Future<bool> _confirm() async {
    final confirmed = await showDeleteConfirmation(
      context,
      itemName: 'Groceries',
    );
    if (confirmed) mutated = true;
    return confirmed;
  }
}

void main() {
  testWidgets('the dialog lives on the root navigator from any pane', (
    tester,
  ) async {
    final container = await _pumpBoundShell(tester, size: _openSize);
    final overviewContext = tester.element(find.text('overview probe'));
    final nested = Navigator.of(overviewContext);
    final root = Navigator.of(overviewContext, rootNavigator: true);
    expect(nested, isNot(root));

    var future = _openTestDialog(overviewContext);
    await tester.pumpAndSettle();
    expect(Navigator.of(tester.element(find.text('confirm body'))), root);
    root.pop(false);
    await tester.pumpAndSettle();
    expect(await future, isFalse);

    selectDestination(container, ShellDestination.money);
    await tester.pumpAndSettle();
    final moneyContext = tester.element(find.text('money probe'));
    future = _openTestDialog(moneyContext);
    await tester.pumpAndSettle();
    Navigator.of(moneyContext, rootNavigator: true).pop(true);
    await tester.pumpAndSettle();
    expect(await future, isTrue);

    selectDestination(container, ShellDestination.overview);
    await tester.pumpAndSettle();
    final activeOverviewContext = tester.element(find.text('overview probe'));
    final overviewNavigator = Navigator.of(activeOverviewContext);
    BuildContext? detailContext;
    final detailRoute = overviewNavigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Builder(
          builder: (context) {
            detailContext = context;
            return const Scaffold(body: Text('synthetic detail probe'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final detailFuture = _openTestDialog(detailContext!);
    await tester.pumpAndSettle();
    expect(Navigator.of(tester.element(find.text('confirm body'))), root);
    root.pop(false);
    await tester.pumpAndSettle();
    expect(await detailFuture, isFalse);
    await overviewNavigator.maybePop();
    await tester.pumpAndSettle();
    await detailRoute;
  }, timeout: uiTestTimeout);

  testWidgets('Add route confirmation retains its draft through resize', (
    tester,
  ) async {
    final bodies = _probeBodies();
    bodies[ShellDestination.overview] = (_) => PaneHost(
      detail: const PaneDetail(
        id: 'confirmation-detail',
        title: 'Detail',
        bodyBuilder: _confirmationDetail,
      ),
      pageBuilder: (_, _) => const _ProbeFlow(label: 'overview probe'),
    );
    final container = await _pumpBoundShell(
      tester,
      size: _openSize,
      bodies: bodies,
    );
    final pageContext = tester.element(find.text('overview probe'));
    Future<bool?>? confirmation;
    var draft = '';
    final addRoute = showAppSheet<void>(
      pageContext,
      presentation: AppSheetPresentation.open,
      presentationResolver: sheetPresentationOf,
      builder: (routeContext) => StatefulBuilder(
        builder: (context, setState) => Material(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Add draft probe'),
              TextField(
                key: const ValueKey('add-draft-field'),
                onChanged: (value) => setState(() => draft = value),
              ),
              Text(draft),
              TextButton(
                onPressed: () {
                  confirmation = showConfirmation<bool>(
                    routeContext,
                    builder: (dialogContext) => Dialog(
                      child: SizedBox(
                        width: 200,
                        height: 100,
                        child: Column(
                          children: [
                            const Text('Add confirmation probe'),
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: const Text('Cancel'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('Confirm from Add'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('add-draft-field')),
      'draft',
    );
    await tester.tap(find.text('Confirm from Add'));
    await tester.pumpAndSettle();
    final pendingConfirmation = confirmation!;
    expect(find.text('Add confirmation probe'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = _phoneSize;
    await tester.pumpAndSettle();

    expect(identical(confirmation, pendingConfirmation), isTrue);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'draft',
    );
    expect(find.text('Add confirmation probe'), findsOneWidget);
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.overview,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await pendingConfirmation, isFalse);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'draft',
    );

    Navigator.of(pageContext, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    await addRoute;
  }, timeout: uiTestTimeout);

  testWidgets('resize keeps the dialog, future and destination', (
    tester,
  ) async {
    final container = await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));

    var completed = false;
    bool? result;
    Future<bool?> openDialog() async {
      final value = await _openTestDialog(context);
      completed = true;
      result = value;
      return value;
    }

    final future = openDialog();
    await tester.pumpAndSettle();
    expect(find.text('confirm body'), findsOneWidget);

    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = _phoneSize;
    await tester.pumpAndSettle();
    expect(find.text('confirm body'), findsOneWidget);
    expect(completed, isFalse);
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.overview,
    );

    tester.view.physicalSize = _openSize;
    await tester.pumpAndSettle();

    Navigator.of(context, rootNavigator: true).pop(true);
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isTrue);
    expect(await future, isTrue);
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.overview,
    );
  }, timeout: uiTestTimeout);

  testWidgets('cancel dismisses with false and no mutation', (tester) async {
    await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));

    final confirmation = _DeleteConfirmation(context);
    await tester.pumpAndSettle();
    expect(find.text('Delete Groceries?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await confirmation.result, isFalse);
    expect(confirmation.mutated, isFalse);
    expect(find.text('Delete Groceries?'), findsNothing);
  }, timeout: uiTestTimeout);

  testWidgets('barrier dismissal cancels with no mutation', (tester) async {
    await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));

    final confirmation = _DeleteConfirmation(context);
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(100, 360));
    await tester.pumpAndSettle();

    expect(await confirmation.result, isFalse);
    expect(confirmation.mutated, isFalse);
  }, timeout: uiTestTimeout);

  testWidgets('back cancels with no mutation', (tester) async {
    await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));

    final confirmation = _DeleteConfirmation(context);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(await confirmation.result, isFalse);
    expect(confirmation.mutated, isFalse);
  }, timeout: uiTestTimeout);

  testWidgets('a rail tap behind the dim layer is inert', (tester) async {
    final container = await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));

    final future = showDeleteConfirmation(context, itemName: 'Groceries');
    await tester.pumpAndSettle();
    final railPoint = tester.getCenter(find.text('History'));
    final dialogPoint = tester.getCenter(find.text('Delete Groceries?'));

    await tester.tapAt(dialogPoint);
    await tester.pumpAndSettle();
    expect(find.text('Delete Groceries?'), findsOneWidget);
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.overview,
    );

    await tester.tapAt(railPoint);
    await tester.pumpAndSettle();
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.overview,
    );
    expect(await future, isFalse);
  }, timeout: uiTestTimeout);

  testWidgets('purge keeps its wording and maps dismissal to false', (
    tester,
  ) async {
    await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));
    const row = BinRow(
      kind: BinRowKind.account,
      id: 'account-id',
      name: 'Holiday fund',
    );

    final future = confirmBinPurge(context, row);
    await tester.pumpAndSettle();

    expect(find.text('Delete permanently?'), findsOneWidget);
    expect(
      find.textContaining('Holiday fund leaves the bin for good'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await future, isFalse);

    final confirmed = confirmBinPurge(context, row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await confirmed, isTrue);
  }, timeout: uiTestTimeout);

  testWidgets('move to bin shows its wording and maps Cancel and Move', (
    tester,
  ) async {
    await _pumpBoundShell(tester, size: _openSize);
    final context = tester.element(find.text('overview probe'));

    final future = confirmMoveCategoryToBin(context, 'Groceries');
    await tester.pumpAndSettle();

    expect(find.text('Move Groceries to the recycle bin?'), findsOneWidget);
    expect(
      find.text(
        'Entries keep their category. You can restore it from the recycle bin.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await future, isFalse);

    final confirmed = confirmMoveCategoryToBin(context, 'Groceries');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();
    expect(await confirmed, isTrue);
  }, timeout: uiTestTimeout);
}
