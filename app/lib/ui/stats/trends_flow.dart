import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/base/flow_base.dart';
import 'package:spendwise/ui/common/base/step_channel.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/pane_host.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_route.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_view_model.dart';
import 'package:spendwise/ui/stats/trends/trends_view_model.dart';
import 'package:spendwise/ui/stats/trends_screen.dart';

class TrendsFlow extends FlowBase<TrendsStep> {
  const new({required this.onEntryOpened, super.key, super.onEnded});

  final EntryOpener onEntryOpened;

  @override
  ConsumerState<TrendsFlow> createState() => _TrendsFlowState();
}

class _TrendsFlowState extends FlowBaseState<TrendsStep, TrendsFlow> {
  Route<void>? _detailRoute;

  @override
  StepSource<TrendsStep> get stepNotifier => trendsViewModelProvider.notifier;

  @override
  void handleStepIn(BuildContext context, TrendsStep step) {
    switch (step) {
      case TrendsCategoryDetailRequested(:final args):
        _openCategoryDetail(context, args);
    }
  }

  void _openCategoryDetail(BuildContext context, CategoryDetailArgs args) {
    if (_detailRoute != null) return;
    final route = CategoryDetailRoute(
      args: args,
      onEntryOpened: widget.onEntryOpened,
      onBackPressed: goBack,
    );
    _detailRoute = route;
    unawaited(pushAppRoute(context, route));
    unawaited(route.completed.whenComplete(() => _releaseDetail(route)));
  }

  void _releaseDetail(Route<void> route) {
    if (mounted && identical(_detailRoute, route)) _detailRoute = null;
  }

  @override
  Widget buildRoot(BuildContext context) =>
      _TrendsRoot(onBackPressed: showsOwnBackButton ? goBack : null);
}

class _TrendsRoot extends StatelessWidget {
  const new({required this.onBackPressed});

  final VoidCallback? onBackPressed;

  @override
  Widget build(BuildContext context) {
    final useOpenComposition = switch (PaneScope.of(context).mode) {
      LayoutMode.phone => false,
      LayoutMode.open || LayoutMode.desktop => true,
    };
    return TrendsScreen(
      useOpenComposition: useOpenComposition,
      onBackPressed: onBackPressed,
    );
  }
}
