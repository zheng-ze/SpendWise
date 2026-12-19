import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ocr/receipt_recognizer_selection.dart';

final receiptRowAvailableProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  if (!receiptTextReadingSupported()) return false;
  return ref.watch(scanStripEnabledProvider.future);
});
