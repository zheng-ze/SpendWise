import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/save_banner_state.dart';

class SaveStateNotifier extends Notifier<SaveBannerState> {
  @override
  SaveBannerState build() => SaveBannerState.clear;

  void receive(SaveBannerState state) => this.state = state;
}
