import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/ocr/receipt_recognizer_selection.dart';

final Provider<bool> receiptRowAvailableProvider = Provider.autoDispose<bool>((
  ref,
) {
  final platform = ref.watch(platformInfoProvider);
  if (!receiptTextReadingSupported(platform: platform)) return false;
  return ref.watch(scanStripEnabledProvider);
});
