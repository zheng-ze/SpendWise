import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/ui/common/sheets/app_sheet.dart';

import 'sheet_contract.dart';

const phoneTallSize = Size(320, 760);
const phoneShortSize = Size(320, 560);
const desktopSize = Size(1000, 800);

class PickerOpener<T> {
  Future<T?>? pending;
  bool completed = false;
  T? result;
}

Future<PickerOpener<T>> openPicker<T>(
  WidgetTester tester, {
  required Size size,
  List<Override> overrides = const [],
  required Future<T?> Function(BuildContext context) open,
}) async {
  useSheetSize(tester, size);
  final opener = PickerOpener<T>();
  final launcher = Builder(
    builder: (context) => TextButton(
      onPressed: () {
        final pending = open(context);
        opener.pending = pending;
        unawaited(
          pending.then((value) {
            opener.completed = true;
            opener.result = value;
          }),
        );
      },
      child: const Text('open picker'),
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: Scaffold(body: launcher)),
    ),
  );
  await tester.tap(find.text('open picker'));
  await tester.pumpAndSettle();
  return opener;
}

AppSheetPresentation Function(BuildContext) presentationFor(Size size) {
  final presentation = size == desktopSize
      ? AppSheetPresentation.desktop
      : AppSheetPresentation.phone;
  return (_) => presentation;
}
