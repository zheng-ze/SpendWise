import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

const Offset _imageOrigin = Offset.zero;
const _imageEdge = 0.0;

class DocumentCorners extends Equatable {
  const new({
    required this.topLeft,
    required this.topRight,
    required this.bottomRight,
    required this.bottomLeft,
  });

  final Offset topLeft;
  final Offset topRight;
  final Offset bottomRight;
  final Offset bottomLeft;

  List<Offset> get points => [topLeft, topRight, bottomRight, bottomLeft];

  DocumentCorners copyWith({
    Offset? topLeft,
    Offset? topRight,
    Offset? bottomRight,
    Offset? bottomLeft,
  }) {
    return DocumentCorners(
      topLeft: topLeft ?? this.topLeft,
      topRight: topRight ?? this.topRight,
      bottomRight: bottomRight ?? this.bottomRight,
      bottomLeft: bottomLeft ?? this.bottomLeft,
    );
  }

  @override
  List<Object?> get props => [topLeft, topRight, bottomRight, bottomLeft];
}

DocumentCorners initialCorners(Size imageSize) {
  return DocumentCorners(
    topLeft: _imageOrigin,
    topRight: Offset(imageSize.width, _imageEdge),
    bottomRight: Offset(imageSize.width, imageSize.height),
    bottomLeft: Offset(_imageEdge, imageSize.height),
  );
}

Offset clampToImage(Offset point, Size imageSize) {
  return Offset(
    point.dx.clamp(_imageEdge, imageSize.width),
    point.dy.clamp(_imageEdge, imageSize.height),
  );
}

Rect boundingRect(DocumentCorners corners) {
  final xs = corners.points.map((p) => p.dx);
  final ys = corners.points.map((p) => p.dy);
  return Rect.fromLTRB(
    xs.fold(double.infinity, math.min),
    ys.fold(double.infinity, math.min),
    xs.fold(double.negativeInfinity, math.max),
    ys.fold(double.negativeInfinity, math.max),
  );
}
