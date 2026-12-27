import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:ocr/ocr.dart' show sameDouble;

const _placementTolerance = 1e-10;
const _emptyColumnBottom = 0.0;
const _emptyGridHeight = 0.0;

({int column, double top}) placeWaterfallCard({
  required List<double> columnBottoms,
  required int span,
}) {
  assert(columnBottoms.isNotEmpty, 'At least one column is required.');
  assert(span >= 1, 'A card must span at least one column.');
  final clampedSpan = math.min(span, columnBottoms.length);
  var bestColumn = 0;
  var bestTop = double.infinity;
  var bestWaste = double.infinity;
  for (var column = 0; column <= columnBottoms.length - clampedSpan; column++) {
    final covered = columnBottoms.sublist(column, column + clampedSpan);
    final top = covered.fold(double.negativeInfinity, math.max);
    final waste = covered.fold<double>(0, (sum, bottom) => sum + top - bottom);
    final isLessWaste = waste < bestWaste - _placementTolerance;
    final isTieWithLowerTop =
        (waste - bestWaste).abs() <= _placementTolerance &&
        top < bestTop - _placementTolerance;
    if (isLessWaste || isTieWithLowerTop) {
      bestColumn = column;
      bestTop = top;
      bestWaste = waste;
    }
  }
  return (column: bestColumn, top: bestTop);
}

class WaterfallColumns {
  new({required int columnCount, required this.gap, double? rowGap})
    : rowGap = rowGap ?? gap,
      _bottoms = List<double>.filled(columnCount, _emptyColumnBottom);

  final double gap;
  final double rowGap;
  final List<double> _bottoms;
  var _isEmpty = true;

  ({int column, double top}) place({
    required int span,
    required double height,
  }) {
    final clampedSpan = math.min(span, _bottoms.length);
    final placement = placeWaterfallCard(
      columnBottoms: _bottoms,
      span: clampedSpan,
    );
    final bottom = placement.top + height + rowGap;
    _bottoms.fillRange(
      placement.column,
      placement.column + clampedSpan,
      bottom,
    );
    _isEmpty = false;
    return placement;
  }

  double get height => _isEmpty
      ? _emptyGridHeight
      : _bottoms.fold(double.negativeInfinity, math.max) - rowGap;
}

class WaterfallParentData extends ContainerBoxParentData<RenderBox> {
  int span = 1;
}

class WaterfallSlot extends ParentDataWidget<WaterfallParentData> {
  const new({required this.span, required super.child, super.key});

  final int span;

  @override
  Type get debugTypicalAncestorWidgetClass => Waterfall;

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData;
    if (parentData is! WaterfallParentData) return;
    if (parentData.span == span) {
      return;
    }
    parentData.span = span;
    renderObject.parent?.markNeedsLayout();
  }
}

class Waterfall extends MultiChildRenderObjectWidget {
  const new({
    required this.columnCount,
    required this.gap,
    required super.children,
    super.key,
    this.rowGap,
  });

  final int columnCount;
  final double gap;
  final double? rowGap;

  @override
  RenderWaterfall createRenderObject(BuildContext context) =>
      RenderWaterfall(columnCount: columnCount, gap: gap, rowGap: rowGap);

  @override
  void updateRenderObject(BuildContext context, RenderWaterfall renderObject) {
    renderObject
      ..columnCount = columnCount
      ..gap = gap
      ..rowGap = rowGap;
  }
}

class RenderWaterfall extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, WaterfallParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, WaterfallParentData> {
  new({required this._columnCount, required this._gap, this._rowGap});

  int _columnCount;
  int get columnCount => _columnCount;
  set columnCount(int value) {
    if (value == _columnCount) {
      return;
    }
    _columnCount = value;
    markNeedsLayout();
  }

  double _gap;
  double get gap => _gap;
  set gap(double value) {
    if (sameDouble(value, _gap)) {
      return;
    }
    _gap = value;
    markNeedsLayout();
  }

  double? _rowGap;
  double? get rowGap => _rowGap;
  set rowGap(double? value) {
    if (sameDouble(value, _rowGap)) {
      return;
    }
    _rowGap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! WaterfallParentData) {
      child.parentData = WaterfallParentData();
    }
  }

  double _columnWidth(double maxWidth) =>
      (maxWidth - _gap * (_columnCount - 1)) / _columnCount;

  BoxConstraints _childConstraints(double columnWidth, int span) {
    final clampedSpan = math.min(span, _columnCount);
    final width = columnWidth * clampedSpan + _gap * (clampedSpan - 1);
    return BoxConstraints(minWidth: width, maxWidth: width);
  }

  Size _arrange(
    BoxConstraints constraints, {
    required Size Function(RenderBox child, BoxConstraints constraints) measure,
    void Function(RenderBox child, Offset offset)? position,
  }) {
    final maxWidth = constraints.maxWidth;
    final columnWidth = _columnWidth(maxWidth);
    final columns = WaterfallColumns(
      columnCount: _columnCount,
      gap: _gap,
      rowGap: _rowGap,
    );
    var child = firstChild;
    while (child != null) {
      final parentData = child.parentData;
      if (parentData is! WaterfallParentData) break;
      final span = parentData.span;
      final size = measure(child, _childConstraints(columnWidth, span));
      final placement = columns.place(span: span, height: size.height);
      position?.call(
        child,
        Offset(placement.column * (columnWidth + _gap), placement.top),
      );
      child = parentData.nextSibling;
    }
    final height = columns.height;
    return constraints.constrain(Size(maxWidth, height));
  }

  @override
  void performLayout() {
    size = _arrange(
      constraints,
      measure: (child, childConstraints) {
        child.layout(childConstraints, parentUsesSize: true);
        return child.size;
      },
      position: (child, offset) {
        if (child.parentData case final WaterfallParentData data) {
          data.offset = offset;
        }
      },
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _arrange(
    constraints,
    measure: (child, childConstraints) => child.getDryLayout(childConstraints),
  );

  @override
  double computeMinIntrinsicWidth(double height) => _unsupportedIntrinsics();

  @override
  double computeMaxIntrinsicWidth(double height) => _unsupportedIntrinsics();

  @override
  double computeMinIntrinsicHeight(double width) => _unsupportedIntrinsics();

  @override
  double computeMaxIntrinsicHeight(double width) => _unsupportedIntrinsics();

  Never _unsupportedIntrinsics() => throw FlutterError(
    'RenderWaterfall does not support intrinsic sizes because card '
    'placement depends on the width the parent gives it.',
  );

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
