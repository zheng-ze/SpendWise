import 'package:flutter/foundation.dart';
import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_args.dart';
import 'package:spendwise/ui/stats/category_detail/category_detail_screen.dart';

class CategoryDetailRoute extends AppPageRoute<void> {
  CategoryDetailRoute({
    required CategoryDetailArgs args,
    required VoidCallback onBackPressed,
  }) : super(
         builder: (_) =>
             CategoryDetailScreen(args: args, onBackPressed: onBackPressed),
       );
}
