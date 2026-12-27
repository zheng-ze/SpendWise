import 'package:flutter/foundation.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/stats/trends_flow.dart';

class TrendsRoute extends AppPageRoute<void> {
  new({required VoidCallback onEnded, required EntryOpener onEntryOpened})
    : super(
        builder: (_) =>
            TrendsFlow(onEnded: onEnded, onEntryOpened: onEntryOpened),
      );
}
