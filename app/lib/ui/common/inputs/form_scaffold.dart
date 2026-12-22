import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/strings/app_strings.dart';

const double _unboundedExtent = double.infinity;

const _sheetPadding = 16.0;

class SheetShell extends StatelessWidget {
  const new({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(_sheetPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    );
  }
}

class FormScaffold extends StatelessWidget {
  const new({
    required this.title,
    required this.canSave,
    required this.onSave,
    required this.error,
    required this.child,
    super.key,
  });

  final String title;
  final bool canSave;
  final Future<void> Function() onSave;
  final Widget error;
  final Widget child;

  static const _titleContentGap = 12.0;

  @override
  Widget build(BuildContext context) {
    return SheetShell(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: _titleContentGap),
        Flexible(child: SingleChildScrollView(child: child)),
        error,
        const SizedBox(height: _sheetPadding),
        SizedBox(
          width: _unboundedExtent,
          child: FilledButton(
            onPressed: canSave ? onSave : null,
            child: const Text(formSaveLabel),
          ),
        ),
      ],
    );
  }
}
