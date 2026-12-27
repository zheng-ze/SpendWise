import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/sheet_drag_dismiss.dart';

const _datePickerDoneLabel = 'Done';
const _datePickerTodayLabel = 'Today';

Future<DateTime?> showDatePickerSheet({
  required BuildContext context,
  required AppSheetPresentation Function(BuildContext) presentation,
  required String title,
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
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class DatePickerSheet extends ConsumerStatefulWidget {
  const new({
    required this.title,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    super.key,
  });

  final String title;
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  ConsumerState<DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends ConsumerState<DatePickerSheet> {
  DateTime? _picked;

  DateTime get _draft => _picked ?? widget.initialDate;
  int _calendarGeneration = 0;

  bool _isTodayInRange(DateTime now) {
    final today = DateUtils.dateOnly(now);
    final first = DateUtils.dateOnly(widget.firstDate);
    final last = DateUtils.dateOnly(widget.lastDate);
    return !today.isBefore(first) && !today.isAfter(last);
  }

  void _selectToday() {
    setState(() {
      _picked = DateUtils.dateOnly(ref.read(todayProvider));
      _calendarGeneration++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final todayInRange = _isTodayInRange(ref.watch(todayProvider));
    final done = TextButton(
      key: pickerDoneKey,
      onPressed: () => Navigator.of(context).pop(_draft),
      child: const Text(_datePickerDoneLabel),
    );
    final today = TextButton(
      key: pickerTodayKey,
      onPressed: todayInRange ? _selectToday : null,
      child: const Text(_datePickerTodayLabel),
    );
    final picker = CalendarDatePicker(
      key: ValueKey(_calendarGeneration),
      initialDate: _draft,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      onDateChanged: (value) => _picked = value,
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
