import 'enum_rule_base.dart';
import 'package_root.dart';

export 'enum_rule_base.dart'
    show domainFile, generatedFile, mappersFile, outsideFile, testFile, uiFile;

const _driftImport = "import 'package:drift/drift.dart';\n";
const driftStoreFile =
    '$checkedPackageRoot/app/lib/persistence/store/sample.dart';
const loadingSeamFile =
    '$checkedPackageRoot/app/lib/persistence/store/drift_store_loading.dart';

const _driftSource = '''
class Table {}
class Row {}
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
}
class InsertStatement<T, D> {
  Future<int> insert(D row) async => 0;
  Future<int> insertOnConflictUpdate(D row) async => 0;
}
class UpdateStatement<T, D> {
  Future<int> write(D row) async => 0;
}
class DeleteStatement<T, D> {
  Future<int> go() async => 0;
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
