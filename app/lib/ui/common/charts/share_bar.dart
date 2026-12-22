import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

const double shareBarFullWidth = double.infinity;

const shareBarPillRadiusFraction = 0.5;

class ShareBar extends StatelessWidget {
  const new({
    required this.ratio,
    required this.color,
    required this.thickness,
    super.key,
  });

  final double ratio;
  final Color color;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      thickness * shareBarPillRadiusFraction,
    );
    final fill = DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: radius),
    );
    final track = DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.tint,
        borderRadius: radius,
      ),
    );
    final filled = FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: ratio,
      child: fill,
    );
    return SizedBox(
      height: thickness,
      width: shareBarFullWidth,
      child: Stack(fit: StackFit.expand, children: [track, filled]),
    );
  }
}
