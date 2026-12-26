import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/app_bindings.dart';
import 'package:spendwise/boot/import_providers.dart';
import 'package:spendwise/import/import_file_picker_service.dart';

const _channel = MethodChannel('plugins.flutter.io/file_selector');

void _answerWith(List<String>? paths) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(_channel, (call) async => paths);
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the provider supplies the file selector picker', () {
    final container = ProviderContainer.test(overrides: appBindings());
    final picker = container.read(importFilePickerProvider);
    expect(picker, isA<FileSelectorImportFilePicker>());
  });

  test('a cancelled selection picks nothing', () async {
    _answerWith(null);
    final picked = await const FileSelectorImportFilePicker().pick();
    expect(picked, isNull);
  });

  test('a chosen workbook is read as bytes', () async {
    final directory = Directory.systemTemp.createTempSync('picker');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/book.xlsx');
    await file.writeAsBytes(Uint8List.fromList([1, 2, 3]));
    _answerWith([file.path]);

    final picked = await const FileSelectorImportFilePicker().pick();

    expect(picked, [1, 2, 3]);
  });
}
