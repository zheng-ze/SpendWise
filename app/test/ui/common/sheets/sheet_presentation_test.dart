import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/sheet_presentation.dart';

import '../../../support/layout_mode_label.dart';

const Map<LayoutMode, AppSheetPresentation> _expectedPresentations = {
  LayoutMode.phone: AppSheetPresentation.phone,
  LayoutMode.open: AppSheetPresentation.open,
  LayoutMode.desktop: AppSheetPresentation.desktop,
};

String _sheetPresentationLabel(AppSheetPresentation presentation) =>
    switch (presentation) {
      AppSheetPresentation.phone => 'phone',
      AppSheetPresentation.open => 'open',
      AppSheetPresentation.desktop => 'desktop',
    };

void main() {
  group('sheetPresentationForMode', () {
    for (final entry in _expectedPresentations.entries) {
      test(
        'maps ${layoutModeLabel(entry.key)} to ${_sheetPresentationLabel(entry.value)}',
        () {
          expect(sheetPresentationForMode(entry.key), entry.value);
        },
      );
    }

    test('maps no scope to phone', () {
      expect(sheetPresentationForMode(null), AppSheetPresentation.phone);
    });
  });
}
