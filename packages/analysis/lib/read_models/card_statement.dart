import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class CardStatement extends Equatable {
  CardStatement({
    required String accountID,
    required this.currentCycle,
    required this.nextCut,
    required this.cycleAmount,
    required this.payable,
  }) : accountID = normalizedID(accountID);

  final String accountID;
  final DateRange currentCycle;
  final DateTime nextCut;
  final Decimal cycleAmount;
  final Decimal payable;

  @override
  List<Object?> get props => [
    accountID,
    currentCycle,
    nextCut,
    cycleAmount,
    payable,
  ];

  @override
  String toString() =>
      'CardStatement(accountID: $accountID, currentCycle: $currentCycle, '
      'nextCut: $nextCut, cycleAmount: ${decimalText(cycleAmount)}, payable: ${decimalText(payable)})';
}
