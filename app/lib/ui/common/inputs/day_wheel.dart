import 'dart:ui' show PointerDeviceKind;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:domain/domain.dart' show Account;
import 'package:spendwise/ui/theme/spendwise_text.dart';

const int _firstDay = Account.minStatementDay;
const int _lastDay = Account.maxStatementDay;
const Set<PointerDeviceKind> _wheelDragDevices = {
  PointerDeviceKind.touch,
  PointerDeviceKind.mouse,
  PointerDeviceKind.stylus,
  PointerDeviceKind.trackpad,
};

class DayWheel extends StatelessWidget {
  const new({
    required this.controller,
    required this.itemExtent,
    required this.onChanged,
    required this.onScrollStart,
    required this.onPointerDown,
    super.key,
  });

  final FixedExtentScrollController controller;
  final double itemExtent;
  final ValueChanged<int> onChanged;
  final bool Function(ScrollStartNotification) onScrollStart;
  final VoidCallback onPointerDown;

  @override
  Widget build(BuildContext context) {
    final style = context.text.large.copyWith(
      color: context.colors.text,
      fontWeight: SpendWiseText.semibold,
    );
    final picker = CupertinoPicker.builder(
      scrollController: controller,
      itemExtent: itemExtent,
      selectionOverlay: null,
      onSelectedItemChanged: (index) => onChanged(index + _firstDay),
      childCount: _lastDay - _firstDay + 1,
      itemBuilder: (_, index) =>
          Center(child: Text((index + _firstDay).toString(), style: style)),
    );
    final behavior = ScrollConfiguration.of(context)
        .copyWith(dragDevices: _wheelDragDevices);

    return Listener(
      onPointerDown: (_) => onPointerDown(),
      child: NotificationListener<ScrollStartNotification>(
        onNotification: onScrollStart,
        child: ScrollConfiguration(behavior: behavior, child: picker),
      ),
    );
  }
}
