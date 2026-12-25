class FailureTracker {
  var _hasFailed = false;

  bool get hasFailed => _hasFailed;

  void track(void Function() body) {
    var passed = false;
    try {
      body();
      passed = true;
    } finally {
      _hasFailed = _hasFailed || !passed;
    }
  }
}
