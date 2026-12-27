enum OverviewWidgetKind {
  today('today'),
  thisMonth('thisMonth'),
  recentEntries('recentEntries'),
  topCategories('topCategories'),
  cardStatement('cardStatement'),
  comingUp('comingUp'),
  accountBalances('accountBalances'),
  spendingOverTime('spendingOverTime'),
  savingsPocket('savingsPocket'),
  budgetWatch('budgetWatch'),
  insights('insights'),
  weekSoFar('weekSoFar'),
  safeToSpend('safeToSpend'),
  paceVsUsual('paceVsUsual'),
  subscriptions('subscriptions'),
  needsAttention('needsAttention');

  new(this.code);

  final String code;

  static OverviewWidgetKind? fromCode(String code) => switch (code) {
    'today' => today,
    'thisMonth' => thisMonth,
    'recentEntries' => recentEntries,
    'topCategories' => topCategories,
    'cardStatement' => cardStatement,
    'comingUp' => comingUp,
    'accountBalances' => accountBalances,
    'spendingOverTime' => spendingOverTime,
    'savingsPocket' => savingsPocket,
    'budgetWatch' => budgetWatch,
    'insights' => insights,
    'weekSoFar' => weekSoFar,
    'safeToSpend' => safeToSpend,
    'paceVsUsual' => paceVsUsual,
    'subscriptions' => subscriptions,
    'needsAttention' => needsAttention,
    _ => null,
  };
}
