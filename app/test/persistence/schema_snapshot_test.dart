import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/persistence/database/ledger_database.dart';

const _snapshotDirectory = 'drift_schemas';
const _tableType = 'table';

final _customExpression = RegExp(r"^const CustomExpression\('(.*)'\)$");

typedef _Json = Map<String, Object?>;

_Json _object(Object? value) => value is _Json ? value : const {};

List<Object?> _list(Object? value) => value is List<Object?> ? value : const [];

List<String> _sortedNames(Iterable<Object?> names) =>
    [for (final name in names) '$name']..sort();

String _snapshotDefinition(GenerationContext context, _Json column) {
  final sqlType = DriftSqlType.values
      .byName('${column['moor_type']}')
      .sqlTypeName(context);
  final head = '"${column['name']}" $sqlType';
  final custom = column['customConstraints'];
  if (custom is String) return custom.isEmpty ? head : '$head $custom';
  final nullability = column['nullable'] == true ? 'NULL' : 'NOT NULL';
  final constraints = column['defaultConstraints'];
  return [
    head,
    nullability,
    ?_snapshotDefault(column['default_dart']),
    if (constraints is String) constraints,
  ].join(' ');
}

String? _snapshotDefault(Object? defaultDart) {
  final literal = _customExpression.firstMatch('$defaultDart')?.group(1);
  return literal == null ? null : 'DEFAULT $literal';
}

_Json _snapshotTable(LedgerDatabase db, _Json table) => {
  'withoutRowId': table['without_rowid'] == true,
  'primaryKey': _sortedNames(_list(table['explicit_pk'])),
  'columns': {
    for (final column in _list(table['columns']).map(_object))
      '${column['name']}': _snapshotDefinition(
        GenerationContext.fromDb(db),
        column,
      ),
  },
};

_Json _loadSnapshot(int version) {
  final file = File('$_snapshotDirectory/drift_schema_v$version.json');
  return _object(jsonDecode(file.readAsStringSync()));
}

Map<String, _Json> _snapshotTables(LedgerDatabase db, _Json snapshot) => {
  for (final entity in _list(snapshot['entities']).map(_object))
    if (entity['type'] == _tableType)
      '${_object(entity['data'])['name']}': _snapshotTable(
        db,
        _object(entity['data']),
      ),
};

_Json _table(_Json snapshot, String name) =>
    _list(snapshot['entities'])
        .map((entity) => _object(_object(entity)['data']))
        .firstWhere((table) => table['name'] == name);

_Json _column(_Json snapshot, String table, String name) =>
    _list(_table(snapshot, table)['columns'])
        .map(_object)
        .firstWhere((column) => column['name'] == name);

String _liveDefinition(LedgerDatabase db, GeneratedColumn<Object> column) {
  final context = GenerationContext.fromDb(db);
  column.writeColumnDefinition(context);
  return context.buffer.toString();
}

_Json _liveTable(LedgerDatabase db, TableInfo<Table, dynamic> table) => {
  'withoutRowId': table.withoutRowId,
  'primaryKey': _sortedNames(table.$primaryKey.map((column) => column.name)),
  'columns': {
    for (final column in table.$columns)
      column.name: _liveDefinition(db, column),
  },
};

Map<String, _Json> _liveTables(LedgerDatabase db) => {
  for (final table in db.allTables)
    table.actualTableName: _liveTable(db, table),
};

void main() {
  late LedgerDatabase db;

  setUp(() => db = LedgerDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('the current schema matches the snapshot of its version', () {
    final snapshot = _loadSnapshot(db.schemaVersion);
    expect(_liveTables(db), _snapshotTables(db, snapshot));
  });

  final changes = <String, void Function(_Json snapshot)>{
    'a column type': (snapshot) =>
        _column(snapshot, 'accounts', 'id')['moor_type'] = 'int',
    'a column nullability': (snapshot) =>
        _column(snapshot, 'accounts', 'name')['nullable'] = true,
    'a check constraint': (snapshot) => _column(
      snapshot,
      'accounts',
      'include_in_net_worth',
    )['defaultConstraints'] = 'CHECK ("include_in_net_worth" IN (0, 1, 2))',
    'a column default': (snapshot) =>
        _column(snapshot, 'store_meta', 'has_seeded')['default_dart'] = null,
    'the primary key': (snapshot) =>
        _table(snapshot, 'accounts')['explicit_pk'] = ['name'],
    'the rowid mode': (snapshot) =>
        _table(snapshot, 'accounts')['without_rowid'] = true,
  };

  for (final change in changes.entries) {
    test('${change.key} in the snapshot no longer matches the schema', () {
      final snapshot = _loadSnapshot(db.schemaVersion);
      change.value(snapshot);
      expect(_snapshotTables(db, snapshot), isNot(_liveTables(db)));
    });
  }
}
