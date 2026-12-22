import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

const _badgeWidth = 30.0;

class DateBadge extends StatelessWidget {
  const new({required this.day, required this.month, super.key});

  final String day;

  final String month;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final width = MediaQuery.textScalerOf(context).scale(_badgeWidth);
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day,
            style: context.text.title.copyWith(
              fontWeight: SpendWiseText.semibold,
            ),
          ),
          Text(
            month,
            style: context.text.caption.copyWith(color: colors.subtext),
          ),
        ],
      ),
    );
  }
}
