import 'package:domain/domain.dart';

String accountTypeLabel(AccountType type) => switch (type) {
  AccountType.cash => 'Cash',
  AccountType.checking => 'Checking',
  AccountType.savings => 'Savings',
  AccountType.card => 'Card',
  AccountType.prepaid => 'Prepaid',
  AccountType.investment => 'Investment',
  AccountType.insurance => 'Insurance',
  AccountType.other => 'Other',
  AccountType.loan => 'Loan',
  AccountType.overdraft => 'Overdraft',
};
