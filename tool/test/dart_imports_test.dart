import 'dart:io';

import 'package:test/test.dart';

import '../dart_imports.dart';
import '../repo_packages.dart';

import 'support/memory_files.dart';

const _app = RepoPackage(path: 'app', name: 'spendwise');
const _domain = RepoPackage(path: 'packages/domain', name: 'domain');
const List<RepoPackage> _packages = [_app, _domain];
const Map<String, RepoPackage> _byName = {'spendwise': _app, 'domain': _domain};

Map<String, Set<String>> _graph(Map<String, String> files) =>
    dependencyGraph(_packages, MemoryFiles(files));

Set<String> _affected(Map<String, String> files, Set<String> changed) =>
    dependentsOf(changed, _graph(files));

Iterable<String> _importClosure(String entry) {
  final seen = <String>{};
  final pending = [entry];
  while (pending.isNotEmpty) {
    final path = pending.removeLast();
    if (!seen.add(path)) continue;
    pending.addAll(
      _localImports(path).where((uri) => !uri.startsWith(packagePrefix)),
    );
  }
  return seen;
}

List<String> _localImports(String path) {
  final uris = [
    for (final directive in importUris(File(path).readAsStringSync()))
      directive.uri,
  ];
  return [
    for (final uri in uris)
      if (!uri.startsWith('dart:')) uri,
  ];
}

void main() {
  group('directives', () {
    test('reports each import and export with its line', () {
      const text = "import 'a.dart';\n\nexport 'b.dart' show B;\n";

      expect(importUris(text), [
        (line: 1, uri: 'a.dart'),
        (line: 3, uri: 'b.dart'),
      ]);
    });

    test('reports every branch of a conditional import', () {
      const text =
          "import 'stub.dart'\n"
          "    if (dart.library.io) 'native.dart'\n"
          "    if (dart.library.js_interop) 'web.dart';\n";

      final uris = [for (final directive in importUris(text)) directive.uri];

      expect(uris, ['stub.dart', 'native.dart', 'web.dart']);
    });

    test('reports parts but not part of', () {
      const text = "part 'rows.dart';\npart of 'library.dart';\n";

      expect(partUris(text), ['rows.dart']);
    });

    test('keeps parts out of the imports', () {
      expect(importUris("part 'rows.dart';\n"), isEmpty);
    });
  });

  group('resolveUri', () {
    for (final (uri, expected) in [
      ('../b.dart', 'app/lib/b.dart'),
      ('package:domain/domain.dart', 'packages/domain/lib/domain.dart'),
      ('dart:io', null),
      ('package:flutter/widgets.dart', null),
      ('package:domain', null),
    ]) {
      test('resolves $uri to $expected', () {
        expect(resolveUri(uri, 'app/lib/ui/a.dart', _byName), expected);
      });
    }
  });

  group('importClosure', () {
    Set<String> closure(Map<String, String> files) =>
        importClosure(['tool/a.dart'], _packages, MemoryFiles(files));

    test('follows imports transitively from a file directly under tool/', () {
      final found = closure({
        'tool/a.dart': "import 'b.dart';",
        'tool/b.dart': "export 'support/c.dart';",
        'tool/support/c.dart': '',
        'tool/unrelated.dart': "import 'a.dart';",
      });

      expect(found, {'tool/a.dart', 'tool/b.dart', 'tool/support/c.dart'});
    });

    test('leaves out a skipped file and what only it imports', () {
      const files = MemoryFiles({
        'tool/a.dart': "import 'b.dart';\nimport 'shared.dart';",
        'tool/b.dart': "import 'only_b.dart';\nimport 'shared.dart';",
        'tool/only_b.dart': '',
        'tool/shared.dart': '',
      });
      final found = importClosure(
        ['tool/a.dart'],
        _packages,
        files,
        skip: 'tool/b.dart',
      );

      expect(found, {'tool/a.dart', 'tool/shared.dart'});
    });

    test('ends on an import cycle', () {
      final found = closure({
        'tool/a.dart': "import 'b.dart';",
        'tool/b.dart': "import 'a.dart';",
      });

      expect(found, {'tool/a.dart', 'tool/b.dart'});
    });

    test('keeps an imported file that is missing', () {
      final found = closure({'tool/a.dart': "import 'gone.dart';"});

      expect(found, {'tool/a.dart', 'tool/gone.dart'});
    });

    test('keeps a root that is missing', () {
      expect(closure({}), {'tool/a.dart'});
    });
  });

  group('dependentsOf', () {
    test('follows importers across packages', () {
      final files = {
        'packages/domain/lib/money.dart': '',
        'app/lib/total.dart': "import 'package:domain/money.dart';",
        'app/test/total_test.dart': "import 'package:spendwise/total.dart';",
        'app/test/other_test.dart': '',
      };

      final affected = _affected(files, {'packages/domain/lib/money.dart'});

      expect(affected, {
        'packages/domain/lib/money.dart',
        'app/lib/total.dart',
        'app/test/total_test.dart',
      });
    });

    test('follows exports', () {
      final files = {
        'app/lib/a.dart': '',
        'app/lib/barrel.dart': "export 'a.dart';",
        'app/test/a_test.dart': "import '../lib/barrel.dart';",
      };

      final affected = _affected(files, {'app/lib/a.dart'});

      expect(affected, contains('app/test/a_test.dart'));
    });

    test('reaches the library of a changed part', () {
      final files = {
        'app/lib/library.dart': "part 'rows.dart';",
        'app/lib/rows.dart': "part of 'library.dart';",
        'app/test/a_test.dart': "import '../lib/library.dart';",
      };

      final affected = _affected(files, {'app/lib/rows.dart'});

      expect(affected, contains('app/test/a_test.dart'));
    });

    test('keeps edges to a deleted file', () {
      final files = {'app/test/a_test.dart': "import '../lib/gone.dart';"};

      final affected = _affected(files, {'app/lib/gone.dart'});

      expect(affected, contains('app/test/a_test.dart'));
    });

    test('ends on an import cycle', () {
      final files = {
        'app/lib/a.dart': "import 'b.dart';",
        'app/lib/b.dart': "import 'a.dart';",
      };

      final affected = _affected(files, {'app/lib/a.dart'});

      expect(affected, {'app/lib/a.dart', 'app/lib/b.dart'});
    });

    for (final directory in sourceDirectories) {
      test('reads the $directory directory of a package', () {
        final path = 'app/$directory/a.dart';

        expect(_graph({path: ''}).keys, [path]);
      });
    }
  });

  test('the plan runs without resolved packages', () {
    final closure = _importClosure('ci_plan.dart');

    expect(closure, containsAll(['ci_rules.dart', 'dart_imports.dart']));
    expect(
      closure.expand(_localImports),
      everyElement(isNot(startsWith(packagePrefix))),
    );
  });
}
