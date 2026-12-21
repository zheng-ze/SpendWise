import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class AnalysisItem extends Equatable {
  AnalysisItem({
    required this.bucketID,
    required this.amount,
    required DateTime date,
    required this.kind,
  }) : date = startOfDayUtc(date);

  final String? bucketID;

  final Decimal amount;

  final DateTime date;
  final CategoryKind kind;

  @override
  List<Object?> get props => [bucketID, amount, date, kind];

  @override
  String toString() =>
      'AnalysisItem(bucketID: ${nullableText(bucketID)}, amount: ${decimalText(amount)}, date: $date, '
      'kind: ${kind.code})';
}
