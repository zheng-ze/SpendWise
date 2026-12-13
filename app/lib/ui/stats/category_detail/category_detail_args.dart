import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class CategoryDetailArgs extends Equatable {
  const CategoryDetailArgs({
    required this.mainID,
    required this.kind,
    required this.isYearRange,
    required this.initialDate,
  });

  final String mainID;
  final CategoryKind kind;
  final bool isYearRange;
  final DateTime initialDate;

  @override
  List<Object?> get props => [mainID, kind, isYearRange, initialDate];
}
