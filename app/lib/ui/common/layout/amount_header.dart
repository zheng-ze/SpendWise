import 'package:decimal/decimal.dart';
import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

class AmountHeader extends StatelessWidget {
  const new({
    required this.caption,
    required this.amount,
    required this.amountColor,
    super.key,
  });

  final String caption;
  final Decimal amount;
  final Color amountColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          formatMoney(amount),
          style: context.text.headline.copyWith(color: amountColor),
        ),
      ],
    );
  }
}
