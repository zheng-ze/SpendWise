import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:spendwise/persistence/store/ledger_store.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';
import 'package:spendwise/ui/transactions/receipt_scan/receipt_scan_flow.dart';

import 'pump_app.dart';
import 'recording_ledger_store.dart';

String shellModeLabel(ShellLayoutMode mode) => switch (mode) {
  ShellLayoutMode.phone => 'phone',
  ShellLayoutMode.open => 'open',
  ShellLayoutMode.desktop => 'desktop',
};

String sheetPresentationLabel(AppSheetPresentation presentation) =>
    switch (presentation) {
      AppSheetPresentation.phone => 'phone',
      AppSheetPresentation.open => 'open',
      AppSheetPresentation.desktop => 'desktop',
    };

String paritySizeLabel(ParitySize size) => switch (size) {
  ParitySize.phone => 'phone',
  ParitySize.compact => 'compact',
  ParitySize.desktop => 'desktop',
  ParitySize.desktopNarrow => 'desktopNarrow',
};

String saveBannerLabel(SaveBannerState state) => switch (state) {
  SaveBannerState.clear => 'clear',
  SaveBannerState.retrying => 'retrying',
  SaveBannerState.failedWillRetry => 'failedWillRetry',
};

String storeCallLabel(StoreCall call) => switch (call) {
  StoreCall.setErrorHandler => 'SetErrorHandler',
  StoreCall.seedIfFirstLaunch => 'SeedIfFirstLaunch',
  StoreCall.load => 'Load',
  StoreCall.start => 'Start',
  StoreCall.flushNow => 'FlushNow',
};

String receiptScanSourceLabel(ReceiptScanSource source) => switch (source) {
  ReceiptScanSource.camera => 'camera',
  ReceiptScanSource.gallery => 'gallery',
};

String periodModeLabel(AnalysisPeriodMode mode) => switch (mode) {
  AnalysisPeriodMode.month => 'month',
  AnalysisPeriodMode.year => 'year',
};
