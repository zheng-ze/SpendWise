import 'package:flutter/foundation.dart';
import 'package:spendwise/ui/common/entries/entry_opener.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_args.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_screen.dart';

class CategoryDetailRoute extends AppPageRoute<void> {
  new({
    required CategoryDetailArgs args,
    required EntryOpener onEntryOpened,
    required VoidCallback onBackPressed,
  }) : super(
         builder: (_) => CategoryDetailScreen(
           args: args,
           onEntryOpened: onEntryOpened,
           onBackPressed: onBackPressed,
         ),
       );
}
