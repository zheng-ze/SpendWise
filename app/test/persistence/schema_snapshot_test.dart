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

Map<String, _Json> _snapshotTables(LedgerDatabase db, int version) {
  final file = File('$_snapshotDirectory/drift_schema_v$version.json');
  final snapshot = _object(jsonDecode(file.readAsStringSync()));
  return {
    for (final entity in _list(snapshot['entities']).map(_object))
      if (entity['type'] == _tableType)
        '${_object(entity['data'])['name']}': _snapshotTable(
          db,
          _object(entity['data']),
        ),
  };
}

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
    expect(_liveTables(db), _snapshotTables(db, db.schemaVersion));
  });

  group('a changed table definition no longer matches the snapshot', () {
    late Map<String, _Json> live;
    late Map<String, _Json> snapshot;
    late MapEntry<String, _Json> table;

    setUp(() {
      live = _liveTables(db);
      snapshot = _snapshotTables(db, db.schemaVersion);
      table = live.entries.first;
    });

    Map<String, _Json> withTable(_Json changes) => {
      ...live,
      table.key: {...table.value, ...changes},
    };

    test('a column definition', () {
      final columns = Map<String, Object?>.of(_object(table.value['columns']));
      columns[columns.keys.first] = '"id" BLOB NOT NULL';
      final changed = withTable({'columns': columns});
      expect(changed, isNot(snapshot));
    });

    test('the primary key', () {
      final changed = withTable({
        'primaryKey': const <String>['other'],
      });
      expect(changed, isNot(snapshot));
    });

    test('the rowid mode', () {
      final changed = withTable({'withoutRowId': true});
      expect(changed, isNot(snapshot));
    });
  });
}
