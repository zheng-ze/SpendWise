import 'package:ocr/ocr.dart';
import 'package:spendwise/boot/platform_info.dart';
import 'package:spendwise/ocr/platform_adapter_selection.dart';

const _documentScannerChannelName = 'spendwise/document_scanner';

Future<DocumentScannerChannel?> selectDocumentScanner({
  PlatformInfo? platform,
  Future<bool> Function()? isAndroidScannerEligible,
}) async {
  final info = platform ?? PlatformInfo.current();
  if (info.isIOS) return DocumentScannerChannel(_documentScannerChannelName);

  if (!info.isAndroid) return null;

  final eligible =
      await (isAndroidScannerEligible ?? _isAndroidScannerAvailable)();
  return selectPlatformAdapter<DocumentScannerChannel>(
    <DocumentScannerChannel? Function()>[
      if (eligible)
        () => DocumentScannerChannel(_documentScannerChannelName)
      else
        () => null,
    ],
  );
}

Future<bool> _isAndroidScannerAvailable() {
  return DocumentScannerChannel(_documentScannerChannelName).isAvailable();
}
