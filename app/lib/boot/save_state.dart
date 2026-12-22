import 'package:spendwise/boot/save_banner_state.dart';
import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

class SaveStateNotifier extends ValueSelectionNotifier<SaveBannerState> {
  @override
  SaveBannerState initial() => SaveBannerState.clear;
}
