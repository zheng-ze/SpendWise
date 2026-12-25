import 'package:spendwise_lints/src/rules/banned_unbounded_select.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/drift_rule_base.dart';
import 'support/package_root.dart';

@reflectiveTest
class BannedUnboundedSelectTest extends DriftRuleTest {
  @override
  BannedUnboundedSelect createRule() => BannedUnboundedSelect();

  Future<void> test_reports_a_select_without_a_limit() async {
    await expectReportIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).get();
}
''', 'db.select(table).get()');
  }

  Future<void> test_reports_a_cascade_without_a_limit() async {
    await expectReportIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await (db.select(table)..where((row) => true)).get();
}
''', '(db.select(table)..where((row) => true)).get()');
  }

  Future<void> test_reports_a_stored_select_without_a_limit() async {
    await expectReportIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  final query = db.select(table);
  await query.get();
}
''', 'query.get()');
  }

  Future<void> test_allows_a_chained_limit() async {
    await expectCleanIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).limit(10).get();
}
''');
  }

  Future<void> test_allows_a_cascaded_limit() async {
    await expectCleanIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await (db.select(table)..limit(10)).get();
}
''');
  }

  Future<void> test_allows_a_stored_select_with_a_limit() async {
    await expectCleanIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  final query = db.select(table)..limit(5);
  await query.get();
}
''');
  }

  Future<void> test_allows_a_limit_declared_outside_a_callback() async {
    await expectCleanIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  final query = db.select(table)..limit(5);
  await db.transaction(() async {
    await query.get();
  });
}
''');
  }

  Future<void> test_reports_no_limit_declared_outside_a_callback() async {
    await expectReportIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  final query = db.select(table);
  await db.transaction(() async {
    await query.get();
  });
}
''', 'query.get()');
  }

  Future<void> test_allows_a_single_row_read() async {
    await expectCleanIn(driftStoreFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).getSingleOrNull();
}
''');
  }

  Future<void> test_allows_a_get_on_a_non_drift_type() async {
    await expectCleanIn(driftStoreFile, '''
class Source {
  Future<List<int>> get() async => [];
}
Future<void> f(Source source, Table table) async {
  await source.get();
}
''');
  }

  Future<void> test_allows_the_loading_seam() async {
    await expectCleanIn(loadingSeamFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).get();
}
''');
  }

  Future<void> test_allows_the_loading_seam_as_a_part_file() async {
    const library = '$checkedPackageRoot/app/lib/persistence/store/store.dart';
    newFile(library, '''
import 'package:drift/drift.dart';
part 'drift_store_loading.dart';
''');
    newFile(loadingSeamFile, '''
part of 'store.dart';
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).get();
}
''');
    await assertNoDiagnosticsInFile(loadingSeamFile);
  }

  Future<void> test_allows_a_raw_select() async {
    await expectCleanIn(driftStoreFile, '''
class Raw {
  Selectable<int> customSelect(String sql) => throw 0;
}
Future<void> f(Raw db, Table table) async {
  await db.customSelect('SELECT 1').get();
}
''');
  }

  Future<void> test_ignores_files_outside_the_checked_roots() async {
    await expectCleanIn(outsideFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).get();
}
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
Future<void> f(DatabaseConnectionUser db, Table table) async {
  await db.select(table).get();
}
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUnboundedSelectTest);
  });
}
