import 'package:domain/src/nullable_text.dart';
import 'package:domain/src/unknown_code.dart';
import 'package:meta/meta.dart';

enum PlanBlockCause {
  zeroAmount(0),
  categoryInBin(1),
  categoryUnavailable(2),
  categoryKindMismatch(3),
  holderInBin(4),
  holderUnavailable(5);

  const PlanBlockCause(this.code);

  final int code;

  static PlanBlockCause fromCode(int code) {
    return switch (code) {
      0 => zeroAmount,
      1 => categoryInBin,
      2 => categoryUnavailable,
      3 => categoryKindMismatch,
      4 => holderInBin,
      5 => holderUnavailable,
      _ => throw UnknownCode(code, 'PlanBlockCause'),
    };
  }
}

@immutable
class BlockedPlan {
  const BlockedPlan({
    required this.planID,
    required this.firstMissed,
    required this.missedCount,
    required this.cause,
    this.referenceID,
    this.restoreID,
  });

  final String planID;
  final DateTime firstMissed;
  final int missedCount;
  final PlanBlockCause cause;
  final String? referenceID;
  final String? restoreID;

  @override
  bool operator ==(Object other) =>
      other is BlockedPlan &&
      other.planID == planID &&
      other.firstMissed == firstMissed &&
      other.missedCount == missedCount &&
      other.cause == cause &&
      other.referenceID == referenceID &&
      other.restoreID == restoreID;

  @override
  int get hashCode => Object.hash(
    planID,
    firstMissed,
    missedCount,
    cause,
    referenceID,
    restoreID,
  );

  @override
  String toString() =>
      'BlockedPlan($planID, $firstMissed, $missedCount, ${cause.code}, ${nullableText(referenceID)}, ${nullableText(restoreID)})';
}
