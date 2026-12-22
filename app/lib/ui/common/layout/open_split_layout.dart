import 'package:material_ui/material_ui.dart';

const ValueKey<String> openSplitPrimaryKey = ValueKey('open-split-primary');
const ValueKey<String> openSplitSecondaryKey = ValueKey('open-split-secondary');
const _primaryFlex = 3;
const _secondaryFlex = 2;
const _columnGap = 10.0;

class OpenSplitLayout extends StatelessWidget {
  const new({required this.primary, required this.secondary, super.key});

  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) {
    final primaryColumn = Expanded(
      flex: _primaryFlex,
      child: KeyedSubtree(key: openSplitPrimaryKey, child: primary),
    );
    final secondaryColumn = Expanded(
      flex: _secondaryFlex,
      child: KeyedSubtree(key: openSplitSecondaryKey, child: secondary),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        primaryColumn,
        const SizedBox(width: _columnGap),
        secondaryColumn,
      ],
    );
  }
}
