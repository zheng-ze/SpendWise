import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/transactions/entry/entry_form_view_model.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

class ReceiptScanStopHost extends ConsumerWidget {
  const ReceiptScanStopHost({super.key, required this.formKey});

  final String? formKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(entryFormViewModelProvider(formKey), (previous, next) {
      final stop = next.value?.scanStop;
      if (stop == null) return;
      if (previous?.value?.scanStop == stop) return;
      _showStopMessage(context, stop);
      final controller = ref.read(entryFormViewModelProvider(formKey).notifier);
      controller.clearScanStop();
    });
    return const SizedBox.shrink();
  }

  void _showStopMessage(BuildContext context, ReceiptScanStop stop) {
    final message = switch (stop) {
      ReceiptScanStop.permissionDenied =>
        'Camera or photo library access was denied.',
      ReceiptScanStop.pickerFailed =>
        'The camera or photo library could not be opened. '
            'Enter the receipt details by hand.',
      ReceiptScanStop.cancelled => null,
    };
    if (message == null) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
