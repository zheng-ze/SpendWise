import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/id_selection.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';

class HistoryEntrySelectionNotifier extends IdSelectionNotifier {
  @override
  String? build() {
    ref.watch(layoutModeProvider.select((mode) => mode == LayoutMode.phone));
    return super.build();
  }
}

final NotifierProvider<HistoryEntrySelectionNotifier, String?>
historyEntrySelectionProvider =
    NotifierProvider.autoDispose<HistoryEntrySelectionNotifier, String?>(
      HistoryEntrySelectionNotifier.new,
      dependencies: [layoutModeProvider],
    );
