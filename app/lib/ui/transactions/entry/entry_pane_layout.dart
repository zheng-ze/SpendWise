import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/sheets/sheet_alert.dart';

const _alertGap = 8.0;

class EntryPaneLayout extends StatelessWidget {
  const new({
    required this.body,
    required this.footer,
    super.key,
    this.inputSurface,
    this.alert,
    this.onAlertAction,
  });

  final Widget body;

  final Widget footer;

  final Widget? inputSurface;

  final SheetAlertData? alert;

  final VoidCallback? onAlertAction;

  @override
  Widget build(BuildContext context) {
    final data = alert;
    final banner = data == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: _alertGap),
            child: SheetAlert(data: data, onAction: onAlertAction),
          );
    final surface = inputSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: SingleChildScrollView(child: body)),
        ?banner,
        footer,
        ?surface,
      ],
    );
  }
}
