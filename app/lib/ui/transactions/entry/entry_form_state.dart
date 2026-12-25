import 'package:domain/domain.dart';

import 'package:spendwise/ui/transactions/entry/entry_draft.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

export 'package:spendwise/ui/transactions/entry/entry_draft.dart';

class EntryFormViewState {
  const new({
    required this.draft,
    this.error,
    this.scanning = false,
    this.scanStop,
    this.dismissed = false,
  });

  final EntryDraft draft;

  final LedgerError? error;

  final bool scanning;

  final ReceiptScanStop? scanStop;

  final bool dismissed;

  EntryFormViewState copyWith({
    EntryDraft? draft,
    LedgerError? Function()? error,
    bool? scanning,
    ReceiptScanStop? Function()? scanStop,
    bool? dismissed,
  }) {
    return EntryFormViewState(
      draft: draft ?? this.draft,
      error: error == null ? this.error : error(),
      scanning: scanning ?? this.scanning,
      scanStop: scanStop == null ? this.scanStop : scanStop(),
      dismissed: dismissed ?? this.dismissed,
    );
  }
}
