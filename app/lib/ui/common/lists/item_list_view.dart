import 'package:material_ui/material_ui.dart';

class ItemListView extends StatelessWidget {
  const new({required this.items, super.key, this.padding});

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
