import 'dart:typed_data';

abstract interface class ImportFilePicker {
  Future<Uint8List?> pick();
}
