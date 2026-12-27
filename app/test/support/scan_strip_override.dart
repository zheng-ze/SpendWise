import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';

final Override scanStripShownOverride = scanStripEnabledProvider
    .overrideWithValue(true);
