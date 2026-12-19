import 'dart:typed_data';

sealed class NativeScannerOutcome {
  const NativeScannerOutcome();
}

class NativeScannerUnavailable extends NativeScannerOutcome {
  const NativeScannerUnavailable();
}

class NativeScannerCancelled extends NativeScannerOutcome {
  const NativeScannerCancelled();
}

class NativeScannerCaptured extends NativeScannerOutcome {
  const NativeScannerCaptured(this.bytes);

  final Uint8List bytes;
}
