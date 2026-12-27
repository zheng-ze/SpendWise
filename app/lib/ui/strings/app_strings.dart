const settingsScanStripTitle = 'Show scan/upload on new entry';
const settingsCurrencyTitle = 'Currency';
const settingsCurrencySubtitle = 'Amounts display in Singapore dollars';
const settingsCurrencyCode = 'SGD';

const shellCloseLabel = 'Close';

const deleteCancelLabel = 'Cancel';
const deleteConfirmLabel = 'Delete';

String deleteTitle(String itemName) => 'Delete $itemName?';

const datePickerDoneLabel = 'Done';
const datePickerTodayLabel = 'Today';

const accountTypeFieldLabel = 'Type';

const formSaveLabel = 'Save';

const statementDayFieldLabel = 'Statement Day';
const statementDayUnsetLabel = 'Select';

const numberPadDecimalLabel = '.';
const numberPadDecimalSemanticsLabel = 'Decimal point';
const numberPadBackspaceSemanticsLabel = 'Backspace';

const accountsEmptyTitle = 'No accounts yet';

const sourceTransfersInTitle = 'Transfers in count as expenses';
const sourceTransfersInSubtitle =
    'When on, money transferred into this holder is treated as '
    'spending in analysis.';
const sourceNetWorthTitle = 'Include in net worth';

const accountKindAccountLabel = 'Account';
const accountKindSubpocketLabel = 'Subpocket';

const moneyHeaderTitle = 'Money';

const budgetsSpentSoFarCaption = 'Spent so far';
const budgetsMostUsedFirstCaption = 'Most used first';

String nextPlanSentence({
  required String name,
  required String date,
  required String amount,
}) => 'Next plan: $name on $date, $amount.';
