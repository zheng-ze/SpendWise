import 'package:material_ui/material_ui.dart';

const EdgeInsets _rowContentPadding = EdgeInsets.zero;

class FormSheetRow extends StatelessWidget {
  const new({
    required this.label,
    required this.trailing,
    super.key,
    this.onTap,
  });

  final String label;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: _rowContentPadding,
        title: Text(label),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
