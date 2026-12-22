import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

class SectionLabel extends StatelessWidget {
  const new(this.text, {super.key, this.padding = _noPadding});

  final String text;
  final EdgeInsetsGeometry padding;

  static const EdgeInsets _noPadding = EdgeInsets.zero;

  @override
  Widget build(BuildContext context) {
    final style = context.text.small.copyWith(
      color: context.colors.subtext,
      fontWeight: SpendWiseText.semibold,
    );
    return Padding(
      padding: padding,
      child: Text(text, style: style),
    );
  }
}
