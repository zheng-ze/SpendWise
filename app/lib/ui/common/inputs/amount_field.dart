import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/format/amount_input.dart';
import 'package:spendwise/ui/format/money_format.dart';

class AmountField extends StatelessWidget {
  const new({
    required this.controller,
    required this.allowsNegative,
    super.key,
    this.hintText = 'Amount',
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool allowsNegative;
  final String hintText;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        textAlign: TextAlign.end,
        keyboardType: TextInputType.numberWithOptions(
          decimal: true,
          signed: allowsNegative,
        ),
        inputFormatters: [AmountInputFormatter(allowsNegative: allowsNegative)],
        style: Theme.of(context).textTheme.titleMedium,
        decoration: InputDecoration(
          hintText: hintText,
          border: InputBorder.none,
          prefixText: value.text.isEmpty ? null : currencySymbol,
        ),
      ),
    );
  }
}
