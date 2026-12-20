part of '../category_map.dart';

Color _selectionFill(bool selected, Color mark, Color fallback) =>
    selected ? mark : fallback;

class _Tappable extends StatelessWidget {
  const _Tappable({required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    final tappable = GestureDetector(onTap: onTap, child: child);
    return Semantics(button: true, child: tappable);
  }
}

TextPainter _measure(
  String text,
  TextStyle style,
  TextScaler scaler,
  TextDirection direction,
  double maxWidth,
  int maxLines,
  String? ellipsis,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: direction,
    textScaler: scaler,
    maxLines: maxLines,
    ellipsis: ellipsis,
  )..layout(maxWidth: maxWidth);
  return painter;
}

TextStyle _blockLabelStyle(BuildContext context) {
  return context.text.body.copyWith(fontWeight: SpendWiseText.semibold);
}

bool _labelFits(
  Rect rect,
  String name,
  String share,
  TextScaler scaler,
  TextStyle style,
  TextDirection direction,
) {
  final available = Size(rect.width - _labelInset, rect.height - _labelInset);
  if (available.width <= _emptyExtent || available.height <= _emptyExtent) {
    return false;
  }
  final namePainter = _measure(
    name,
    style,
    scaler,
    direction,
    available.width,
    _nameMaxLines,
    '...',
  );
  if (namePainter.didExceedMaxLines) return false;
  final sharePainter = _measure(
    share,
    style,
    scaler,
    direction,
    available.width,
    _shareMaxLines,
    null,
  );
  if (sharePainter.didExceedMaxLines) return false;
  return namePainter.height + _nameShareGap + sharePainter.height <=
      available.height;
}

Rect _paddedBlock(Rect rect) {
  if (rect.width <= _minBlockSize || rect.height <= _minBlockSize) return rect;
  return rect.deflate(_blockInset);
}
