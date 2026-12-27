import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/navigation_metrics_constants.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/shell/shell_destinations.dart';
import 'package:spendwise/ui/shell/spendwise_wordmark.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const ValueKey<String> _sidebarKey = ValueKey('sidebar');

const _sidebarPadding = EdgeInsetsDirectional.fromSTEB(8, 12, 8, 12);
const _wordmarkPadding = EdgeInsetsDirectional.fromSTEB(8, 0, 8, 16);
const _sidebarItemPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 9);
const _sidebarItemGap = 2.0;
const _sidebarItemCornerRadius = 12.0;
const _sidebarIconSize = 20.0;
const _sidebarLabelGap = 10.0;
const _sidebarAddGap = 8.0;
const _sidebarAddVerticalPadding = 12.0;
const Color _unselectedBackground = Colors.transparent;
const _addEntryLabel = 'Add entry';

const List<ShellDestination> _loopDestinations = [
  ShellDestination.overview,
  ShellDestination.history,
  ShellDestination.money,
];

class DesktopSidebar extends StatelessWidget {
  const new({
    required this.selected,
    required this.onDestinationSelected,
    required this.onAdd,
    super.key,
  });

  final ShellDestination selected;
  final ValueChanged<ShellDestination> onDestinationSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wordmarkStyle = context.text.title.copyWith(
      fontWeight: SpendWiseText.semibold,
    );
    final wordmark = Padding(
      padding: _wordmarkPadding,
      child: SpendWiseWordmark(style: wordmarkStyle),
    );
    final items = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        wordmark,
        for (final (index, destination) in _loopDestinations.indexed) ...[
          if (index > 0) const SizedBox(height: _sidebarItemGap),
          _SidebarDestination(
            destination: destination,
            selected: selected,
            onSelected: onDestinationSelected,
          ),
        ],
        const SizedBox(height: _sidebarAddGap),
        FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: const Text(_addEntryLabel),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              vertical: _sidebarAddVerticalPadding,
            ),
          ),
        ),
        const Spacer(),
        _SidebarDestination(
          destination: ShellDestination.settings,
          selected: selected,
          onSelected: onDestinationSelected,
        ),
      ],
    );
    return SizedBox(
      key: _sidebarKey,
      width: desktopSidebarWidth,
      child: ColoredBox(
        color: colors.surface,
        child: Padding(
          padding: _sidebarPadding,
          child: _SidebarScroll(child: items),
        ),
      ),
    );
  }
}

class _SidebarScroll extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }
}

class _SidebarDestination extends StatelessWidget {
  const new({
    required this.destination,
    required this.selected,
    required this.onSelected,
  });

  final ShellDestination destination;
  final ShellDestination selected;
  final ValueChanged<ShellDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isSelected = destination == selected;
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        borderRadius: BorderRadius.circular(_sidebarItemCornerRadius),
        onTap: () => onSelected(destination),
        child: Container(
          padding: _sidebarItemPadding,
          decoration: BoxDecoration(
            color: isSelected ? colors.tint : _unselectedBackground,
            borderRadius: BorderRadius.circular(_sidebarItemCornerRadius),
          ),
          child: Row(
            children: [
              Icon(
                destination.icon,
                size: _sidebarIconSize,
                color: isSelected ? colors.action : colors.subtext,
              ),
              const SizedBox(width: _sidebarLabelGap),
              Expanded(
                child: Text(
                  destination.label,
                  style: context.text.body.copyWith(
                    fontWeight: isSelected
                        ? SpendWiseText.semibold
                        : SpendWiseText.medium,
                    color: isSelected ? colors.action : colors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
