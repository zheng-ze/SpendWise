import 'package:flutter/material.dart';

import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/sheet_drag_dismiss.dart';

// MARK: - Show
Future<DateTime?> showDatePickerSheet({
  required BuildContext context,
  required AppSheetPresentation Function(BuildContext) presentation,
  required String title,
  required DateTime today,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  PickerRouteCallback? onRouteCreated,
}) {
  return showPickerAppSheet<DateTime>(
    context,
    presentation: presentation,
    onRouteCreated: onRouteCreated,
    builder: (_) => DatePickerSheet(
      title: title,
      today: today,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

// MARK: - DatePickerSheet
class DatePickerSheet extends StatefulWidget {
  const DatePickerSheet({
    super.key,
    required this.title,
    required this.today,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final String title;
  final DateTime today;
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends State<DatePickerSheet> {
  late DateTime _draft = widget.initialDate;
  int _calendarGeneration = 0;

  bool get _todayInRange {
    final today = DateUtils.dateOnly(widget.today);
    final first = DateUtils.dateOnly(widget.firstDate);
    final last = DateUtils.dateOnly(widget.lastDate);
    return !today.isBefore(first) && !today.isAfter(last);
  }

  void _selectToday() {
    setState(() {
      _draft = DateUtils.dateOnly(widget.today);
      _calendarGeneration++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = TextButton(
      key: pickerDoneKey,
      onPressed: () => Navigator.of(context).pop(_draft),
      child: const Text('Done'),
    );
    final today = TextButton(
      key: pickerTodayKey,
      onPressed: _todayInRange ? _selectToday : null,
      child: const Text('Today'),
    );
    final picker = CalendarDatePicker(
      key: ValueKey(_calendarGeneration),
      initialDate: _draft,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      onDateChanged: (value) => _draft = value,
    );

    final calendar = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: SheetDismissScrollConfiguration(child: picker),
    );

    return AppPickerSheet(
      title: widget.title,
      leading: today,
      trailing: done,
      body: calendar,
    );
  }
}
