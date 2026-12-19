import 'package:spendwise/ui/common/navigation/app_page_route.dart';
import 'package:spendwise/ui/settings/category/category_list_screen.dart';
import 'package:spendwise/ui/settings/recycle_bin/recycle_bin_screen.dart';

class CategoryListRoute extends AppPageRoute<void> {
  CategoryListRoute() : super(builder: (_) => const CategoryListScreen());
}

class RecycleBinRoute extends AppPageRoute<void> {
  RecycleBinRoute() : super(builder: (_) => const RecycleBinScreen());
}
