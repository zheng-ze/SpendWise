import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ocr/receipt_recognizer_selection.dart';
import 'package:spendwise/settings/settings_providers.dart';

// MARK: - Providers

final receiptRowAvailableProvider = FutureProvider<bool>((ref) async {
  if (!receiptTextReadingSupported()) return false;
  return ref.watch(scanStripEnabledProvider.future);
});
