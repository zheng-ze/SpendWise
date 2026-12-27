import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/boot/scan_strip_enabled_provider.dart';
import 'package:spendwise/ocr/receipt_recognizer_selection.dart';

final FutureProvider<bool> receiptRowAvailableProvider =
    FutureProvider.autoDispose<bool>((ref) async {
      final platform = ref.watch(platformInfoProvider);
      if (!receiptTextReadingSupported(platform: platform)) return false;
      return await ref.watch(scanStripEnabledProvider.future);
    });
