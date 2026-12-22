import 'package:material_ui/material_ui.dart';

const IconData _checkIcon = Icons.check;

class ChoiceTile<T> extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    super.key,
    this.selected = false,
    this.leading,
  });

  final String label;
  final T value;
  final bool selected;
  final IconData? leading;

  @override
  Widget build(BuildContext context) {
    final leadingIcon = leading == null ? null : Icon(leading);
    final trailing = selected ? const Icon(_checkIcon) : null;
    return ListTile(
      onTap: () => Navigator.of(context).pop(value),
      leading: leadingIcon,
      title: Text(label),
      trailing: trailing,
    );
  }
}
