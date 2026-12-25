import 'package:spendwise_lints/src/rules/banned_untyped_map.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'support/enum_rule_base.dart';

@reflectiveTest
class BannedUntypedMapTest extends EnumRuleTest {
  @override
  BannedUntypedMap createRule() => BannedUntypedMap();

  Future<void> test_reports_a_dynamic_valued_field() async {
    await expectReportIn(domainFile, '''
class Entry {
  Map<String, dynamic> fields = {};
}
''', 'Map<String, dynamic>');
  }

  Future<void> test_reports_an_object_valued_parameter() async {
    await expectReportIn(domainFile, '''
void save(Map<String, Object?> row) {}
''', 'Map<String, Object?>');
  }

  Future<void> test_reports_a_non_nullable_object_return() async {
    await expectReportIn(domainFile, '''
Map<String, Object> load() => {};
''', 'Map<String, Object>');
  }

  Future<void> test_reports_a_map_type_argument() async {
    await expectReportIn(domainFile, '''
List<Map<String, Object?>> rows() => [];
''', 'Map<String, Object?>');
  }

  Future<void> test_reports_an_untyped_literal() async {
    await expectReportIn(domainFile, '''
Object row() => <String, Object?>{};
''', '<String, Object?>{}');
  }

  Future<void> test_reports_a_const_untyped_literal() async {
    await expectReportIn(domainFile, '''
const Object row = <String, Object>{'a': 1};
''', "<String, Object>{'a': 1}");
  }

  Future<void> test_allows_typed_and_inferred_literals() async {
    await expectCleanIn(domainFile, '''
Object a() => <String, int>{};
Object b() => <int, Object?>{};
Object c() => <String>{};
Object d() => {'a': 1, 'b': 'c'};
''');
  }

  Future<void> test_allows_a_typed_value() async {
    await expectCleanIn(domainFile, '''
Map<String, int> counts() => {};
''');
  }

  Future<void> test_allows_a_non_string_key() async {
    await expectCleanIn(domainFile, '''
Map<int, Object?> byIndex() => {};
''');
  }

  Future<void> test_allows_a_map_without_type_arguments() async {
    await expectCleanIn(domainFile, '''
Map<String, int> counts(Map<String, int> source) => source;
''');
  }

  Future<void> test_allows_a_non_map_named_map() async {
    await expectCleanIn(domainFile, '''
class Map2<K, V> {}
Map2<String, Object?> other() => Map2();
''');
  }

  Future<void> test_allows_the_json_mappers() async {
    await expectCleanIn(mappersFile, '''
Map<String, Object?> decode() => {};
''');
  }

  Future<void> test_ignores_files_outside_the_checked_roots() async {
    await expectCleanIn(outsideFile, '''
Map<String, Object?> decode() => {};
''');
  }

  Future<void> test_ignores_generated_files() async {
    await expectCleanIn(generatedFile, '''
Map<String, Object?> decode() => {};
''');
  }
}

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BannedUntypedMapTest);
  });
}
