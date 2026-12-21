import 'package:flutter/material.dart';
import 'package:spendwise/ui/common/lists/section_label.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';
import 'package:spendwise/ui/common/sheets/tray.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';
import 'package:spendwise/ui/shell/shell_sheet_presentation.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';
import 'package:spendwise/ui/theme/user_text_limits.dart';

const _bodyPadding = EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16);

const _rowVerticalPadding = 12.0;

const _labelPadding = EdgeInsetsDirectional.fromSTEB(4, 0, 4, 6);

const _groupGap = 16.0;

Future<String?> openPocketPicker(
  BuildContext context, {
  required List<OverviewPocketGroup> groups,
}) {
  return showAppSheet<String>(
    context,
    presentation: shellSheetPresentation(context),
    presentationResolver: shellSheetPresentation,
    builder: (_) => _PocketPickerSheet(groups: groups),
  );
}

class _PocketPickerSheet extends StatelessWidget {
  const _PocketPickerSheet({required this.groups});

  final List<OverviewPocketGroup> groups;

  @override
  Widget build(BuildContext context) {
    const header = AppPickerHeader(title: overviewPocketPickerTitle);
    final body = Padding(
      padding: _bodyPadding,
      child: _PocketGroupList(groups: groups),
    );
    return AppSheet(
      header: header,
      body: Material(type: MaterialType.transparency, child: body),
    );
  }
}

class _PocketGroupList extends StatelessWidget {
  const _PocketGroupList({required this.groups});

  final List<OverviewPocketGroup> groups;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return const SizedBox.shrink();
    final sections = <Widget>[];
    for (final group in groups) {
      if (sections.isNotEmpty) sections.add(const SizedBox(height: _groupGap));
      sections.add(
        PocketGroupSection(key: ValueKey(group.accountID), group: group),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }
}

class PocketGroupSection extends StatelessWidget {
  const PocketGroupSection({super.key, required this.group});

  final OverviewPocketGroup group;

  @override
  Widget build(BuildContext context) {
    final label = SectionLabel(group.accountName, padding: _labelPadding);
    final rows = [
      for (final pocket in group.pockets)
        PocketRow(key: ValueKey(pocket.id), pocket: pocket),
    ];
    final tray = Tray(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      child: Column(children: rows),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [label, tray],
    );
  }
}

class PocketRow extends StatelessWidget {
  const PocketRow({super.key, required this.pocket});

  final OverviewPocketChoice pocket;

  @override
  Widget build(BuildContext context) {
    final style = context.text.body.copyWith(color: context.colors.text);
    return InkWell(
      onTap: () => Navigator.of(context).pop(pocket.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _rowVerticalPadding),
        child: Text(
          pocket.name,
          style: style,
          maxLines: userNameMaxLines,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
