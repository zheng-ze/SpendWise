import 'dart:typed_data';

sealed class NativeScannerOutcome {
  const new();
}

class NativeScannerUnavailable extends NativeScannerOutcome {
  const new();
}

class NativeScannerCancelled extends NativeScannerOutcome {
  const new();
}

class NativeScannerCaptured extends NativeScannerOutcome {
  const new(this.bytes);

  final Uint8List bytes;
}
