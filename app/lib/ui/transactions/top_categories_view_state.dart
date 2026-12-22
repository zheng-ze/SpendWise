import 'package:decimal/decimal.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class TopCategoriesViewState {
  const new({required this.body});

  final TopCategoriesBody body;
}

sealed class TopCategoriesBody {
  const new();
}

final class TopCategoriesLoadingBody extends TopCategoriesBody {
  const new();
}

final class TopCategoriesErrorBody extends TopCategoriesBody {
  const new();
}

final class TopCategoriesCompactBody extends TopCategoriesBody {
  const new();
}

@immutable
final class TopCategoriesReadyBody extends TopCategoriesBody {
  new({
    required this.total,
    required this.sourceRevision,
    required List<TopCategoryRow> rows,
  }) : rows = List.unmodifiable(rows);

  final Decimal total;
  final int sourceRevision;
  final List<TopCategoryRow> rows;
}

@immutable
class TopCategoryRow {
  const new({
    required this.bucketID,
    required this.name,
    required this.icon,
    required this.color,
    required this.amount,
    required this.sharePercent,
  });

  final String? bucketID;
  final String name;
  final IconData icon;
  final Color color;
  final Decimal amount;
  final Decimal sharePercent;
}
