import 'package:flutter/material.dart';

// MARK: - ItemListView

/// A vertical list of already-built items that mounts only the visible ones.
class ItemListView extends StatelessWidget {
  const ItemListView({super.key, required this.items, this.padding});

  final List<Widget> items;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: padding,
      itemCount: items.length,
      itemBuilder: (_, index) => items[index],
    );
  }
}
