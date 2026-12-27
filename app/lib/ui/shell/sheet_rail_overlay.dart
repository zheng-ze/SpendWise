import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/shell/open_rail.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';

const _railRightPadding = EdgeInsetsDirectional.only(end: openRailRightInset);
const _railBottomPadding = EdgeInsetsDirectional.only(
  bottom: openRailBottomInset,
);

class SheetRailOverlay extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDestinationProvider);
    final rail = OpenRail(
      selected: selected,
      onDestinationSelected: (destination) =>
          _selectAndDismiss(context, ref, destination),
      onAdd: () {},
    );
    final safeRail = SafeArea(left: false, right: false, child: rail);
    final positioned = Align(
      alignment: AlignmentDirectional.bottomEnd,
      child: Padding(
        padding: _railRightPadding + _railBottomPadding,
        child: safeRail,
      ),
    );
    return Material(type: MaterialType.transparency, child: positioned);
  }

  void _selectAndDismiss(
    BuildContext context,
    WidgetRef ref,
    ShellDestination destination,
  ) {
    ref.read(selectedDestinationProvider.notifier).value = destination;
    Navigator.of(context, rootNavigator: true).maybePop();
  }
}
