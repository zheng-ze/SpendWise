import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:integration_test/integration_test.dart';

import 'report_keys.dart';

final _unsafeCharacters = RegExp('[^A-Za-z0-9]+');

Future<void> captureFailure(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  try {
    final png = await _renderScreen(binding);
    if (png == null) return;
    final report = binding.reportData ??= <String, dynamic>{};
    final shots = report.putIfAbsent(
      screenshotsKey,
      () => <String, dynamic>{},
    ) as Map<String, dynamic>;
    shots[name.replaceAll(_unsafeCharacters, '-')] = base64Encode(png);
  } on Exception catch (error, stackTrace) {
    FlutterError.dumpErrorToConsole(
      FlutterErrorDetails(exception: error, stack: stackTrace),
    );
  }
}

Future<Uint8List?> _renderScreen(
  IntegrationTestWidgetsFlutterBinding binding,
) async {
  final view = binding.renderViews.first;
  final layer = view.debugLayer;
  if (layer is! OffsetLayer) return null;
  final image = await layer.toImage(view.paintBounds);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data?.buffer.asUint8List();
}
