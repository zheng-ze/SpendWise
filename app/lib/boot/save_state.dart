import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/save_banner_state.dart';

class SaveStateNotifier extends Notifier<SaveBannerState> {
  @override
  SaveBannerState build() => SaveBannerState.clear;

  SaveBannerState get banner => state;

  set banner(SaveBannerState value) => state = value;
}
