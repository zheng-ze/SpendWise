sealed class AccountsStep;

class AccountFormRequested extends AccountsStep;

class SourceEditRequested extends AccountsStep {
  new(this.holderId);

  final String holderId;
}

class AccountOpened extends AccountsStep {
  new(this.title, this.scopeIDs);

  final String title;
  final Set<String> scopeIDs;
}

class AccountAloneOpened extends AccountsStep {
  new(this.title, this.scopeIDs);

  final String title;
  final Set<String> scopeIDs;
}

class PocketOpened extends AccountsStep {
  new(this.title, this.scopeIDs);

  final String title;
  final Set<String> scopeIDs;
}
