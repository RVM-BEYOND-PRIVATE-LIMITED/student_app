import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/student_cards.dart';

/// The parts of Attendance a month at a time (contract 0.47.0, KP 4 Dec
/// 2026): the month switcher, the month's calendar with each day in its
/// state, the batch chips and each batch's card with its faculty, courses,
/// timing and figures so far. Every 0.47.0 field is optional: a server
/// before migration 196 sends the figures only, and the parts then show
/// what they have.

/// Dates for the month switcher. A date here is a UTC [DateTime] at
/// midnight whose fields are the India date.
abstract final class AttendanceMonths {
  /// [instant]'s date, with no time.
  static DateTime day(DateTime instant) =>
      DateTime.utc(instant.year, instant.month, instant.day);

  /// The first day of [date]'s month.
  static DateTime first(DateTime date) => DateTime.utc(date.year, date.month);

  /// The last day of [month].
  static DateTime last(DateTime month) =>
      DateTime.utc(month.year, month.month + 1, 0);

  /// The first day of the month [by] months from [month].
  static DateTime shift(DateTime month, int by) =>
      DateTime.utc(month.year, month.month + by);

  /// [date] as the API writes a date.
  static String iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// The one range a request asks for: [month], ending [today] in the
  /// current month (at most 31 days; the server takes 62).
  static (String, String) range(DateTime month, DateTime today) {
    final end = last(month);
    final to = end.isAfter(today) ? today : end;
    return (iso(month), iso(to.isBefore(month) ? month : to));
  }

  static const _en = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _hi = [
    'जनवरी',
    'फ़रवरी',
    'मार्च',
    'अप्रैल',
    'मई',
    'जून',
    'जुलाई',
    'अगस्त',
    'सितंबर',
    'अक्टूबर',
    'नवंबर',
    'दिसंबर',
  ];

  /// "December 2026" ("दिसंबर 2026").
  static String name(BuildContext context, DateTime month) =>
      '${monthOnly(context, month.month)} ${month.year}';

  /// The month's name alone, [month] 1 to 12.
  static String monthOnly(BuildContext context, int month) =>
      tr(context, _en[month - 1], _hi[month - 1]);
}

/// The day's state from its classes: absent when any was missed, present
/// when any was attended, then not marked, then not counted; null for a day
/// with no class.
String? dayState(Iterable<Map<String, dynamic>> sessions) {
  final states = {for (final session in sessions) '${session['state']}'};
  for (final state in ['absent', 'present', 'not_marked', 'not_counted']) {
    if (states.contains(state)) return state;
  }
  return null;
}

/// The month bar: the previous month, the month's name and the next month.
/// The next month is off in the current month; the previous one before the
/// course began.
class AttendanceMonthBar extends StatelessWidget {
  const AttendanceMonthBar({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('attendance-month-previous'),
            tooltip: tr(context, 'Previous month', 'पिछला महीना'),
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: WholeWordsText(
                AttendanceMonths.name(context, month),
                key: const ValueKey('attendance-month-name'),
                textAlign: TextAlign.center,
                style: text.titleMedium?.copyWith(color: palette.fg1),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('attendance-month-next'),
            tooltip: tr(context, 'Next month', 'अगला महीना'),
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// The month as a calendar, Monday first: each day with a class in its
/// state's colour (attended on the yellow, missed in crimson, not yet
/// marked grey, not counted outlined), today ringed, and the picked day
/// ringed in ink. A day with a class is a button that shows its classes.
class AttendanceCalendar extends StatelessWidget {
  const AttendanceCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.sessions,
    required this.selected,
    required this.onDay,
  });

  final DateTime month;
  final DateTime today;
  final List<Map<String, dynamic>> sessions;

  /// The picked day (yyyy-mm-dd), or null.
  final String? selected;
  final ValueChanged<String> onDay;

  static const _weekEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _weekHi = ['सो', 'मं', 'बु', 'गु', 'शु', 'श', 'र'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final byDay = <String, List<Map<String, dynamic>>>{};
    for (final session in sessions) {
      byDay.putIfAbsent('${session['date']}', () => []).add(session);
    }
    final days = AttendanceMonths.last(month).day;
    // Monday is 1 in Dart; the grid starts on Monday.
    final lead = month.weekday - 1;
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++)
        _DayCell(
          date: DateTime.utc(month.year, month.month, d),
          today: today,
          state: dayState(
            byDay[AttendanceMonths.iso(
                  DateTime.utc(month.year, month.month, d),
                )] ??
                const [],
          ),
          selected:
              selected ==
              AttendanceMonths.iso(DateTime.utc(month.year, month.month, d)),
          onTap: onDay,
        ),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox.shrink());
    }
    final week = Localizations.localeOf(context).languageCode == 'hi'
        ? _weekHi
        : _weekEn;
    return StudentCard(
      key: const ValueKey('attendance-calendar'),
      padding: const EdgeInsets.all(RvmSpacing.sm + RvmSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (final label in week)
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: text.labelSmall?.copyWith(
                            color: palette.fg2,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: RvmSpacing.xs),
          for (var row = 0; row < cells.length ~/ 7; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: cells[row * 7 + col],
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: RvmSpacing.sm),
          const _Legend(),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.today,
    required this.state,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final DateTime today;
  final String? state;
  final bool selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final (Color fill, Color ink) = switch (state) {
      'present' => (palette.yellow, palette.onYellow),
      'absent' => (palette.dangerSoft, palette.danger),
      'not_marked' => (palette.surface2, palette.fg1),
      _ => (Colors.transparent, date.isAfter(today) ? palette.fg3 : palette.fg2),
    };
    final isToday = date == today;
    final border = selected
        ? Border.all(color: palette.fg1, width: 2)
        : isToday
        ? Border.all(color: palette.fg2)
        : state == 'not_counted'
        ? Border.all(color: palette.border)
        : null;
    final iso = AttendanceMonths.iso(date);
    final label = state == null
        ? '${date.day}'
        : '${date.day} ${AttendanceMonths.monthOnly(context, date.month)}: '
              '${stateLabel(context, state!)}';
    final cell = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(StudentRadii.sm),
        border: border,
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${date.day}',
            maxLines: 1,
            style: text.labelMedium?.copyWith(
              color: ink,
              fontWeight: state == null ? FontWeight.w400 : FontWeight.w700,
            ),
          ),
        ),
      ),
    );
    if (state == null) {
      return Semantics(label: label, excludeSemantics: true, child: cell);
    }
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('attendance-day-$iso'),
        borderRadius: BorderRadius.circular(StudentRadii.sm),
        onTap: () => onTap(iso),
        child: cell,
      ),
    );
  }
}

/// A class's state in the app's words.
String stateLabel(BuildContext context, String state) => switch (state) {
  'present' => tr(context, 'Present', 'उपस्थित'),
  'absent' => tr(context, 'Absent', 'अनुपस्थित'),
  'not_marked' => tr(context, 'Not marked', 'चिह्नित नहीं'),
  _ => tr(context, 'Not counted', 'गिना नहीं गया'),
};

/// What the calendar's colours mean, in words apart from the pills' own.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    Widget item(Color fill, String label, {Color? edge}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(3),
            border: edge == null ? null : Border.all(color: edge),
          ),
        ),
        const SizedBox(width: RvmSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: text.bodySmall?.copyWith(color: palette.fg2),
          ),
        ),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: RvmSpacing.md,
        runSpacing: RvmSpacing.xs,
        children: [
          item(palette.yellow, tr(context, 'Attended', 'आए')),
          item(palette.dangerSoft, tr(context, 'Missed', 'छूटी')),
          item(
            palette.surface2,
            tr(context, 'Not marked yet', 'अभी चिह्नित नहीं'),
          ),
          item(
            Colors.transparent,
            tr(context, 'Before joining or on hold', 'जॉइन से पहले या होल्ड पर'),
            edge: palette.border,
          ),
        ],
      ),
    );
  }
}

/// Whether [batch] carries the 0.47.0 facts (its name, faculty, courses or
/// timing); a server before migration 196 sends the figures only.
bool hasBatchFacts(Map<String, dynamic> batch) =>
    batch['batch_name'] != null ||
    batch['faculty_name'] != null ||
    (batch['courses'] is List && (batch['courses'] as List).isNotEmpty) ||
    batch['start_time'] != null;

/// "Mon, Wed, Fri" from the contract's days (Monday first).
String daysText(BuildContext context, Object? days) {
  const en = {
    'mon': 'Mon',
    'tue': 'Tue',
    'wed': 'Wed',
    'thu': 'Thu',
    'fri': 'Fri',
    'sat': 'Sat',
    'sun': 'Sun',
  };
  const hi = {
    'mon': 'सोम',
    'tue': 'मंगल',
    'wed': 'बुध',
    'thu': 'गुरु',
    'fri': 'शुक्र',
    'sat': 'शनि',
    'sun': 'रवि',
  };
  if (days is! List) return '';
  return [
    for (final day in days)
      if (en.containsKey('$day')) tr(context, en['$day']!, hi['$day']!),
  ].join(', ');
}

/// The figure a summary carries as a whole per cent, or null when nothing
/// was marked.
int? percentOf(Map<String, dynamic> summary) {
  final value = summary['percent'];
  return value is num ? value.round() : null;
}

/// One batch's card: its name and its figures so far, then who teaches it,
/// the courses, the days and hours, and where. Each line only when the
/// server sent it.
class AttendanceBatchCard extends StatelessWidget {
  const AttendanceBatchCard({super.key, required this.batch});

  final Map<String, dynamic> batch;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final name = '${batch['batch_name'] ?? ''}'.trim();
    final faculty = '${batch['faculty_name'] ?? ''}'.trim();
    final courses = batch['courses'] is List
        ? (batch['courses'] as List)
              .map((course) => '$course'.trim())
              .where((course) => course.isNotEmpty)
              .join(', ')
        : '';
    final start = '${batch['start_time'] ?? ''}';
    final end = '${batch['end_time'] ?? ''}';
    final days = daysText(context, batch['days']);
    final timing = [
      if (start.isNotEmpty && end.isNotEmpty) '$start–$end',
      if (days.isNotEmpty) days,
    ].join(' · ');
    final mode = switch ('${batch['mode'] ?? ''}') {
      'online' => tr(context, 'Online', 'ऑनलाइन'),
      'hybrid' => tr(context, 'Online and at the centre', 'ऑनलाइन और सेंटर पर'),
      _ => tr(context, 'At the centre', 'सेंटर पर'),
    };
    final place = [
      if ('${batch['branch_name'] ?? ''}'.trim().isNotEmpty)
        '${batch['branch_name']}'.trim(),
      mode,
      if ('${batch['room'] ?? ''}'.trim().isNotEmpty) '${batch['room']}'.trim(),
    ].join(' · ');
    final toDate = asMap(batch['to_date']);
    final soFar = percentOf(toDate);
    Widget line(IconData icon, String value, String label) => Padding(
      padding: const EdgeInsets.only(top: RvmSpacing.xs + 2),
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, size: StudentSizes.iconSm, color: palette.fg2),
            ),
            const SizedBox(width: RvmSpacing.sm),
            Expanded(
              child: WholeWordsText(
                value,
                style: text.bodySmall?.copyWith(color: palette.fg1),
              ),
            ),
          ],
        ),
      ),
    );
    return StudentCard(
      key: ValueKey('attendance-batch-${batch['batch_id']}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: WholeWordsText(
                  name.isEmpty ? tr(context, 'Your batch', 'आपका बैच') : name,
                  style: text.titleSmall?.copyWith(color: palette.fg1),
                ),
              ),
              if (soFar != null) ...[
                const SizedBox(width: RvmSpacing.sm),
                StudentPill(
                  label: '$soFar%',
                  tone: soFar >= 85
                      ? StudentPillTone.good
                      : StudentPillTone.bad,
                ),
              ],
            ],
          ),
          if (faculty.isNotEmpty)
            line(
              Icons.person_outline_rounded,
              faculty,
              tr(context, 'Faculty', 'फ़ैकल्टी'),
            ),
          if (courses.isNotEmpty)
            line(
              Icons.menu_book_outlined,
              courses,
              tr(context, 'Course', 'कोर्स'),
            ),
          if (timing.isNotEmpty)
            line(
              Icons.schedule_rounded,
              timing,
              tr(context, 'Timing', 'समय'),
            ),
          line(Icons.place_outlined, place, tr(context, 'Where', 'कहाँ')),
          if (soFar != null)
            line(
              Icons.insights_rounded,
              tr(
                context,
                'Since the batch began: ${toDate['present'] ?? 0} of '
                    '${toDate['marked'] ?? 0} classes',
                'बैच शुरू होने से: ${toDate['marked'] ?? 0} में से '
                    '${toDate['present'] ?? 0} कक्षाएँ',
              ),
              tr(context, 'So far', 'अब तक'),
            ),
        ],
      ),
    );
  }
}
