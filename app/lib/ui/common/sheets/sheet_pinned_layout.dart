import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ocr/ocr.dart' show sameDouble;

const double _unboundedExtent = double.infinity;

const _emptyExtent = 0.0;

const _centerDivisor = 2.0;

enum SheetPinnedSlot { top, body, bottom }

class SheetPinnedLayout
    extends SlottedMultiChildRenderObjectWidget<SheetPinnedSlot, RenderBox> {
  const new({
    required this.maxHeight,
    required this.top,
    required this.body,
    required this.bottom,
    super.key,
  });

  final double maxHeight;

  final Widget top;

  final Widget body;

  final Widget? bottom;

  @override
  Iterable<SheetPinnedSlot> get slots => SheetPinnedSlot.values;

  @override
  Widget? childForSlot(SheetPinnedSlot slot) => switch (slot) {
    SheetPinnedSlot.top => top,
    SheetPinnedSlot.body => body,
    SheetPinnedSlot.bottom => bottom,
  };

  @override
  SlottedContainerRenderObjectMixin<SheetPinnedSlot, RenderBox>
  createRenderObject(BuildContext context) =>
      _SheetPinnedRenderLayout(maxHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    SlottedContainerRenderObjectMixin<SheetPinnedSlot, RenderBox> renderObject,
  ) {
    if (renderObject case final _SheetPinnedRenderLayout layout) {
      layout.maxHeight = maxHeight;
    }
  }
}

class _SheetPinnedRenderLayout extends RenderBox
    with SlottedContainerRenderObjectMixin<SheetPinnedSlot, RenderBox> {
  new(this._maxHeight);

  double _maxHeight;

  double get maxHeight => _maxHeight;

  set maxHeight(double value) {
    if (sameDouble(value, _maxHeight)) return;
    _maxHeight = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final childConstraints = BoxConstraints(maxWidth: constraints.maxWidth);
    final top = childForSlot(SheetPinnedSlot.top);
    final body = childForSlot(SheetPinnedSlot.body);
    final bottom = childForSlot(SheetPinnedSlot.bottom);
    if (top == null || body == null) {
      size = constraints.smallest;
      return;
    }

    final pinnedHeight = _layoutPinned(childConstraints, top, bottom);
    _layoutBody(childConstraints, body, pinnedHeight);
    final ordered = [top, body, ?bottom];
    final width = constraints.constrainWidth(_widestChild(ordered));
    final height = _positionChildren(ordered, width);
    size = constraints.constrain(Size(width, height));
  }

  double _layoutPinned(
    BoxConstraints childConstraints,
    RenderBox top,
    RenderBox? bottom,
  ) {
    top.layout(childConstraints, parentUsesSize: true);
    bottom?.layout(childConstraints, parentUsesSize: true);
    return top.size.height + (bottom?.size.height ?? _emptyExtent);
  }

  void _layoutBody(
    BoxConstraints childConstraints,
    RenderBox body,
    double pinnedHeight,
  ) {
    final bodyMaxHeight = pinnedHeight <= _maxHeight
        ? _maxHeight - pinnedHeight
        : _unboundedExtent;
    body.layout(
      childConstraints.copyWith(maxHeight: bodyMaxHeight),
      parentUsesSize: true,
    );
  }

  double _widestChild(List<RenderBox> ordered) {
    var widest = _emptyExtent;
    for (final child in ordered) {
      if (child.size.width > widest) widest = child.size.width;
    }
    return widest;
  }

  double _positionChildren(List<RenderBox> ordered, double width) {
    var y = _emptyExtent;
    for (final child in ordered) {
      _place(child, Offset((width - child.size.width) / _centerDivisor, y));
      y += child.size.height;
    }
    return y;
  }

  Offset _offsetOf(RenderBox child) => switch (child.parentData) {
    final BoxParentData data => data.offset,
    _ => Offset.zero,
  };

  void _place(RenderBox child, Offset offset) {
    if (child.parentData case final BoxParentData data) data.offset = offset;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in children) {
      context.paintChild(child, offset + _offsetOf(child));
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in children) {
      final hit = result.addWithPaintOffset(
        offset: _offsetOf(child),
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }
}
