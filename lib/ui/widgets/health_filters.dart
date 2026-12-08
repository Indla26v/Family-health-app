import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'common.dart';
import 'motion.dart';

bool matchesHealthSearch(String query, Iterable<String> names) =>
    query.isEmpty || names.any((name) => name.toLowerCase().contains(query));

class HealthDateRange {
  const HealthDateRange(this.start, this.end, {this.startTime, this.endTime});

  final DateTime start, end;
  final TimeOfDay? startTime, endTime;

  DateTime get dayAfterEnd => DateTime(end.year, end.month, end.day + 1);
  DateTime get startAt => DateTime(
    start.year,
    start.month,
    start.day,
    startTime?.hour ?? 0,
    startTime?.minute ?? 0,
  );
  DateTime get endBefore {
    final time = endTime;
    if (time == null) return dayAfterEnd;
    // Include readings through the last second of the selected minute.
    return DateTime(end.year, end.month, end.day, time.hour, time.minute + 1);
  }

  bool get isValid => startAt.isBefore(endBefore);
}

Future<HealthDateRange?> pickHealthDateRange(
  BuildContext context, {
  required HealthDateRange initial,
  required DateTime firstDate,
  required DateTime lastDate,
}) => showModalBottomSheet<HealthDateRange>(
  context: context,
  showDragHandle: true,
  sheetAnimationStyle: sheetMotion(context),
  useSafeArea: true,
  isScrollControlled: true,
  builder: (_) =>
      _RangeSheet(initial: initial, firstDate: firstDate, lastDate: lastDate),
);

class _RangeSheet extends StatefulWidget {
  const _RangeSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
  });

  final HealthDateRange initial;
  final DateTime firstDate, lastDate;

  @override
  State<_RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<_RangeSheet> {
  late DateTime start = widget.initial.start;
  late DateTime end = widget.initial.end;
  late TimeOfDay? startTime = widget.initial.startTime;
  late TimeOfDay? endTime = widget.initial.endTime;

  Future<void> _pickDate({required bool isStart}) async {
    final c = context.c;
    final date = await showDatePicker(
      context: context,
      initialDate: isStart ? start : end,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      helpText: isStart ? 'Start date' : 'End date',
      builder: (context, child) => DatePickerTheme(
        data: DatePickerThemeData(
          backgroundColor: c.surface,
          surfaceTintColor: Colors.transparent,
          headerForegroundColor: c.text,
          dividerColor: c.border,
          todayBorder: BorderSide(color: c.accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadiusCard),
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted || date == null) return;
    setState(() {
      if (isStart) {
        start = date;
        if (start.isAfter(end)) end = start;
      } else {
        end = date;
        if (end.isBefore(start)) start = end;
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final c = context.c;
    final time = await showTimePicker(
      context: context,
      initialTime: isStart
          ? startTime ?? const TimeOfDay(hour: 0, minute: 0)
          : endTime ?? const TimeOfDay(hour: 23, minute: 59),
      helpText: isStart ? 'Start time' : 'End time',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: c.surface,
            padding: MediaQuery.sizeOf(context).width < 360
                ? const EdgeInsets.fromLTRB(4, 20, 4, 12)
                : null,
            dialBackgroundColor: c.surfaceAlt,
            dialHandColor: c.accent,
            hourMinuteColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? c.accentTint
                  : c.surfaceAlt,
            ),
            hourMinuteTextColor: c.text,
            dayPeriodColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? c.accentTint
                  : c.surface,
            ),
            dayPeriodTextColor: c.text,
            dayPeriodBorderSide: BorderSide(color: c.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusCard),
            ),
            hourMinuteShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusInput),
            ),
            dayPeriodShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusInput),
            ),
          ),
        ),
        child: child!,
      ),
    );
    if (!mounted || time == null) return;
    setState(() {
      if (isStart) {
        startTime = time;
      } else {
        endTime = time;
      }
    });
  }

  Widget _endpoint({required bool isStart}) {
    final date = isStart ? start : end;
    final time = isStart ? startTime : endTime;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isStart ? 'From' : 'To', style: AppText.title),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickDate(isStart: isStart),
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text(fmtDate(date)),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickTime(isStart: isStart),
              icon: const Icon(Icons.schedule_rounded, size: 18),
              label: Text(time?.format(context) ?? 'Set time'),
            ),
            if (time != null)
              IconButton(
                tooltip: isStart ? 'Clear start time' : 'Clear end time',
                onPressed: () => setState(() {
                  if (isStart) {
                    startTime = null;
                  } else {
                    endTime = null;
                  }
                }),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final range = HealthDateRange(
      start,
      end,
      startTime: startTime,
      endTime: endTime,
    );
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(kSide, 0, kSide, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Custom range', style: AppText.title),
            const SizedBox(height: 12),
            _endpoint(isStart: true),
            const SizedBox(height: 12),
            _endpoint(isStart: false),
            const SizedBox(height: 8),
            Text(
              range.isValid
                  ? 'Times are optional and apply to home and Cult Fit readings.'
                  : 'Choose an end time at or after the start time.',
              style: TextStyle(
                color: range.isValid ? c.textSecondary : c.danger,
              ),
            ),
            const SizedBox(height: 16),
            BigButton(
              label: 'Apply range',
              onTap: range.isValid ? () => Navigator.pop(context, range) : null,
            ),
          ],
        ),
      ),
    );
  }
}
