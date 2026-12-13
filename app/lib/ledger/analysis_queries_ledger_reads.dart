part of 'analysis_queries.dart';

// MARK: - Register

mixin _AnalysisLedgerReads on AnalysisQueriesBase {
  AnalysisQueryResult<List<RegisterDay>> readRegisterDays({
    required DateRange window,
    Set<String>? sourceIDs,
    EntryKind? kind,
  }) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final identity =
        'register|${start.toIso8601String()}|${end.toIso8601String()}|'
        '${_scopeIdentity(sourceIDs)}|${kind?.name ?? 'any'}';
    return _readLedgerOnly<List<RegisterDay>>(
      identity,
      '$identity|${_ledger.revision}',
      () => registerDays(
        ledger: _ledger.state,
        window: window,
        sourceIDs: sourceIDs,
        kind: kind,
      ),
    );
  }

  AnalysisQueryResult<List<BiggestEntry>> readBiggestEntries({
    required DateRange window,
  }) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final identity =
        'biggest-entries|${start.toIso8601String()}|${end.toIso8601String()}';
    return _readLedgerOnly<List<BiggestEntry>>(
      identity,
      '$identity|${_ledger.revision}',
      () => biggestEntries(ledger: _ledger.state, window: window),
    );
  }

  AnalysisQueryResult<ByAccount> readByAccount({required DateRange window}) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final identity =
        'by-account|${start.toIso8601String()}|${end.toIso8601String()}';
    return _readLedgerOnly<ByAccount>(
      identity,
      '$identity|${_ledger.revision}',
      () => byAccount(ledger: _ledger.state, window: window),
    );
  }

  AnalysisQueryResult<List<EntryRecord>> readRecent({
    int limit = 4,
    Set<String>? sourceIDs,
  }) {
    final identity = 'recent|$limit|${_scopeIdentity(sourceIDs)}';
    return _readLedgerOnly<List<EntryRecord>>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => recentEntries(
        ledger: _ledger.state,
        today: _today,
        limit: limit,
        sourceIDs: sourceIDs,
      ),
    );
  }

  AnalysisQueryResult<List<UpcomingItem>> readUpcoming({
    DateRange? window,
    Set<String>? sourceIDs,
  }) {
    final resolved =
        window ?? DateRange(_today, _today.add(const Duration(days: 42)));
    final start = startOfDayUtc(resolved.start);
    final end = startOfDayUtc(resolved.end);
    final identity =
        'upcoming|${start.toIso8601String()}|${end.toIso8601String()}|'
        '${_scopeIdentity(sourceIDs)}';
    return _readLedgerOnly<List<UpcomingItem>>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => upcomingItems(
        ledger: _ledger.state,
        today: _today,
        window: resolved,
        sourceIDs: sourceIDs,
      ),
    );
  }

  // MARK: - Search

  AnalysisQueryResult<List<SearchMonth>> readSearch({
    required String query,
    DateRange? window,
    Set<String>? sourceIDs,
    EntryKind? kind,
  }) {
    final needle = query.trim().toLowerCase();
    final range = window == null
        ? 'any'
        : '${startOfDayUtc(window.start).toIso8601String()}|'
              '${startOfDayUtc(window.end).toIso8601String()}';
    final identity =
        'search|$needle|$range|${_scopeIdentity(sourceIDs)}|'
        '${kind?.name ?? 'any'}';
    return _readLedgerOnly<List<SearchMonth>>(
      identity,
      '$identity|${_ledger.revision}',
      () => searchEntries(
        ledger: _ledger.state,
        query: query,
        window: window,
        sourceIDs: sourceIDs,
        kind: kind,
      ),
    );
  }

  // MARK: - Calendar

  AnalysisQueryResult<List<CalendarDay>> readCalendarDays({
    required DateRange window,
    Set<String>? sourceIDs,
  }) {
    final start = startOfDayUtc(window.start);
    final end = startOfDayUtc(window.end);
    final identity =
        'calendar|${start.toIso8601String()}|${end.toIso8601String()}|'
        '${_scopeIdentity(sourceIDs)}';
    return _readLedgerOnly<List<CalendarDay>>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => calendarDays(
        ledger: _ledger.state,
        today: _today,
        window: window,
        sourceIDs: sourceIDs,
      ),
    );
  }

  // MARK: - Statements

  AnalysisQueryResult<CardStatement?> readCardStatement({
    required String accountID,
  }) {
    final id = normalizedID(accountID);
    final identity = 'card|$id';
    return _readLedgerOnly<CardStatement?>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => cardStatement(ledger: _ledger.state, accountID: id, today: _today),
    );
  }

  AnalysisQueryResult<List<PayableCard>> readPayableCards() {
    const identity = 'payable-cards';
    return _readLedgerOnly<List<PayableCard>>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => payableCards(ledger: _ledger.state, today: _today),
    );
  }

  AnalysisQueryResult<SafeToSpend> readSafeToSpend() {
    const identity = 'safe-to-spend';
    return _readLedgerOnly<SafeToSpend>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => safeToSpend(ledger: _ledger.state, today: _today),
    );
  }

  AnalysisQueryResult<PlansCashFlow> readPlansCashFlow() {
    const identity = 'plans-cash-flow';
    return _readLedgerOnly<PlansCashFlow>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => plansCashFlow(ledger: _ledger.state, today: _today),
    );
  }

  AnalysisQueryResult<NetWorthSeries> readNetWorthSeries() {
    const identity = 'net-worth-series';
    return _readLedgerOnly<NetWorthSeries>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => netWorthSeries(ledger: _ledger.state, today: _today),
    );
  }

  AnalysisQueryResult<Subscriptions> readSubscriptions() {
    const identity = 'subscriptions';
    return _readLedgerOnly<Subscriptions>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => subscriptions(ledger: _ledger.state, today: _today),
    );
  }

  AnalysisQueryResult<DateTime?> readFirstRecordMonth() {
    const identity = 'first-record-month';
    return _readLedgerOnly<DateTime?>(
      identity,
      '$identity|${_ledger.revision}',
      () => firstRecordMonth(_ledger.state),
    );
  }

  // MARK: - Completeness

  AnalysisQueryResult<PeriodCompletenessResult> readMonthCompleteness({
    required DateTime month,
  }) {
    final window = monthWindow(month);
    final identity = 'month-completeness|${window.start.toIso8601String()}';
    return _readLedgerOnly<PeriodCompletenessResult>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => _completeness(window),
    );
  }

  AnalysisQueryResult<PeriodCompletenessResult> readWeekCompleteness({
    required DateTime containingDay,
  }) {
    final window = weekWindow(containingDay);
    final identity = 'week-completeness|${window.start.toIso8601String()}';
    return _readLedgerOnly<PeriodCompletenessResult>(
      identity,
      '$identity|${_today.toIso8601String()}|${_ledger.revision}',
      () => _completeness(window),
    );
  }
}
