import 'dart:typed_data';

import 'package:domain/domain.dart' show Decimal;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:ocr/ocr.dart';

import 'package:spendwise/ocr/amount_extraction.dart';
import 'package:spendwise/ocr/date_extraction.dart';
import 'package:spendwise/ocr/name_extraction.dart';
import 'package:spendwise/ocr/receipt_recognizer_selection.dart';

TextRecognizer? defaultRecognizer() => selectRecognizer();

enum ReceiptScanSource { camera, gallery }

extension ReceiptScanSourceMapping on ReceiptScanSource {
  ImageSource get pickerSource => this == ReceiptScanSource.camera
      ? ImageSource.camera
      : ImageSource.gallery;
}

enum ReceiptScanStop { permissionDenied, cancelled, pickerFailed }

typedef ScanResultHandler = void Function({
  required DateTime date,
  String? name,
  Decimal? amount,
});

typedef RecognizerFactory = TextRecognizer? Function();

const _pickerStateErrorCode = 'picker_state_error';

const _accessDeniedCodes = {
  'camera_access_denied',
  'camera_access_restricted',
  'photo_access_denied',
  'photo_access_restricted',
};

Future<void> runReceiptScan({
  required ReceiptScanSource source,
  required ScanResultHandler onExtracted,
  required DateTime Function() today,
  Uint8List? preCapturedBytes,
  void Function(ReceiptScanStop stop)? onStop,
  RecognizerFactory recognizer = defaultRecognizer,
}) async {
  final bytes = preCapturedBytes ?? await _pickImage(source, onStop);
  if (bytes == null) return;

  final recognized = await _recognize(recognizer, bytes);
  onExtracted(
    name: extractName(recognized),
    amount: extractAmount(recognized),
    date: extractDate(recognized, now: today()),
  );
}

Future<Uint8List?> _pickImage(
  ReceiptScanSource source,
  void Function(ReceiptScanStop stop)? onStop,
) async {
  final XFile? picked;
  try {
    final launch = Future.sync(
      () => ImagePicker().pickImage(source: source.pickerSource),
    );
    picked = await launch.onError<StateError>(
      (_, _) => throw PlatformException(code: _pickerStateErrorCode),
    );
  } on PlatformException catch (error) {
    final denied = _accessDeniedCodes.contains(error.code);
    onStop?.call(
      denied ? ReceiptScanStop.permissionDenied : ReceiptScanStop.pickerFailed,
    );
    return null;
  }

  if (picked == null) {
    onStop?.call(ReceiptScanStop.cancelled);
    return null;
  }

  final bytes = await picked.readAsBytes();
  return bytes;
}

Future<RecognizedText> _recognize(
  RecognizerFactory factory,
  Uint8List bytes,
) async {
  final recognizer = factory();
  if (recognizer == null) return RecognizedText(const []);

  try {
    return await recognizer.recognize(RecognizableImage(bytes));
  } on TextRecognitionFailure {
    return RecognizedText(const []);
  } finally {
    await recognizer.dispose();
  }
}
