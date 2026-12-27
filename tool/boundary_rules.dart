import 'boundary_lines.dart';
import 'convention_rule.dart';
import 'findings.dart';
import 'source_roots.dart';

final boundaryConventionRules = <ConventionRule>[
  ConventionRule(
    id: 'BOUND-2',
    group: boundariesGroup,
    banned: 'Flutter, dart:ui or dart:io import in domain and analysis code',
    alternative: 'keep domain and analysis pure Dart',
    pattern: RegExp(
      "$directivePrefix'(?:package:(?:flutter|material_ui|cupertino_ui)|dart:(?:ui|io))",
    ),
    include: domainAndAnalysisRoots,
  ),
  ConventionRule(
    id: 'BOUND-1',
    group: boundariesGroup,
    banned: 'app/lib/ui import from ledger/, settings/ or import/',
    alternative:
        'read through a view model or a boot/ contract; only the pure preference '
        'value files in settings/ are allowed',
    pattern: RegExp(
      "$directivePrefix'package:spendwise/(?:ledger|settings|import)/",
    ),
    include: uiRoots,
    allowedLines: const [
      "package:spendwise/settings/appearance.dart'",
      "package:spendwise/settings/breakdown_preferences.dart'",
      "package:spendwise/settings/chart_colours.dart'",
      "package:spendwise/settings/chosen_source_ids.dart'",
      "package:spendwise/settings/display_preferences.dart'",
      "package:spendwise/settings/overview_widget_kind.dart'",
    ],
  ),
  ConventionRule(
    id: 'BOUND-22',
    group: boundariesGroup,
    banned: 'app/lib/boot import or export of app/lib/ui/',
    alternative: 'move the shared type below ui/',
    pattern: RegExp("$directivePrefix'package:spendwise/ui/"),
    include: bootRoots,
  ),
  ConventionRule(
    id: 'BOUND-3',
    group: boundariesGroup,
    banned:
        'a package importing a package above or beside it in the layer order',
    alternative: 'depend downward only: app, then analysis, then domain',
    pattern: RegExp("$directivePrefix'package:(?:analysis|ocr|spendwise)/"),
    include: layeredPackageRoots,
    seamPatterns: {
      'packages/analysis/': RegExp(
        "$directivePrefix'package:(?:ocr|spendwise)/",
      ),
      'packages/ocr/': RegExp(
        "$directivePrefix'package:(?:domain|analysis|spendwise)/",
      ),
    },
  ),
  ConventionRule(
    id: 'BOUND-6',
    group: boundariesGroup,
    banned:
        'persistence or drift import outside app/lib/boot/ and app/lib/persistence/',
    alternative:
        'depend on the domain contracts and register the store in app/lib/boot/',
    pattern: RegExp(
      "$directivePrefix'package:(?:spendwise/persistence/|drift/)",
    ),
    include: appLibRoots,
    exclude: persistenceSeams,
  ),
  const ConventionRule(
    id: 'BOUND-7',
    group: boundariesGroup,
    banned: 'material_ui and cupertino_ui imported in one file',
    alternative: 'use one design system per file',
    lineFinder: mixedDesignSystemLines,
    include: flutterRoots,
  ),
  ConventionRule(
    id: 'BOUND-26',
    group: boundariesGroup,
    banned:
        'a flow import or export other than dart:, domain, test_support, robots '
        'and flow support files',
    alternative: 'put the screen access in a robot under support/robots/',
    pattern: flowImportOutsideAllowlist,
    include: flowRoots,
  ),
  ConventionRule(
    id: 'BOUND-18',
    group: boundariesGroup,
    banned:
        'Flutter widget library import outside app/lib/ui/ and app/lib/main.dart',
    alternative: 'keep widgets and rendering in app/lib/ui/',
    pattern: RegExp(
      directivePrefix +
          r"'package:(?:flutter/(?:widgets|rendering|painting)\.dart'|(?:material|cupertino)_ui/)",
    ),
    include: appLibRoots,
    exclude: widgetSeams,
  ),
];
