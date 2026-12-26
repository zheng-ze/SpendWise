import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ocr/document_scanner_selection.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_native_scanner.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

class ReceiptOrchestrationState {
  const new({this.scanning = false, this.scanStop});

  final bool scanning;

  final ReceiptScanStop? scanStop;

  ReceiptOrchestrationState copyWith({
    bool? scanning,
    ReceiptScanStop? Function()? scanStop,
  }) {
    return ReceiptOrchestrationState(
      scanning: scanning ?? this.scanning,
      scanStop: scanStop == null ? this.scanStop : scanStop(),
    );
  }
}

class ReceiptEntryCoordinator extends Notifier<ReceiptOrchestrationState> {
  new([this.entryId]);

  final String? entryId;

  @override
  ReceiptOrchestrationState build() => const ReceiptOrchestrationState();

  Future<void> requestScan(
    ReceiptScanSource source, {
    required ScanResultHandler onPrefill,
    Uint8List? preCapturedBytes,
  }) async {
    unawaited(_runScan(source, preCapturedBytes, onPrefill));
  }

  Future<void> applyCroppedDocument(
    Uint8List bytes, {
    required ScanResultHandler onPrefill,
  }) {
    return requestScan(
      ReceiptScanSource.gallery,
      preCapturedBytes: bytes,
      onPrefill: onPrefill,
    );
  }

  void clearScanStop() => state = state.copyWith(scanStop: () => null);

  Future<void> _runScan(
    ReceiptScanSource source,
    Uint8List? preCapturedBytes,
    ScanResultHandler onPrefill,
  ) async {
    final initiatingRef = ref;
    final guardedPrefill = _whileMounted(initiatingRef, onPrefill);
    final scanStartedOn = initiatingRef.read(todayProvider);
    DateTime today() => initiatingRef.mounted
        ? initiatingRef.read(todayProvider)
        : scanStartedOn;
    state = state.copyWith(scanning: true);
    ReceiptScanStop? stop;
    try {
      if (source == ReceiptScanSource.camera && preCapturedBytes == null) {
        final capture = await _captureWithNativeScanner();
        switch (capture) {
          case NativeScannerCancelled():
            return;
          case NativeScannerCaptured(:final bytes):
            await runReceiptScan(
              source: source,
              preCapturedBytes: bytes,
              onExtracted: guardedPrefill,
              today: today,
              onStop: (value) => stop = value,
            );
            return;
          case NativeScannerUnavailable():
            break;
        }
      }

      await runReceiptScan(
        source: source,
        preCapturedBytes: preCapturedBytes,
        onExtracted: guardedPrefill,
        today: today,
        onStop: (value) => stop = value,
      );
    } finally {
      if (initiatingRef.mounted) {
        state = state.copyWith(scanning: false, scanStop: () => stop);
      }
    }
  }

  ScanResultHandler _whileMounted(
    Ref initiatingRef,
    ScanResultHandler handler,
  ) {
    return ({required date, name, amount}) {
      if (initiatingRef.mounted) {
        handler(name: name, amount: amount, date: date);
      }
    };
  }

  Future<NativeScannerOutcome> _captureWithNativeScanner() async {
    final scanner = await selectDocumentScanner();
    if (scanner == null) return const NativeScannerUnavailable();

    Uint8List? bytes;
    try {
      bytes = await scanner.scanDocument();
    } on PlatformException {
      return const NativeScannerUnavailable();
    }

    return bytes == null
        ? const NativeScannerCancelled()
        : NativeScannerCaptured(bytes);
  }
}

final NotifierProviderFamily<
  ReceiptEntryCoordinator,
  ReceiptOrchestrationState,
  String?
>
receiptEntryCoordinatorProvider = NotifierProvider.autoDispose
    .family<ReceiptEntryCoordinator, ReceiptOrchestrationState, String?>(
      ReceiptEntryCoordinator.new,
    );
