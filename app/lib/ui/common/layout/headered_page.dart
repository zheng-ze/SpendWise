import 'package:material_ui/material_ui.dart';

class HeaderedPage extends StatelessWidget {
  const new({required this.header, required this.body, super.key});

  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        header,
        Expanded(child: body),
      ],
    );
  }
}
