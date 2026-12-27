import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/transactions/document_crop/document_crop_geometry.dart';

DocumentCorners _corners() => const DocumentCorners(
  topLeft: Offset.zero,
  topRight: Offset(10, 0),
  bottomRight: Offset(10, 10),
  bottomLeft: Offset(0, 10),
);

void main() {
  group('initialCorners', () {
    test("starts at the image's own four corners", () {
      final corners = initialCorners(const Size(200, 100));

      expect(corners.topLeft, Offset.zero);
      expect(corners.topRight, const Offset(200, 0));
      expect(corners.bottomRight, const Offset(200, 100));
      expect(corners.bottomLeft, const Offset(0, 100));
    });
  });

  group('clampToImage', () {
    test('leaves a point already inside the image untouched', () {
      final clamped = clampToImage(const Offset(50, 40), const Size(200, 100));

      expect(clamped, const Offset(50, 40));
    });

    test('clamps a point dragged past the image edges', () {
      final clamped = clampToImage(
        const Offset(-20, 150),
        const Size(200, 100),
      );

      expect(clamped, const Offset(0, 100));
    });
  });

  group('boundingRect', () {
    test('computes the smallest rect containing all four corners', () {
      const corners = DocumentCorners(
        topLeft: Offset(10, 5),
        topRight: Offset(180, 20),
        bottomRight: Offset(190, 90),
        bottomLeft: Offset(5, 95),
      );

      final rect = boundingRect(corners);

      expect(rect, const Rect.fromLTRB(5, 5, 190, 95));
    });
  });

  test('document corners list their points and copy with changes', () {
    final corners = _corners();
    final moved = corners.copyWith(topLeft: const Offset(1, 1));

    expect(corners.points, hasLength(4));
    expect(moved.topLeft, const Offset(1, 1));
    expect(moved.bottomRight, corners.bottomRight);
    expect(moved, isNot(corners));
    expect(corners.copyWith(), corners);
  });
}
