import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _phoneInset = 22.0;
const _dialogMaxWidth = 360.0;
const _dialogRadius = 14.0;

class DialogCard extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.semanticsRole = SemanticsRole.dialog,
  });

  final Widget child;

  final SemanticsRole semanticsRole;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final phone = LayoutModeScope.maybeOf(context) == LayoutMode.phone;
    final radius = BorderRadius.circular(_dialogRadius);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.raised,
        borderRadius: radius,
        border: Border.all(color: colors.control),
      ),
      child: child,
    );
    final sized = SizedBox(width: _dialogMaxWidth, child: card);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: phone ? const EdgeInsets.all(_phoneInset) : EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius),
      semanticsRole: semanticsRole,
      child: sized,
    );
  }
}
