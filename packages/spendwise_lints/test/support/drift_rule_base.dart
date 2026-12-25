import 'enum_rule_base.dart';
import 'package_root.dart';

export 'enum_rule_base.dart'
    show domainFile, generatedFile, mappersFile, outsideFile, testFile, uiFile;

const _driftImport = "import 'package:drift/drift.dart';\n";
const driftStoreFile =
    '$checkedPackageRoot/app/lib/persistence/store/sample.dart';
String storeFileFor(String name) =>
    '$checkedPackageRoot/app/lib/persistence/store/$name.dart';
const loadingSeamFile =
    '$checkedPackageRoot/app/lib/persistence/store/drift_store_loading.dart';

const _driftSource = '''
class Table {}
class Row {}
class TableInfo<T, D> extends Table {}
extension TableStatements<T, D> on TableInfo<T, D> {
  InsertStatement<T, D> insert() => InsertStatement();
  Future<int> insertOne(D row) async => 0;
  Future<void> insertAll(Iterable<D> rows) async {}
  Future<int> insertOnConflictUpdate(D row) async => 0;
  Future<D> insertReturning(D row) async => row;
  Future<D?> insertReturningOrNull(D row) async => row;
  Future<void> replaceOne(D row) async {}
  Future<bool> deleteOne(D row) async => true;
  Future<int> deleteWhere(bool Function(T table) filter) async => 0;
  Future<int> deleteAll() async => 0;
}
class DatabaseConnectionUser {
  Future<T> transaction<T>(Future<T> Function() action) => action();
  Future<void> batch(void Function(Batch batch) action) async {}
  SimpleSelectStatement<Table, Row> select(Table table) =>
      SimpleSelectStatement();
  InsertStatement<Table, Row> into(Table table) => InsertStatement();
  UpdateStatement<Table, Row> update(Table table) => UpdateStatement();
  DeleteStatement<Table, Row> delete(Table table) => DeleteStatement();
}
class Batch {}
abstract class Selectable<T> {
  Future<List<T>> get();
  Future<T> getSingle();
  Future<T?> getSingleOrNull();
  Stream<List<T>> watch();
  Stream<T> watchSingle();
  Stream<T?> watchSingleOrNull();
}
class SimpleSelectStatement<T, D> implements Selectable<D> {
  SimpleSelectStatement<T, D> limit(int count, {int? offset}) => this;
  void where(Object? Function(Table table) filter) {}
  @override
  Future<List<D>> get() async => [];
  @override
  Future<D> getSingle() => throw 0;
  @override
  Future<D?> getSingleOrNull() async => null;
  @override
  Stream<List<D>> watch() => const Stream.empty();
  @override
  Stream<D> watchSingle() => const Stream.empty();
  @override
  Stream<D?> watchSingleOrNull() => const Stream.empty();
}
class InsertStatement<T, D> {
  Future<int> insert(D row) async => 0;
  Future<D> insertReturning(D row) async => row;
  Future<D?> insertReturningOrNull(D row) async => row;
  Future<int> insertOnConflictUpdate(D row) async => 0;
  Future<void> insertFromSelect(Object query) async {}
}
class UpdateStatement<T, D> {
  Future<int> write(D row) async => 0;
  Future<List<D>> writeReturning(D row) async => [];
  Future<bool> replace(D row) async => true;
}
class DeleteStatement<T, D> {
  Future<int> go() async => 0;
  Future<List<D>> goAndReturn() async => [];
  Future<int> delete(D row) async => 0;
  Future<D?> deleteReturning(D row) async => row;
}
''';

abstract class DriftRuleTest extends EnumRuleTest {
  @override
  void setUp() {
    rule = createRule();
    newPackage('drift').addFile('lib/drift.dart', _driftSource);
    super.setUp();
  }

  @override
  Future<void> expectReportIn(
    String path,
    String source,
    String snippet, {
    bool last = false,
  }) async {
    newFile(path, '$_driftImport$source');
    final index = last ? source.lastIndexOf(snippet) : source.indexOf(snippet);
    await assertDiagnosticsInFile(path, [
      lint(_driftImport.length + index, snippet.length),
    ]);
  }

  @override
  Future<void> expectCleanIn(String path, String source) async {
    newFile(path, '$_driftImport$source');
    await assertNoDiagnosticsInFile(path);
  }
}
