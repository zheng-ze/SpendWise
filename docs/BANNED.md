# Banned patterns

One row per ban that tooling enforces or will enforce. `tool/conventions.dart` runs the `regex`
rules and the `packages/spendwise_lints/` analyzer plugin runs the `plugin` rules; the `git` rules in
`tool/git_rules.dart` compare files with the base branch, the `pubspec` rules in
`tool/pubspec_rules.dart` read every dependency entry of a `pubspec.yaml`, and the `graph` rules in
`tool/import_graph.dart` read the import graph of all packages. The `config` rules in
`tool/lint_config_rules.dart` check the lint setup itself. The `hygiene` rules in
`tool/hygiene_rules.dart`, `tool/dependency_registry.dart` and `tool/knowledge_rules.dart` check files
of every kind, and `ci` rules run only in a workflow. Analyzer lints fail in every file. Regex and pubspec rules
check edited files only in the PR gate (`tool/analyze_changed.sh --staged` or `--base <ref>`); `--all` checks the
whole tree. Plugin and lint rules are analyzer diagnostics and fail in every file. The failure message names the rule id and the alternative,
and when a check fails, `tool/conventions.dart` and `tool/analyze_changed.sh` also point to this file.
The analyzer reports no issues when the plugin fails to load, so the same `dart analyze` run also
covers `lint_canary`, a workspace member with one known violation, and `tool/analyze_report.dart` fails
unless that rule reports it. The canary finding therefore always shows in the IDE and in a plain
`dart analyze`. The packages form one pub workspace and only the root `analysis_options.yaml` loads the
plugin, so the analyzer compiles it once per run.

A test (`tool/test/banned_tracker_test.dart`) fails when an enforced rule has no row, a row has
no check, or the alternative here differs from the one the check reports. For plugin rules
`packages/spendwise_lints/test/banned_rows_test.dart` compares the row text with the rule. Columns
are fixed; keep each row on one line.

To add a ban, register the rule, add its fixtures, add a row, and fix every existing violation in
the same PR.

| Rule id | Banned | Alternative | Mechanism | Seam files | Ticket | Status |
| --- | --- | --- | --- | --- | --- | --- |
| MONEY-1 | double in domain and analysis code | use Decimal | regex | none | #711 | enforced |
| BOUND-1 | app/lib/ui import from ledger/, settings/ or import/ | read through a view model or a boot/ contract; only the pure preference value files in settings/ are allowed | regex | app/lib/settings/appearance.dart, app/lib/settings/breakdown_preferences.dart, app/lib/settings/chart_colours.dart, app/lib/settings/chosen_source_ids.dart, app/lib/settings/display_preferences.dart, app/lib/settings/overview_widget_kind.dart | #726 | enforced |
| BOUND-2 | Flutter, dart:ui or dart:io import in domain and analysis code | keep domain and analysis pure Dart | regex | none | #726 | enforced |
| BOUND-3 | a package importing a package above or beside it in the layer order | depend downward only: app, then analysis, then domain | regex | none | #726 | enforced |
| BOUND-4 | a deep src/ import across packages | use the package entry point (implementation_imports) | lint | none | #726 | enforced |
| BOUND-5 | a relative ../ import in lib | use package: imports (always_use_package_imports) | lint | none | #726 | enforced |
| BOUND-6 | persistence or drift import outside app/lib/boot/ and app/lib/persistence/ | depend on the domain contracts and register the store in app/lib/boot/ | regex | app/lib/boot/, app/lib/persistence/ | #726 | enforced |
| BOUND-7 | material_ui and cupertino_ui imported in one file | use one design system per file | regex | none | #726 | enforced |
| BOUND-8 | a circular import | extract the shared type | graph | none | #726 | enforced |
| BOUND-9 | bloc, flutter_bloc, freezed, get_it, provider, mockito or hive in a pubspec.yaml | use the stack in .agents/rules/code-quality.md | pubspec | none | #726 | enforced |
| BOUND-10 | Flutter dependency in the domain or analysis pubspec.yaml | keep them pure Dart | pubspec | none | #726 | enforced |
| BOUND-11 | a non-HTTPS URL in a pubspec.yaml | use https URLs (secure_pubspec_urls) | lint | none | #726 | enforced |
| BOUND-12 | an undeclared dependency | declare it in the pubspec.yaml (depend_on_referenced_packages) | lint | none | #726 | enforced |
| BOUND-13 | unordered import and export directives | order the directives (directives_ordering) | lint | none | #726 | enforced |
| BOUND-14 | the same library imported twice | import it once (duplicate_import) | lint | none | #726 | enforced |
| BOUND-15 | an import whose names another import already provides | remove the import (unnecessary_import) | lint | none | #726 | enforced |
| BOUND-16 | a relative import that reaches into lib/ from outside it | use a package: import (avoid_relative_lib_imports) | lint | none | #726 | enforced |
| BOUND-17 | pubspec.yaml dependencies out of alphabetical order | sort the dependencies (sort_pub_dependencies) | lint | none | #726 | enforced |
| BOUND-18 | Flutter widget library import outside app/lib/ui/ and app/lib/main.dart | keep widgets and rendering in app/lib/ui/ | regex | app/lib/ui/, app/lib/main.dart | #726 | enforced |
| BOUND-19 | test_support outside dev_dependencies | declare test_support under dev_dependencies | pubspec | none | #726 | enforced |
| BOUND-20 | an any version, a git source or dependency_overrides in a pubspec.yaml | pin a version range from pub.dev and fix the conflict instead of overriding it | pubspec | none | #726 | enforced |
| BOUND-21 | a declared dependency that no file imports | remove it from the pubspec.yaml | graph | none | #726 | enforced |
| BOUND-22 | app/lib/boot import or export of app/lib/ui/ | move the shared type below ui/ | regex | none | #688 | enforced |
| BOUND-23 | an app/lib/ui import chain that reaches Drift, persistence/, import/ or ledger/ | depend on an interface provider in app/lib/boot/ and bind it in app_bindings.dart | graph | none | #688 | enforced |
| BOUND-24 | an app/lib/ui import of a higher UI layer or of another feature | move the shared code down a layer or take a required callback | graph | none | #776 | enforced |
| BOUND-25 | an app/test/ui file that reaches a UI layer its folder may not use | host the feature alone or move the test to the matching folder | graph | none | #776 | enforced |
| BOUND-26 | a flow import or export other than dart:, domain, test_support, robots and flow support files | put the screen access in a robot under support/robots/ | regex | none | #781 | enforced |
| BOUND-27 | a feature without its robot, or a robot that reaches another feature | give each feature a <feature>_robot.dart that imports it and no other | graph | none | #781 | enforced |
| TEST-1 | skip, solo, retry, fail() and markTestSkipped in tests | delete or fix the test | regex | none | #727 | enforced |
| TEST-2 | a test whose only assertions are isNotNull or anything | assert the value | regex | none | #727 | enforced |
| TEST-3 | throwsException and throwsA on anything, Object, Exception or Error | use a specific exception type | regex | none | #727 | enforced |
| TEST-4 | Future.delayed, sleep and pump with an inline Duration in tests | use pumpAndSettle, pumpEventQueue or a fake timer | regex | none | #727 | enforced |
| TEST-5 | unseeded Random in tests | use a seeded Random and an injected clock | regex | none | #727 | enforced |
| TEST-6 | print in tests | remove them | regex | none | #727 | enforced |
| TEST-7 | testWidgets without a named-constant timeout | set a timeout | regex | none | #727 | enforced |
| TEST-8 | mutable state shared across tests | build state per test | regex | none | #727 | enforced |
| TEST-9 | real network or disk access in unit tests | use an in-memory fake | regex | app/test/platform/orientation_config_test.dart, app/test/persistence/schema_snapshot_test.dart, app/test/persistence/database_connection_native_test.dart, app/test/import/import_file_picker_service_test.dart, app/test/ui/transactions/receipt_scan/receipt_scan_flow_test.dart, packages/ocr/test/fixtures_corpus_test.dart, app/test/support/ledger_database_file.dart | #727 | enforced |
| TEST-10 | mockito and golden assertions | use hand-written fakes; no goldens during the UI revamp | regex | none | #727 | enforced |
| TEST-11 | a test with no assertion | assert the observable result | regex | none | #727 | enforced |
| TEST-12 | an assertion that cannot fail | assert a value the code under test produces | regex | none | #727 | enforced |
| TEST-13 | expect inside if or catch in a test | assert the condition first or use throwsA | regex | none | #727 | enforced |
| TEST-14 | an async matcher whose result is dropped | use await expectLater | regex | none | #727 | enforced |
| TEST-15 | Stopwatch in tests | use a fake clock | regex | none | #727 | enforced |
| TEST-16 | a global test override that is never reset | reset it with addTearDown or tearDown | regex | none | #727 | enforced |
| MONEY-2 | num in lib code | use Decimal | regex | none | #711 | enforced |
| MONEY-3 | Decimal.toDouble() outside the chart helper | use chartValue or chartRatio from app/lib/ui/format/chart_value.dart | plugin | app/lib/ui/format/chart_value.dart | #711 | enforced |
| MONEY-4 | toStringAsFixed outside app/lib/ui/format/ | use the formatting helpers in money_format.dart | regex | app/lib/ui/format/ | #711 | enforced |
| MONEY-5 | unscaled Decimal rounding and toInt truncation | use roundWhole, floorWhole, ceilWhole or Decimal.round(scale: ...) | plugin | packages/domain/lib/src/accounting/decimal_math.dart | #711 | enforced |
| MONEY-6 | Decimal division without an explicit scale | use toDecimal(scaleOnInfinitePrecision: ...) | plugin | none | #711 | enforced |
| MONEY-7 | Decimal.toString() and Decimal interpolation outside the format and mapper seams | use money_format.dart | plugin | app/lib/ui/format/, app/lib/persistence/mappers/, packages/domain/lib/src/accounting/decimal_text.dart | #711 | enforced |
| MONEY-8 | int.parse, double.parse and num.parse | use tryParse, and Decimal.tryParse for money | regex | none | #711 | enforced |
| MONEY-9 | double.tryParse(controller.text) and decimal-point FilteringTextInputFormatter regexes for amounts | use app/lib/ui/format/amount_parse.dart | regex | none | #711 | enforced |
| MONEY-10 | == on double, bit shifts, and ~/ or % on amounts | use Decimal comparison and arithmetic | plugin | none | #711 | enforced |
| MONEY-11 | integers that web rounds, and is int or is double checks | use avoid_js_rounded_ints and avoid_double_and_int_checks | lint | none | #711 | enforced |
| MONEY-12 | currency-symbol string literal | use money_format.dart | regex | app/lib/ui/format/money_format.dart | #711 | enforced |
| MONEY-13 | RealColumn for money in the drift schema | use a text-encoded Decimal column | regex | none | #711 | enforced |
| DATE-1 | .toUtc() | use startOfDayUtc | regex | none | #710 | enforced |
| DATE-2 | .toLocal() | use startOfDayUtc and display-layer formatting in app/lib/ui/format/date_format.dart | regex | none | #710 | enforced |
| DATE-3 | local DateTime(...) constructor, and fromMillisecondsSinceEpoch or fromMicrosecondsSinceEpoch without isUtc: true | use DateTime.utc(...) or startOfDayUtc, and the injected clock | regex | app/lib/ui/shell/day_ticker.dart, packages/test_support/lib/src/local_time.dart | #710 | enforced |
| DATE-4 | DateTime.parse and DateTime.tryParse | use a parser in the mappers seam that returns startOfDayUtc dates | regex | none | #710 | enforced |
| DATE-5 | DateTime.now() and DateTime.timestamp() outside the boot clock | use an injected clock | regex | app/lib/boot/clock_providers.dart | #710 | enforced |
| DATE-6 | DateTime.add, DateTime.subtract, difference(...).inDays and difference(...).inHours ~/ 24 | use addDays, subtractDays or daysBetween from package:domain/domain.dart | plugin | packages/domain/lib/src/time/ | #710 | enforced |
| ENUM-1 | .index and values.indexOf on an enum in persistence mappers, settings and domain | use the explicit code | plugin | none | #712 | enforced |
| ENUM-2 | .name, values.byName, values[...] and values.elementAt on an enum in persistence mappers, settings and domain | use the explicit code and fromCode | plugin | none | #712 | enforced |
| ENUM-3 | enum.toString() and enum interpolation in persistence mappers, settings and domain | use the explicit code | plugin | none | #712 | enforced |
| ENUM-4 | values.firstWhere to decode an enum | use fromCode | regex | none | #712 | enforced |
| ENUM-5 | enum in persistence mappers, settings and domain without an int or String code and a static fromCode returning it | add code and fromCode | plugin | none | #712 | enforced |
| ENUM-6 | default: and _ => in a switch over an enum or sealed type | list every case so the analyzer checks exhaustiveness (no_default_cases) | plugin | none | #712 | enforced |
| WIDG-1 | private function, method or getter returning Widget | use a local or its own StatelessWidget | plugin | none | #713 | enforced |
| WIDG-2 | IntrinsicHeight and IntrinsicWidth | use explicit sizes or a Table or Row with crossAxisAlignment | regex | none | #713 | enforced |
| WIDG-3 | shrinkWrap: true | use a bounded list or slivers | regex | none | #713 | enforced |
| WIDG-4 | ListView(children: ...) over dynamic children | use ListView.builder | plugin | none | #713 | enforced |
| WIDG-5 | scrollable nested in a scrollable on the same axis | use one CustomScrollView with slivers | plugin | none | #713 | enforced |
| WIDG-6 | Opacity, BackdropFilter, ClipPath, ShaderMask, ColorFiltered and ImageFiltered | use AnimatedOpacity, FadeTransition, color alpha or DecoratedBox | regex | none | #713 | enforced |
| WIDG-7 | UniqueKey() or GlobalKey() created in build, and index-based keys | use a stable ValueKey of the item id | plugin | none | #713 | enforced |
| WIDG-8 | Image.network, Image.file and Image.memory without cacheWidth or cacheHeight, and Image.network without errorBuilder | set a cache size in physical pixels, and errorBuilder on Image.network | plugin | none | #713 | enforced |
| WIDG-9 | Container without a decoration | use ColoredBox, Padding, SizedBox, Align or DecoratedBox | plugin | none | #713 | enforced |
| WIDG-10 | a dynamic Column inside SingleChildScrollView | use ListView.builder or a CustomScrollView with slivers | plugin | none | #713 | enforced |
| LIFE-1 | TextEditingController, FocusNode, AnimationController, Timer or subscription created inside build | create it in State and dispose it | plugin | none | #714 | enforced |
| LIFE-2 | a controller, focus node, animation controller, timer or subscription field with no dispose() or cancel() | dispose it in State.dispose | plugin | none | #714 | enforced |
| LIFE-3 | setState after await without a mounted check | check mounted first | plugin | none | #714 | enforced |
| LIFE-4 | Theme.of, MediaQuery.of and other inherited lookups in initState | use didChangeDependencies | plugin | none | #714 | enforced |
| LIFE-5 | a BuildContext stored in a field or captured by a static | pass it per call | plugin | none | #714 | enforced |
| LIFE-6 | a side effect in build: Random, a future, navigation, a dialog or setState | move it out of build | plugin | none | #714 | enforced |
| LIFE-7 | addPostFrameCallback inside build | register it in initState | plugin | none | #714 | enforced |
| LIFE-8 | a WidgetsBindingObserver that is never removed | remove it in dispose | plugin | none | #714 | enforced |
| LIFE-10 | MediaQuery.of(context) and MediaQuery.maybeOf(context) | use MediaQuery.sizeOf, viewInsetsOf or paddingOf, which rebuild only when that one property changes | regex | none | #714 | enforced |
| RIVER-1 | assigning .state from outside the notifier | use a notifier method | plugin | none | #715 | enforced |
| RIVER-2 | StateProvider and StateNotifierProvider | use NotifierProvider | regex | none | #715 | enforced |
| RIVER-3 | ChangeNotifierProvider | use NotifierProvider | regex | none | #715 | enforced |
| RIVER-4 | a provider created inside build or a function | use a top-level provider | plugin | none | #715 | enforced |
| RIVER-5 | ref.watch and ref.listen outside build | use ref.read in callbacks | plugin | none | #715 | enforced |
| RIVER-6 | ref.read inside build | use ref.watch | plugin | none | #715 | enforced |
| RIVER-7 | AsyncValue.value! and requireValue | use when or a switch | plugin | none | #715 | enforced |
| RIVER-8 | ProviderContainer in lib | use the provider scope through WidgetRef or Ref | regex | none | #715 | enforced |
| RIVER-9 | a non-autoDispose provider in app/lib/ui | use autoDispose | plugin | none | #715 | enforced |
| RIVER-10 | singletons and top-level or static mutable state | use constructor injection | plugin | none | #715 | enforced |
| NAV-1 | raw page routes and Navigator push calls outside the route seam | use a typed route class that extends AppPageRoute, pushed with pushAppRoute from app/lib/ui/common/navigation/ | plugin | app/lib/ui/common/navigation/app_page_route.dart | #716 | enforced |
| NAV-2 | named routes and string route names | use a typed route class | plugin | none | #716 | enforced |
| NAV-3 | untyped route arguments | use typed fields on the route class | plugin | none | #716 | enforced |
| NAV-4 | pop after await without a mounted check | check mounted first | plugin | none | #716 | enforced |
| NAV-5 | showDialog, showModalBottomSheet, showCupertinoDialog, showCupertinoModalPopup, showBottomSheet, showGeneralDialog, showCupertinoSheet and showAdaptiveDialog | use AppSheet or the destructive confirmation helper | regex | app/lib/ui/common/sheets/ | #716 | enforced |
| NAV-6 | WillPopScope | use PopScope | regex | none | #716 | enforced |
| I18N-1 | EdgeInsets.only(left/right), EdgeInsets.fromLTRB, Alignment left and right constants, TextAlign.left/right and Positioned(left/right) | use EdgeInsetsDirectional, AlignmentDirectional, TextAlign.start/end and PositionedDirectional | regex | none | #718 | enforced |
| I18N-2 | hardcoded TextDirection.ltr | use the ambient Directionality | regex | none | #718 | enforced |
| I18N-9 | ExcludeSemantics | label the widget instead | regex | none | #718 | enforced |
| I18N-10 | a fixed fontSize outside the theme, TextScaler.noScaling and textScaleFactor | use the text styles in app/lib/ui/theme and TextScaler | regex | app/lib/ui/theme/ | #718 | enforced |
| I18N-3 | hardcoded user-visible Text string literal | use a named constant beside the widget that uses it, in app/lib/ui/common/ only when shared code uses it | regex | none | #718 | enforced |
| I18N-4 | toUpperCase and toLowerCase for display | use a locale-aware helper in app/lib/ui/format/ | regex | app/lib/ui/format/ | #718 | enforced |
| I18N-12 | Color(0x...) literal outside app/lib/ui/theme/ | use a SpendwiseColors token | regex | app/lib/ui/theme/ | #718 | enforced |
| COMMENT-1 | any comment | delete it; name the intent in code, encode a constraint as a check, or record the reason in docs/knowledge; fix a lint instead of suppressing it, or surface the exception to the owner | regex | none | #700 | enforced |
| DEPR-1 | use of a deprecated member | use the replacement the deprecation message names; deprecated_member_use fails the analyze run | lint | none | #717 | enforced |
| DEPR-2 | use of a member deprecated in the same package | use the replacement API the deprecation message names; deprecated_member_use_from_same_package fails the analyze run | lint | none | #717 | enforced |
| DEPR-3 | import or export of dart:html, dart:js, dart:js_util, dart:mirrors and the other web-only libraries | use package:web or dart:js_interop; dart:mirrors is unsupported in Flutter | regex | none | #717 | enforced |
| I18N-5 | DateFormat and NumberFormat without an explicit locale, and any use outside app/lib/ui/format/ | use app/lib/ui/format/ with an explicit locale | plugin | app/lib/ui/format/ | #718 | enforced |
| I18N-6 | IconButton without tooltip | set tooltip | plugin | none | #718 | enforced |
| I18N-7 | a tappable Icon or Image without a semantic label | set semanticLabel | plugin | none | #718 | enforced |
| I18N-8 | GestureDetector and InkWell without Semantics | wrap in Semantics | plugin | none | #718 | enforced |
| I18N-11 | Text showing user-entered data without maxLines or overflow | set overflow: TextOverflow.ellipsis and maxLines | plugin | none | #718 | enforced |
| I18N-13 | excludeSemantics over a button or tap handler with no onTap or onLongPress on the Semantics | pass the tap handler to the Semantics node | plugin | none | #785 | enforced |
| SEAM-1 | Platform, defaultTargetPlatform, kIsWeb and dart:io | use PlatformInfo from app/lib/boot/platform_info.dart | regex | app/lib/boot/platform_info.dart, app/lib/persistence/database/database_connection_native.dart (dart:io only) | #719 | enforced |
| SEAM-2 | Timer and Future.delayed | use app_timer.dart in app/lib/boot/app_timer.dart | regex | app/lib/boot/app_timer.dart | #719 | enforced |
| SEAM-3 | print and debugPrint | use AppLogger in app/lib/boot/app_logger.dart | regex | app/lib/boot/app_logger.dart | #719 | enforced |
| SEAM-4 | SharedPreferences | use app/lib/settings/display_preferences_store.dart | regex | app/lib/settings/display_preferences_store.dart | #719 | enforced |
| SEAM-5 | DateFormat and NumberFormat | use the format helpers in app/lib/ui/format/ | regex | app/lib/ui/format/ | #719 | enforced |
| SEAM-6 | Uuid(), .v4() and .v5( | use newID() or deriveID from packages/domain/lib/src/ids.dart | regex | packages/domain/lib/src/ids.dart | #719 | enforced |
| SEAM-7 | toLowerCase on an ID outside normalizedID | use normalizedID | plugin | packages/domain/lib/src/ids.dart (normalizedID) | #719 | enforced |
| SEAM-8 | Random | use an injected source; build a token or ID source with Random.secure() | regex | none | #719 | enforced |
| SEAM-9 | Isolate.run and Flutter compute( | use runInIsolate in app/lib/boot/compute_runner.dart | regex | app/lib/boot/compute_runner.dart | #719 | enforced |
| SEAM-10 | jsonEncode, jsonDecode, json.encode, json.decode, JsonEncoder and JsonDecoder | use app/lib/persistence/mappers/ | regex | app/lib/persistence/mappers/ | #719 | enforced |
| SEAM-11 | MethodChannel, EventChannel and dart:ffi outside packages/ocr | use the OCR package seam in packages/ocr | regex | packages/ocr/lib/ | #719 | enforced |
| SEAM-12 | String.fromEnvironment, bool.fromEnvironment and int.fromEnvironment | use one config seam in app/lib/boot/; do_not_use_environment fails the analyze run | lint | none | #719 | enforced |
| SEAM-13 | Process and Process.run | none; ban | regex | none | #719 | enforced |
| SEC-2 | md5 and sha1 | use a current hash such as sha256 | regex | none | #724 | enforced |
| SEC-3 | badCertificateCallback | use none; ban | regex | none | #724 | enforced |
| SEC-4 | plain http:// URL and Uri.http | use https:// | regex | app/test/support/xlsx_namespaces.dart | #724 | enforced |
| SEC-5 | hardcoded keys, passwords, tokens and URLs outside app/lib/boot/app_config.dart | use --dart-define through one config seam | regex | app/lib/boot/app_config.dart | #724 | enforced |
| SEC-6 | a secret-named column in the drift schema | use a platform keychain wrapper | regex | none | #724 | enforced |
| SEC-7 | logging tokens, passwords, payloads or PII | log an error type only | regex | none | #724 | enforced |
| SEC-8 | string-concatenated or interpolated Uri.parse and Uri.tryParse | use Uri(...) or Uri.https | regex | none | #724 | enforced |
| SEC-9 | launchUrl on unvalidated input | validate the scheme and host first, with validatedExternalUri from app/lib/ui/common/external_link.dart | plugin | app/lib/ui/common/external_link.dart | #724 | enforced |
| SEC-10 | WebView with unrestricted JavaScript | restrict it | regex | none | #724 | enforced |
| STR-1 | substring, length, codeUnitAt, codeUnits, runes, [] and split('') on a String | use characters | plugin | app/lib/ui/format/text_offsets.dart | #725 | enforced |
| STR-2 | RegExp( outside a top-level final | use a top-level final | regex | none | #725 | enforced |
| STR-3 | string + concatenation in a loop | use StringBuffer (use_string_buffers) | lint | none | #725 | enforced |
| STR-4 | interpolating a nullable value and toString() on one | handle the null case | plugin | none | #725 | enforced |
| HYG-1 | a tracked file that .gitignore matches | untrack it and keep it ignored in .gitignore | hygiene | none | #729 | enforced |
| HYG-2 | a hosted dependency without a caret constraint | use a caret constraint such as ^1.2.3 | pubspec | none | #729 | enforced |
| HYG-3 | a path dependency outside the monorepo or a custom registry | use a package in tool/packages.txt or a pub.dev version | pubspec | none | #729 | enforced |
| HYG-5 | a hand-edited or stale generated file | regenerate it with dart run build_runner build | ci | none | #729 | enforced |
| HYG-6 | an unrecorded, stale or non-permissive dependency | keep one complete row per hosted dependency in docs/DEPENDENCIES.md with a permissive licence | hygiene | none | #729 | enforced |
| HYG-7 | a committed signing key, keystore or .env file | keep it outside git; commit a .env.example for the key names | hygiene | none | #729 | enforced |
| HYG-8 | a secret anywhere in the git history | rotate the secret, then remove it | ci | none | #729 | enforced |
| HYG-9 | a tracked file over 500 KB | shrink it or keep it outside git | hygiene | docs/design/Design.fig | #729 | enforced |
| HYG-10 | a merge conflict marker | resolve the conflict | hygiene | none | #729 | enforced |
| HYG-11 | CR line endings, trailing whitespace or a missing final newline | use LF, trim line ends and end the file with a newline | hygiene | none | #729 | enforced |
| HYG-12 | a GitHub action or container image referenced by tag | pin a commit SHA with a version comment, or an image digest | hygiene | none | #729 | enforced |
| HYG-13 | a Gradle wrapper without a distribution checksum | set distributionSha256Sum | hygiene | none | #729 | enforced |
| HYG-14 | a golden image or test screenshot | keep test images only in packages/ocr/test/fixtures/ or docs/screenshots/ | hygiene | none | #696 | enforced |
| HYG-15 | a workflow or shell script that fails actionlint, shellcheck or zizmor | fix the finding the tool prints | ci | none | #696 | enforced |
| HYG-16 | a knowledge entry without a Last reconciled marker | add "Last reconciled: <yyyy-mm-dd or commit SHA>" on its own line | hygiene | none | #775 | enforced |
| HYG-17 | a Greptile file list that differs from the knowledge entries | list exactly the files of docs/knowledge/ in .greptile/files.md | hygiene | none | #775 | enforced |
| HYG-18 | a knowledge entry that the index does not name | link it in docs/knowledge/INDEX.md | hygiene | none | #775 | enforced |

SEC-4 replaces the earlier `plain-http` rule and also checks tests. The XML namespace URIs of the xlsx
test fixtures are identifiers, not network addresses; they live in `app/test/support/xlsx_namespaces.dart`,
the one seam file. SEC-1 is SEAM-8, which bans every `Random` and now names `Random.secure()` for token and ID sources; no second check reports it. SEC-6 covers `SharedPreferences` through SEAM-4, which confines it to `display_preferences_store.dart`, and checks only drift column names in `app/lib/persistence/database/`. SEC-7 checks `developer.log` and logger calls; `print` and `debugPrint` are SEAM-3. SEC-5 to SEC-7 match names (`apiKey`, `secret`, `password`, `token`, `payload`,
`email`, `credential`), so they are a guard against the common slip, not a proof. SEC-5 also bans URL
literals in lib code; the seam `app/lib/boot/app_config.dart` is created by the first feature that
needs configuration. A `--dart-define` value is compiled into the binary and can be extracted, so it
may carry endpoints and public settings, never a real secret. SEC-9 checks the argument of every `launchUrl`
and `launchUrlString` call in production code, on any receiver: only a direct call to `validatedExternalUri`, which belongs
in `app/lib/ui/common/external_link.dart`, passes. `url_launcher` and a WebView package are not
dependencies yet, so SEC-9 and SEC-10 are guards with no current violation.

STR-1 counts UTF-16 units in `String.length`, `substring`, `codeUnitAt`, `codeUnits`, `runes`, `[]`
and `split('')`, so it cuts emoji and accented characters in half. It applies to every `String` in
production code, because no type marks user text. Flutter's `TextSelection` offsets are UTF-16 units,
so `utf16Length` in `app/lib/ui/format/text_offsets.dart` is the one place that reads `String.length`.
STR-2 allows only a top-level `final x = RegExp(...)`; a `static final` field is also a violation.
STR-4 flags a statically nullable type; `dynamic` is not flagged. STR-5 is MONEY-7, which already bans
`Decimal.toString()` and Decimal interpolation outside its three seams; no second check reports it.

DEPR-1 and DEPR-2 report the analyzer's own deprecation message, which names the replacement; they
do not print `DEPR-1` or `DEPR-2`. `deprecated_member_use` is a pure analyzer diagnostic with no lint
rule of that name. `deprecated_member_use_from_same_package` is a lint that `very_good_analysis`
enables, and it never fires without that `linter.rules` entry.

The root `analysis_options.yaml` lists only what differs from `very_good_analysis`. A lint row needs
no severity override, because `dart analyze --fatal-infos --fatal-warnings` fails on every finding.
`close_sinks` is the exception: the base set ignores it, so the root enables the lint and sets
`close_sinks: error`. LINT-3 merges the root file over the pinned base set, resolved through
`.dart_tool/package_config.json`, and reports a lint of `requiredLints` or a strict mode that is
not in effect. A base set that cannot be resolved is reported.
`banned_tracker_test.dart` checks the same effective set and requires every lint that a row names.

MONEY-5 reports `toBigInt().toInt()` only as one chain. A whole `BigInt` kept in a local is the form
for a value whose range is checked before `toInt()`, so it is not reported.

DATE-5 excludes nothing: in `app/lib/boot/clock_providers.dart`, the boot clock, it reports only
`DateTime.now()` read as epoch milliseconds or microseconds, which is never a valid ID or time
source.

DATE-7 (comparing `DateTime` values with different `isUtc`) has no row. `isUtc` is a runtime value that
no static check sees, and DATE-1 to DATE-5 remove every source of a non-UTC value in app and package
code.

DATE-9 is the widening of `MONEY-1` and `BOUND-2` to `packages/analysis/lib`. It has
no row of its own.

ENUM-6 is a plugin rule, not the `no_default_cases` lint. That lint reports `default:` only and
does not see `_ =>` or `case _:`. The plugin rule checks all three forms and sealed types, and keeps
the lint's alternative in its message. It also reports an unguarded variable or fieldless object
pattern whose type covers the whole switched type, such as `final other` or `Object()`. A pattern
that names a subtype, such as `Circle _`, stays allowed.

WIDG-4 and WIDG-10 treat a child list as fixed when every part has a size known from the source: literals, `const`
values, enum `values`, unmodified `final` locals holding a literal, and `map`, `where` or `indexed` views of those. A
loop or spread over anything else is dynamic, also inside `if`. WIDG-10 finds the `Column` through `child:` arguments and
`final` locals. WIDG-5 looks for an outer scrollable up to the nearest method or callback; closures that return widgets
count as part of the tree. WIDG-7 reads list positions from builder, `generate`, `mapIndexed`, `indexed` and
`asMap().entries` indexes.

I18N-5 checks `app/lib` and allows `DateFormat` and `NumberFormat` only in `app/lib/ui/format/`, where every
construction passes a locale (`formatLocale` in `format_locale.dart`). I18N-7 reports an `Icon` or `Image` inside a tap
target (an `onTap`, `onPressed`, `onLongPress` or `onDoubleTap` handler) unless it has a `semanticLabel`, a `Semantics`,
`Tooltip` or `IconButton(tooltip:)` ancestor, or the tap target contains a `Text`. I18N-8 passes a `GestureDetector` or
`InkWell` with a `Semantics` ancestor, a `Semantics` descendant or a `Text` descendant. Both follow local variables
within one member, and both count descendants in the widget tree only: builder closures count, callbacks do not. I18N-11 reports a `Text` whose first argument reads a `String` getter named `name`, `title`, `label`,
`note`, `memo`, `description` or `payee` declared in `package:domain`, or `name`, `note`, `memo` or `payee` declared in
`package:spendwise`, when it lacks `maxLines` or `overflow`. I18N-13 reports a `Semantics` that sets
`excludeSemantics: true` without `onTap` or `onLongPress`, when it sets `button` to anything but `false` or its subtree
has a tap handler, because the exclusion drops the child's actions and a screen reader cannot activate the control. A
`Semantics` with `enabled: false` passes.

LIFE-7 also reports a registration in a method, top-level function or local function of the same
file that `build` calls, directly or through another helper, including a builder passed as a
tear-off. A helper reached only from an event callback is allowed.

LIFE-2 matches subtypes of the listed types. It accepts a release in `dispose`, in a same-class
method that `dispose` calls, in a `for` loop over a list literal of fields, or in a `ref.onDispose`
callback. A class that is not a `State` and has no `dispose` may release in its own `cancel`. A
synchronous iterable callback, such as `forEach`, runs as part of the code around it for LIFE-1,
LIFE-3, LIFE-6, LIFE-7 and NAV-4. A lazy one, such as `map` or `where`, does so only when the same
code reads the result, directly or through a local variable. LIFE-6 allows futures in a `build` that returns a `Future`,
`FutureOr` or `Stream`, so notifier builds may await.

RIVER-5 and RIVER-6 treat a widget or notifier `build`, its builder closures and the create callback
of a provider or of its `overrideWith` as "build", together with the synchronous iterable callbacks and the local functions
called from them. `ref.read(x.notifier)` is allowed there for one-time command access. RIVER-9
accepts `autoDispose` or `isAutoDispose: true`. RIVER-10 also reports a static final of the enclosing
class type that a factory constructor or static getter of that class returns.
RIVER-9 checks `app/lib/ui` only; providers in `boot/`, `ledger/`, `settings/` and `persistence/` live for the app and stay keep-alive. RIVER-10 bans
singletons declared in project code; Flutter framework `.instance` bindings stay allowed.
The RIVER rules check `app/lib` only; tests may use `ProviderContainer` and `requireValue`.
`riverpod_lint` 3.2.0 was evaluated and not adopted: its `protected_notifier_properties` overlaps
RIVER-1 only for notifier types, and the package needs Dart 3.13 and a pinned `riverpod`.

The SEAM rules check lib code only (`app/lib` and the `packages/*/lib` directories except
`spendwise_lints`); tests, `tool/` and `app/tool/` are out of scope. SEAM-1 allows `dart:io` in
`database_connection_native.dart`, which still may not use `Platform`, `defaultTargetPlatform` or
`kIsWeb`. SEAM-7 reports `toLowerCase()` on a `String` receiver named `id`, or ending in `Id` or
`ID`, anywhere except inside `normalizedID`; names, queries and file strings are not IDs. SEAM-9
matches a bare `compute(`, and under `app/lib` also an import-prefixed one such as
`foundation.compute(`, but never a member such as `CategoryTotals.compute(`. SEAM-11 is not
applied to `packages/ocr`, which owns the platform channels.
| ERR-3 | throw of the caught value inside a catch block | use rethrow; use_rethrow_when_possible fails the analyze run | lint | none | #720 | enforced |
| ERR-5 | throw or control flow inside finally | move the logic out of finally; throw_in_finally and control_flow_in_finally fail the analyze run | lint | none | #720 | enforced |
| ERR-1 | catch without an on clause | catch a specific type | regex | none | #720 | enforced |
| ERR-9 | empty catch block | handle the error or rethrow | regex | none | #720 | enforced |
| ERR-2 | a catch clause on type Object outside the boundary files | catch a specific type | regex | app/lib/main.dart, app/lib/boot/app_boot.dart, app/lib/ledger/analysis_cache.dart, app/lib/persistence/store/drift_store_scheduling.dart, packages/domain/lib/src/ledger_state/mutators/ledger_state_transaction.dart | #720 | enforced |
| ERR-4 | Future.catchError | use try and catch | regex | none | #720 | enforced |
| ERR-8 | dart:io exit calls | set exitCode and return from main | regex | none | #720 | enforced |
| ERR-6 | throwing an Error subtype for a recoverable failure in domain, analysis, ocr and app code outside ui | use a typed exception such as LedgerError | plugin | none | #720 | enforced |
| ERR-7 | assert used for input validation in domain, analysis, ocr and app code outside ui | use a typed exception; release builds strip assert. A debug-only assert(() { ... }()) block and debugAssert calls are allowed | plugin | none | #720 | enforced |
| TYPE-1 | the null assertion operator ! | use firstOrNull, a guard clause, or pattern matching | plugin | none | #721 | enforced |
| TYPE-2 | as casts outside the JSON mappers | use an is check or a switch on a sealed type | plugin | app/lib/persistence/mappers/ | #721 | enforced |
| TYPE-3 | non-final late | use late final or a constructor argument | plugin | none | #721 | enforced |
| TYPE-4 | dynamic outside the JSON mappers, except as the type argument of a Flutter route type | use Object? with an is check | plugin | app/lib/persistence/mappers/ | #721 | enforced |
| TYPE-5 | first, last, single, reduce and elementAt on an iterable | use firstOrNull, lastOrNull, singleOrNull or fold | plugin | none | #721 | enforced |
| TYPE-6 | firstWhere with orElse | use firstWhereOrNull | regex | none | #721 | enforced |
| TYPE-7 | cast<T>() | use whereType<T>() | regex | none | #721 | enforced |
| TYPE-8 | .sort on a list the function does not own | sort a copy | plugin | none | #721 | enforced |
| TYPE-9 | mutating a collection while iterating it | iterate a copy | plugin | none | #721 | enforced |
| TYPE-10 | HashMap and HashSet | use LinkedHashMap or Map for deterministic order | regex | none | #721 | enforced |
| TYPE-11 | a lazy Iterable stored in a field | store toList() or toSet() | plugin | none | #721 | enforced |
| TYPE-12 | forEach with an async closure | use a for loop with await | plugin | none | #721 | enforced |
| TYPE-13 | comparing or removing unrelated types | use unrelated_type_equality_checks and collection_methods_unrelated_type | lint | none | #721 | enforced |
| TYPE-14 | null-handling pitfalls | use cast_nullable_to_non_nullable, null_check_on_nullable_type_parameter, parameter_assignments | lint | none | #721 | enforced |
| TYPE-15 | future-typing pitfalls | use avoid_futureor_void, avoid_void_async | lint | none | #721 | enforced |
| TYPE-16 | equality pitfalls | use hash_and_equals, avoid_implementing_value_types, test_types_in_equals | lint | none | #721 | enforced |
| TYPE-17 | hand-written == and hashCode in app and analysis code | use Equatable; domain keeps hand-written equality | regex | none | #721 | enforced |
| ASYNC-1 | an unawaited future | await it, or mark deliberate fire-and-forget with unawaited(...); unawaited_futures fails the analyze run | lint | none | #722 | enforced |
| ASYNC-2 | await in a for-in loop over independent work outside a transaction | use Future.wait | plugin | none | #722 | enforced |
| ASYNC-3 | a Stream subscription without cancel and a sink without close | cancel and close them; cancel_subscriptions and close_sinks fail the analyze run | lint | none | #722 | enforced |
| ASYNC-4 | an Isolate.run or runInIsolate closure that captures this, ref or context | pass data as arguments | plugin | none | #722 | enforced |
| ASYNC-5 | sync file IO in lib | use the async variants | regex | none | #722 | enforced |
| ASYNC-6 | sleep() and Isolate.spawn | use Future.delayed through app/lib/boot/app_timer.dart, and runInIsolate from app/lib/boot/compute_runner.dart | regex | none | #722 | enforced |
| ASYNC-7 | Future.then chain | use async and await | regex | none | #722 | enforced |
| DATA-1 | customStatement, customSelect, customUpdate, customInsert and customWriteReturning outside app/lib/persistence/database/ | use typed drift queries | regex | app/lib/persistence/database/ | #723 | enforced |
| DATA-3 | a drift .get() without a limit | paginate or limit | plugin | app/lib/persistence/store/drift_store_loading.dart | #723 | enforced |
| DATA-4 | more than one drift write in one function outside a transaction | wrap in transaction | plugin | none | #723 | enforced |
| DATA-5 | a drift .watch() stream whose result is dropped | cancel it | plugin | none | #723 | enforced |
| DATA-6 | editing or deleting a released drift schema snapshot | add a new migration step | git | none | #723 | enforced |
| DATA-8 | Map<String, dynamic> and Map<String, Object?> outside the JSON mappers | use a typed model | plugin | app/lib/persistence/mappers/ | #723 | enforced |
| LINT-1 | an analyze run that lets info-level lints pass | run dart analyze with --fatal-infos | config | none | #728 | enforced |
| LINT-2 | a package with its own lint list or plugin settings | include only the shared root analysis_options.yaml, which alone loads spendwise_lints by its path | config | packages/spendwise_lints/analysis_options.yaml | #728 | enforced |
| LINT-3 | a weakened or unpinned shared lint set | keep very_good_analysis pinned with every vetted lint enabled | config | none | #728 | enforced |
| LINT-4 | an analyze run that lets warnings pass | run dart analyze with --fatal-warnings | config | none | #728 | enforced |

The TYPE rules check lib code only (`app/lib` and the `packages/*/lib` directories except
`spendwise_lints`); tests, `tool/` and `app/tool/` are out of scope. TYPE-1 and TYPE-5 have no guard
exemption: a null check or `isEmpty` guard in the same function does not allow `!` or `.first`.
TYPE-4 allows `dynamic` only as a type argument of a type that extends Flutter's `Route`, such as
`ModalRoute<dynamic>` and `AppSheetRoute<dynamic>`. TYPE-8 allows `.sort` only on a local variable
initialized in the same function from a fresh list (a list literal, `toList()`, `sublist(...)` or a
`List` constructor, a cascade on one of these, or a conditional of two of them) that is never
reassigned, or directly on such an expression in a cascade. TYPE-9 follows lazy views such as
`where`, `map` and `keys` back to their collection, reports a new key written to a map while its
keys or entries are iterated, and allows a mutation that `return` or `break` follows at once. TYPE-13 names
`collection_methods_unrelated_type`, which replaced `iterable_contains_unrelated_type` and
`list_remove_unrelated_type`. The TYPE lints fail in every file, tests included. TYPE-17 covers
`app/lib` and `packages/analysis/lib`; `packages/domain` keeps hand-written equality.

The ASYNC rules check lib code (`app/lib` and the `packages/*/lib` directories except
`spendwise_lints`), except ASYNC-7, which checks every Dart file in the tree, tests and `tool/`
included. ASYNC-1 keeps `unawaited(...)` as the marker for deliberate fire-and-forget calls; the
reason is the name of the enclosing method, because Dart source carries no comments. ASYNC-2 reports
a for-in loop or a collection `for` whose body awaits one call that reads the loop variable (or a
local derived from it) and discards or collects its result, with no other await, assignment,
increment, `return`, `break`, `continue` or `throw` in the body. Collecting means passing the
result to `add` on a list or set that the awaited call does not read. It never reports an index or
`while` loop, an `await for`, or any loop inside a `transaction` callback, where writes must run in
order. ASYNC-3 names `cancel_subscriptions` and `close_sinks`. ASYNC-4 checks the
closure or instance method tear-off passed to `Isolate.run` or `runInIsolate` and reports `this`, an implicit instance member,
or any variable whose type is `Ref`, `WidgetRef`, `BuildContext` or a `State`; plain data captured
from a local stays allowed. ASYNC-5 matches the `*Sync(` file, directory and link calls;
SEAM-13 bans every `Process` call. `avoid_slow_async_io` is not used because it flags the
async calls this rule asks for. ASYNC-6 reports `sleep(` and `Isolate.spawn`; SEAM-9 keeps
`Isolate.run` and `compute(`.

DATA-2 is MONEY-13 and DATA-7 is SEAM-10; no second check reports them. DATA-1 covers the whole raw SQL
family and checks `app/lib` only, because tests build corrupt databases with raw SQL. DATA-3 reports a
`get()` on a drift select whose chain, cascade or stored query has no `limit`; `getSingle` and
`getSingleOrNull` are exempt, and `drift_store_loading.dart` is the one place that reads whole tables
because `LedgerState` holds the full ledger in memory. DATA-4 counts the writes on each execution path of
one function (a `switch` or `if` takes its widest branch, a write in a loop or in a callback run per
element (`map`, `forEach`, `expand`, `Future.forEach`, `List.generate` and similar) counts twice, a
same-file helper that writes counts once per call or tear-off, and a `batch` or a table shortcut such as
`insertAll` counts once) and skips the callback of a `transaction`. DATA-5 reports a drift `watch`, `watchSingle` or `watchSingleOrNull` chain that ends as a
statement; ASYNC-3 enforces the cancel of a stored subscription. DATA-6 is the `git` mechanism:
`tool/git_rules.dart` fails when a file under `app/drift_schemas/` is modified, deleted or renamed
against `--base`; `--staged` compares the index, and `--all` the working tree, with the merge base
with `origin/main`. When `origin/main` does not exist, `--staged` compares with `HEAD` and `--all`
skips the rule. DATA-8 also bans
`Map<String, Object?>` and `Map<String, Object>`, because TYPE-4 already reports the `dynamic` form.

The BOUND rules enforce the module boundaries in `.agents/rules/code-quality.md`. BOUND-3 is the layer
order: `domain` imports none of `analysis`, `ocr` or `app`; `analysis` imports none of `app` or
`ocr`; `ocr` imports none of the others. BOUND-4, 5, 11 to 17 are analyzer lints, so they fail on every
file; `duplicate_import` and `unnecessary_import` are compiler diagnostics that fail the same way. BOUND-8 and BOUND-21
are `graph` rules: BOUND-8 reports every file of a file-level import cycle (imports and exports,
including conditional ones, over the `lib/`, `test/`, `integration_test/`, `test_driver/`, `tool/`
and `bin/` files of every package) when any file of the cycle is in
the checked set; BOUND-21 compares each `pubspec.yaml` dependency with the `package:` imports of that
package's Dart files and its `analysis_options.yaml`, and checks a package when any of its files is
in the checked set. `build_runner`, `drift_dev` and `coverage` are command-line tools with no import,
so BOUND-21 skips them. BOUND-23 follows imports and exports from each `app/lib/ui/` file and reports
the file at its own import that starts the shortest chain to Drift or a banned folder; it never
follows a chain through a second UI file, and with a changed set it reports a chain only when one of
its files is in the set.

BOUND-24 and BOUND-25 keep the layer order of `app/lib/ui/`, highest first: `shell/`, `money/`, the
features, `common/`, then `format/`, `theme/`, `strings/` and `symbol_map.dart` as one base layer. A
file imports its own folder and lower layers only, and a feature never imports another feature.
Every folder that is not named here is a feature. Both rules follow imports and exports through files
outside `app/lib/ui/` and stop at the first UI file, and neither has an exception list. BOUND-24
reports every offending pair of a UI file and the UI file it reaches. BOUND-25 applies the same order
to each Dart file under `app/test/ui/<folder>/`, reports its shortest offending chain, and reports a
file that sits directly under `app/test/ui/`.
With a changed set, both report a chain only when one of its files is in the set.

BOUND-26 and BOUND-27 keep the integration flow selection narrow; see
`docs/knowledge/integration-flows.md`. BOUND-26 is an allowlist for the files under
`app/integration_test/flows/`: `dart:` libraries, `package:domain/`, `package:test_support/`,
`../support/flow_test.dart`, `expectations.dart`, `ledger_queries.dart`, `seed.dart` and
`../support/robots/<name>_robot.dart`. It reads conditional imports on a `dart.` condition and either
quote style. BOUND-27 takes its features from the import graph: each folder of `app/lib/ui/` that is a
feature, and `app/lib/import/`. Each has `app/integration_test/support/robots/<folder>_robot.dart`,
which directly imports a file of that feature. No robot reaches a file of another feature, directly
or through other files, and a robot named after no feature reaches none. The rule does not follow
`flow_app.dart`, which boots the whole app. With a changed set, a missing robot or missing direct
import is reported when a file of its feature or any robot is in the set, and a wrong reach when a
file of its chain is in the set.

BOUND-9, 10, 19 and 20 are `pubspec` rules that read `dependencies`,
`dev_dependencies` and `dependency_overrides` of every package listed in `tool/packages.txt`, plus the root and
`lint_canary` pubspecs.
With `--staged`, the regex, `pubspec`, `graph`, `config` and `hygiene` rules read the staged
content.

The TEST rules parse test files with the `analyzer` package (syntax only, `tool/test_rules.dart`), so
code inside string literals never matches. Their mechanism column reads `regex` because
`tool/conventions.dart` runs them. TEST-2 reports a test whose assertions are all `isNotNull`,
`isNot(null)` or `anything`; TEST-11 counts `expect*`, `assert*` and `verify*` calls as assertions.
TEST-4 allows `pump` with a named constant. TEST-5 covers `Random()` only, because DATE-5 bans
`DateTime.now()`. TEST-7 covers every `testWidgets`. TEST-8 allows state that a `setUp` of the
declaring scope reassigns or clears, directly or through a helper. TEST-9 skips `tool/` and `spendwise_lints` tests, whose subject is
files. TEST-10 replaces the earlier `golden-test` rule; `mocktail` is allowed and BOUND-9 covers
`mockito` in a pubspec. TEST-13 and TEST-14 are syntactic guards: TEST-14 cannot see that a plain
closure returns a future, and it reports a `throws*` matcher on a direct call, which belongs in a
closure.

TYPE-6 and STR-2 also parse the source. TYPE-6 reports only the `orElse` of `firstWhere`,
`lastWhere` and `singleWhere`. STR-2 allows any `RegExp(` in the initializer of a top-level final,
outside a closure.

The HYG rules guard repository hygiene. The `hygiene` mechanism in `tool/hygiene_rules.dart`,
`tool/dependency_registry.dart` and `tool/knowledge_rules.dart` checks every kind of tracked file, not
only Dart sources: the edited ones in the PR gate and all of them with `--all`. There is no HYG-4
row: an unused dependency is BOUND-21, and no second check reports it. An `any` version and a git
source stay under BOUND-20. HYG-1 reads the repository's `.gitignore` files only, and a committed
`.env` file is also reported by HYG-7. With `--staged`, the file rules read the staged content.
HYG-6 reports a stale row when any pubspec is edited. When a `.gitignore` is edited, HYG-1 reports
every tracked file it matches. HYG-14 matches any `goldens/` directory and `.png` or `.jpg` files
under a `test/` directory. HYG-8 scans the history of the checked-out
commit on a pull request or push, and of every branch on the weekly run. `.gitleaksignore` lists confirmed false positives in history
by exact fingerprint; a real secret is rotated and never listed. HYG-11 skips trailing whitespace in Markdown, and skips
`app/drift_schemas/` because DATA-6 forbids editing a released snapshot. HYG-12 reads the YAML under
`.github/`; it recognizes `uses:`, `image:`, `container:` and references to a named registry, so a
bare Docker Hub name inside a shell command is not seen. HYG-5 and HYG-8 run only in CI. HYG-16 to
HYG-18 check the whole knowledge base when any file under `docs/knowledge/` or `.greptile/files.md`
is added, edited or deleted. `INDEX.md` counts as an entry for HYG-16 and HYG-17.
