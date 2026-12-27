import 'package:material_ui/material_ui.dart';

TransitionRoute<void> stubTrendsRoute(VoidCallback onEnded) =>
    MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink());
