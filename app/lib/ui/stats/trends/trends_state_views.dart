import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/feedback/empty_state.dart';
import 'package:spendwise/ui/common/feedback/load_error_view.dart';
import 'package:spendwise/ui/common/feedback/loading_skeleton.dart';

const _errorTitle = "Couldn't load your spending";
const _errorBody = 'Please try again.';
const _emptyTitle = 'See where your money goes';
const _emptyBody =
    'Record an expense to start your monthly picture and breakdown.';

class TrendsLoadingView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const LoadingTrays();
}

class TrendsErrorView extends StatelessWidget {
  const new({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LoadErrorView.box(
      title: _errorTitle,
      message: _errorBody,
      onRetry: onRetry,
    );
  }
}

class TrendsEmptyView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.bar_chart,
      title: _emptyTitle,
      body: _emptyBody,
    );
  }
}
