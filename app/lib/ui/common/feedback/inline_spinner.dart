import 'package:material_ui/material_ui.dart';

const _defaultSize = 20.0;
const _strokeWidth = 2.0;

class InlineSpinner extends StatelessWidget {
  const new({super.key, this.size = _defaultSize});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: const CircularProgressIndicator(strokeWidth: _strokeWidth),
    );
  }
}
