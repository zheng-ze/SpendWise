import 'package:spendwise/settings/chart_colours.dart';

typedef BreakdownPreferences = ({
  BreakdownChart chart,
  BreakdownLevel level,
  ChartColours colours,
});

enum BreakdownChart {
  donut('donut'),
  categoryMap('categoryMap');

  new(this.code);

  final String code;

  static BreakdownChart fromCode(String? code) => switch (code) {
    'donut' => donut,
    'categoryMap' => categoryMap,
    _ => donut,
  };
}

enum BreakdownLevel {
  categories('categories'),
  subcategories('subcategories');

  new(this.code);

  final String code;

  static BreakdownLevel fromCode(String? code) => switch (code) {
    'categories' => categories,
    'subcategories' => subcategories,
    _ => categories,
  };
}
