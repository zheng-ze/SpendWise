import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/sheets/tray.dart';

class FormSectionCard extends StatelessWidget {
  const new({required this.children, super.key, this.padding = defaultPadding});

  static const defaultPadding = EdgeInsets.symmetric(horizontal: 10);

  static const fieldsPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 6,
  );

  final EdgeInsetsGeometry padding;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Tray.fillColor(context),
      shape: Tray.shape(context),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
