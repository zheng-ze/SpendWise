import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_content.dart';
import 'package:spendwise/ui/plans/plan_detail/plan_detail_view_model.dart';
import 'package:spendwise/ui/plans/plan_list/plan_selection.dart';

const _missingPlanTitle = '';

final Provider<ClosablePane?> planPaneProvider =
    Provider.autoDispose<ClosablePane?>((ref) {
      final planID = ref.watch(selectedPlanProvider);
      final phone = ref.watch(layoutModeProvider) == LayoutMode.phone;
      if (planID == null || phone) return null;
      void close() => ref.read(selectedPlanProvider.notifier).clear();
      final title = ref.watch(
        planDetailViewModelProvider(planID)
            .select((state) => state.value?.name ?? _missingPlanTitle),
      );
      final detail = PaneDetail(
        id: planID,
        title: title,
        bodyBuilder: (_) => PlanPaneBody(planID: planID),
        onClose: close,
      );
      return (detail: detail, close: close);
    }, dependencies: [layoutModeProvider]);

class PlanPaneBody extends ConsumerWidget {
  const new({required this.planID, super.key});

  final String planID;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = planDetailViewModelProvider(planID);
    final viewState = ref.watch(provider).value;
    if (viewState == null) return const SizedBox.shrink();
    return PlanDetailContent(
      viewState: viewState,
      onEdit: ref.read(provider.notifier).requestEdit,
      onDelete: ref.read(provider.notifier).requestDelete,
    );
  }
}
