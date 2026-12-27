import 'dart:math' as math;

import 'package:domain/domain.dart' show Account;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/inputs/day_wheel.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/theme/edge_border.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

const _statementDayFieldLabel = 'Statement Day';
const _statementDayUnsetLabel = 'Select';

const EdgeInsets _noPadding = EdgeInsets.zero;
const int _firstDay = Account.minStatementDay;
const int _lastDay = Account.maxStatementDay;
const _sheetTitle = 'Statement day';
const _maxDigits = 2;
const _doneLabel = 'Done';
const _rowHeight = 48.0;
const _visibleRows = 5;
const _selectionRadius = 14.0;
const _wheelPadding = EdgeInsets.symmetric(horizontal: 16);
const _fieldBorderWidth = 2.0;
const _editIconSize = 20.0;
const _editTapTarget = 48.0;
const double _fullWidth = double.infinity;
const _maxWheelShare = 0.4;
const _editLabel = 'Type the day';
const _fieldLabel = 'Statement day, $_firstDay to $_lastDay';
const _invalidHint = 'Enter a day from $_firstDay to $_lastDay';

int? parseStatementDay(String text) {
  final day = int.tryParse(text);
  if (day == null || day < _firstDay || day > _lastDay) return null;
  return day;
}

class StatementDayPicker extends StatelessWidget {
  const new({
    required this.selected,
    required this.onSelected,
    super.key,
    this.sheetPresentation,
  });

  final int? selected;
  final ValueChanged<int> onSelected;

  final AppSheetPresentation Function(BuildContext)? sheetPresentation;

  @override
  Widget build(BuildContext context) {
    final day = selected;
    final dayLabel = day == null ? _statementDayUnsetLabel : '$day';
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: _noPadding,
        title: const Text(_statementDayFieldLabel),
        trailing: Text(dayLabel),
        onTap: () => _pick(context),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final chosen = await showPickerAppSheet<int>(
      context,
      presentation: sheetPresentation,
      builder: (_) => _StatementDaySheet(initialDay: selected ?? _firstDay),
    );
    if (!context.mounted || chosen == null) return;
    onSelected(chosen);
  }
}

class _StatementDaySheet extends StatefulWidget {
  const new({required this.initialDay});

  final int initialDay;

  @override
  State<_StatementDaySheet> createState() => _StatementDaySheetState();
}

class _StatementDaySheetState extends State<_StatementDaySheet> {
  late final FixedExtentScrollController _wheel = FixedExtentScrollController(
    initialItem: widget.initialDay - _firstDay,
  );
  late final TextEditingController _field = TextEditingController();
  final FocusNode _focus = FocusNode();
  int? _chosenDay;
  bool _editing = false;

  int get _day => _chosenDay ?? widget.initialDay;

  bool get _valid => !_editing || parseStatementDay(_field.text) != null;

  @override
  void dispose() {
    _wheel.dispose();
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startEditing() {
    if (_editing) {
      _focus.requestFocus();
      return;
    }
    _field.text = '$_day';
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _stopEditing() {
    if (!_editing) return;
    setState(() => _editing = false);
  }

  void _onTyped(String text) {
    final day = parseStatementDay(text);
    if (day != null) {
      _chosenDay = day;
      _wheel.jumpToItem(day - _firstDay);
    }
    setState(() {});
  }

  bool _onScroll(ScrollStartNotification notification) {
    if (notification.dragDetails != null) _stopEditing();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final done = TextButton(
      key: pickerDoneKey,
      onPressed: _valid ? () => Navigator.of(context).pop(_day) : null,
      child: const Text(_doneLabel),
    );
    final scaledRow = MediaQuery.textScalerOf(context).scale(_rowHeight);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final fitExtent = screenHeight * _maxWheelShare / _visibleRows;
    final itemExtent = math.max(_rowHeight, math.min(scaledRow, fitExtent));
    final wheel = DayWheel(
      controller: _wheel,
      itemExtent: itemExtent,
      onChanged: (day) => _chosenDay = day,
      onScrollStart: _onScroll,
      onPointerDown: _stopEditing,
    );
    final field = _DayField(
      controller: _field,
      focusNode: _focus,
      valid: _valid,
      onDragStart: _stopEditing,
      onChanged: _onTyped,
    );
    final pencil = Align(
      alignment: AlignmentDirectional.centerEnd,
      child: _EditButton(onPressed: _startEditing),
    );
    final fieldRow = SizedBox(height: itemExtent, child: field);
    final stack = Stack(
      alignment: Alignment.center,
      children: [
        _SelectionHighlight(height: itemExtent),
        wheel,
        if (_editing) fieldRow,
        pencil,
      ],
    );
    final height = itemExtent * _visibleRows;

    return AppPickerSheet(
      title: _sheetTitle,
      trailing: done,
      body: Padding(
        padding: _wheelPadding,
        child: SizedBox(height: height, child: stack),
      ),
    );
  }
}

class _EditButton extends StatelessWidget {
  const new({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      Icons.edit,
      size: _editIconSize,
      color: context.colors.subtext,
    );
    final button = IconButton(
      onPressed: onPressed,
      icon: icon,
      tooltip: _editLabel,
      padding: _noPadding,
      constraints: const BoxConstraints.tightFor(
        width: _editTapTarget,
        height: _editTapTarget,
      ),
    );

    return Semantics(
      label: _editLabel,
      button: true,
      excludeSemantics: true,
      onTap: onPressed,
      child: button,
    );
  }
}

class _SelectionHighlight extends StatelessWidget {
  const new({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final decoration = BoxDecoration(
      color: colors.interactionSurface,
      borderRadius: BorderRadius.circular(_selectionRadius),
      border: fullEdgeBorder(colors),
    );
    return SizedBox(
      width: _fullWidth,
      height: height,
      child: DecoratedBox(decoration: decoration),
    );
  }
}

class _DayField extends StatelessWidget {
  const new({
    required this.controller,
    required this.focusNode,
    required this.valid,
    required this.onDragStart,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool valid;
  final VoidCallback onDragStart;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(_selectionRadius);
    final errorBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: colors.error, width: _fieldBorderWidth),
    );
    final bandBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: edgeSide(colors),
    );
    final border = valid ? bandBorder : errorBorder;
    final style = context.text.large.copyWith(
      color: valid ? colors.text : colors.error,
      fontWeight: SpendWiseText.semibold,
    );
    final decoration = InputDecoration(
      border: border,
      enabledBorder: border,
      focusedBorder: border,
      contentPadding: _noPadding,
      filled: true,
      fillColor: colors.interactionSurface,
    );

    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(_maxDigits),
      ],
      style: style,
      decoration: decoration,
      onChanged: onChanged,
    );
    final semantic = Semantics(
      label: _fieldLabel,
      hint: valid ? null : _invalidHint,
      child: field,
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: (_) => onDragStart(),
      child: semantic,
    );
  }
}
