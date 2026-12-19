import 'package:flutter/material.dart';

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
