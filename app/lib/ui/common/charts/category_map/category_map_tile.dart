part of '../category_map.dart';

// MARK: - Tile

@immutable
class CategoryMapTile {
  const CategoryMapTile({
    required this.label,
    required this.share,
    required this.shareText,
    required this.color,
  });

  final String label;

  final double share;

  final String shareText;

  final Color color;
}
