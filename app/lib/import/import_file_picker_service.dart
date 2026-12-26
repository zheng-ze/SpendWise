import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:spendwise/boot/import_file_picker.dart';

const excelWorkbookTypeGroup = XTypeGroup(
  label: 'Excel workbook',
  extensions: ['xlsx'],
  mimeTypes: [
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ],
  uniformTypeIdentifiers: ['org.openxmlformats.spreadsheetml.sheet'],
);

class FileSelectorImportFilePicker implements ImportFilePicker {
  const new();

  @override
  Future<Uint8List?> pick() async {
    final file = await openFile(
      acceptedTypeGroups: const [excelWorkbookTypeGroup],
    );
    if (file == null) {
      return null;
    }
    final bytes = await file.readAsBytes();
    return bytes;
  }
}
