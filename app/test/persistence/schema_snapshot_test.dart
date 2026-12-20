import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';

const _snapshotDirectory = 'drift_schemas';
const _tableType = 'table';

typedef _Columns = Map<String, bool>;

Map<String, Object?> _object(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Object?> _list(Object? value) => value is List<Object?> ? value : const [];

_Columns _snapshotColumns(Object? table) => {
  for (final column in _list(_object(table)['columns']))
    '${_object(column)['name']}': _object(column)['nullable'] == true,
};

Map<String, _Columns> _snapshotTables(int version) {
  final file = File('$_snapshotDirectory/drift_schema_v$version.json');
  final snapshot = _object(jsonDecode(file.readAsStringSync()));
  final tables = [
    for (final entity in _list(snapshot['entities']))
      if (_object(entity)['type'] == _tableType)
        _object(_object(entity)['data']),
  ];
  return {
    for (final table in tables) '${table['name']}': _snapshotColumns(table),
  };
}

_Columns _liveColumns(TableInfo<Table, dynamic> table) => {
  for (final column in table.$columns) column.name: column.$nullable,
};

Map<String, _Columns> _liveTables(LedgerDatabase db) => {
  for (final table in db.allTables) table.actualTableName: _liveColumns(table),
};

void main() {
  late LedgerDatabase db;

  setUp(() => db = LedgerDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('the current schema matches the snapshot of its version', () {
    expect(_liveTables(db), _snapshotTables(db.schemaVersion));
  });
}
