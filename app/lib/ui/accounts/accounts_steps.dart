sealed class AccountsStep {}

class AccountFormRequested extends AccountsStep {}

class SourceEditRequested extends AccountsStep {
  SourceEditRequested(this.holderId);

  final String holderId;
}

class AccountOpened extends AccountsStep {
  AccountOpened(this.title, this.scopeIDs);

  final String title;
  final Set<String> scopeIDs;
}

class AccountAloneOpened extends AccountsStep {
  AccountAloneOpened(this.title, this.scopeIDs);

  final String title;
  final Set<String> scopeIDs;
}

class PocketOpened extends AccountsStep {
  PocketOpened(this.title, this.scopeIDs);

  final String title;
  final Set<String> scopeIDs;
}
