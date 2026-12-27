import 'package:spendwise/boot/save_banner_state.dart';

String saveBannerLabel(SaveBannerState state) => switch (state) {
  SaveBannerState.clear => 'clear',
  SaveBannerState.retrying => 'retrying',
  SaveBannerState.failedWillRetry => 'failedWillRetry',
};
