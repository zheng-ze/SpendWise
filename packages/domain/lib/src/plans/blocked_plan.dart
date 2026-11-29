import 'package:meta/meta.dart';

enum PlanBlockCause {
  zeroAmount,
  categoryInBin,
  categoryUnavailable,
  categoryKindMismatch,
  holderInBin,
  holderUnavailable,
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
      'BlockedPlan($planID, $firstMissed, $missedCount, $cause, $referenceID, $restoreID)';
}
