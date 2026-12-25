import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

@immutable
class SegmentedOption<T> {
  const new({required this.value, required this.label, this.enabled = true});

  final T value;

  final String label;

  final bool enabled;
}

class SegmentedControl<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
    this.small = false,
    this.segmentGap = 0.0,
    this.labelHorizontalPadding = 0.0,
    this.labelVerticalPadding,
  });

  final List<SegmentedOption<T>> options;

  final T value;

  final ValueChanged<T> onChanged;

  final bool small;

  final double segmentGap;

  final double labelHorizontalPadding;

  final double? labelVerticalPadding;

  static const _trackRadius = 10.0;

  static const _trackPadding = 2.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = Theme.of(context).brightness == Brightness.light;
    final decoration = BoxDecoration(
      color: light ? colors.surface : colors.tint,
      border: Border.all(color: light ? colors.edge : colors.control),
      borderRadius: BorderRadius.circular(_trackRadius),
    );
    final segments = [
      for (final option in options)
        Expanded(
          child: _Segment(
            label: option.label,
            selected: option.value == value,
            small: small,
            horizontalPadding: labelHorizontalPadding,
            verticalPadding: labelVerticalPadding,
            onTap: option.enabled ? () => onChanged(option.value) : null,
          ),
        ),
    ];
    return Container(
      decoration: decoration,
      padding: const EdgeInsets.all(_trackPadding),
      child: Row(spacing: segmentGap, children: segments),
    );
  }
}

class _Segment extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.small,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.onTap,
  });

  final String label;

  final bool selected;

  final bool small;

  final double horizontalPadding;

  final double? verticalPadding;

  final VoidCallback? onTap;

  static const _disabledAlpha = 0.4;

  static const _segmentRadius = 8.0;

  static const _selectedUnderlineWidth = 2.0;

  static const _regularVerticalPadding = 6.0;

  static const _smallVerticalPadding = 5.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedColor = Theme.of(context).brightness == Brightness.light
        ? colors.action
        : colors.text;
    final fill = selected
        ? BoxDecoration(
            color: colors.raised,
            borderRadius: BorderRadius.circular(_segmentRadius),
          )
        : null;
    final underline = selected
        ? PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            height: _selectedUnderlineWidth,
            child: ColoredBox(color: colors.action),
          )
        : null;
    final labelColor = selected ? selectedColor : colors.subtext;
    final labelStyle = (small ? context.text.caption : context.text.body)
        .copyWith(
          color: onTap == null
              ? labelColor.withValues(alpha: _disabledAlpha)
              : labelColor,
          fontWeight: selected ? SpendWiseText.semibold : null,
        );
    final labelText = Text(
      label,
      textAlign: TextAlign.center,
      style: labelStyle,
    );
    final padding = EdgeInsets.symmetric(
      vertical:
          verticalPadding ??
          (small ? _smallVerticalPadding : _regularVerticalPadding),
      horizontal: horizontalPadding,
    );
    final content = Container(
      alignment: Alignment.center,
      decoration: fill,
      padding: padding,
      child: labelText,
    );
    final layers = Stack(children: [content, ?underline]);
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(_segmentRadius),
      child: layers,
    );
    final tappable = InkWell(
      borderRadius: BorderRadius.circular(_segmentRadius),
      onTap: onTap,
      child: clipped,
    );
    final semantic = Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: tappable,
    );
    return MergeSemantics(child: semantic);
  }
}
