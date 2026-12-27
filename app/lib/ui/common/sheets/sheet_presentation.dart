import 'package:flutter/widgets.dart';
import 'package:spendwise/ui/common/layout/layout_mode.dart';
import 'package:spendwise/ui/common/layout/layout_mode_scope.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';

AppSheetPresentation sheetPresentationForMode(LayoutMode mode) =>
    switch (mode) {
      LayoutMode.phone => AppSheetPresentation.phone,
      LayoutMode.open => AppSheetPresentation.open,
      LayoutMode.desktop => AppSheetPresentation.desktop,
    };

AppSheetPresentation sheetPresentationOf(BuildContext context) =>
    sheetPresentationForMode(
      LayoutModeScope.maybeOf(context) ?? LayoutMode.phone,
    );
