import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

const _wordmarkStart = 'Spend';
const _wordmarkEnd = 'Wise';

class SpendWiseWordmark extends StatelessWidget {
  const new({required this.style, super.key});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: _wordmarkStart,
            style: style.copyWith(color: colors.text),
          ),
          TextSpan(
            text: _wordmarkEnd,
            style: style.copyWith(color: colors.action),
          ),
        ],
      ),
    );
  }
}
