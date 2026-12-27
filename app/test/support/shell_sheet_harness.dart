import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/shell/app_shell.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/shell/shell_app_content.dart';
import 'package:spendwise/ui/theme/spendwise_theme.dart';

Future<void> pumpShellApp(
  WidgetTester tester,
  ProviderContainer container, {
  required Map<ShellDestination, WidgetBuilder> bodies,
  String? Function()? moneySourceId,
  Brightness? brightness,
}) async {
  final shell = AppShell(bodies: bodies, moneySourceId: moneySourceId);
  final app = MaterialApp(
    theme: brightness == null ? null : buildSpendWiseTheme(brightness),
    builder: buildShellAppContent,
    home: shell,
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: app),
  );
  await tester.pumpAndSettle();
}
