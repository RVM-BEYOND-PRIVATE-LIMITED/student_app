import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../widgets/date_field.dart';
import '../../widgets/states.dart';

/// The visitor module's two actions (student_app #6), shared by the Visits
/// screen and Home's visitor sections (#103): open a free lecture, book a
/// visit.

/// Opens a free lecture where it plays (YouTube, for now) and, once it has
/// opened, records that this student watched it, for the centre's lead.
/// True when it opened.
Future<bool> openFreeLecture(FreeLecture lecture) async {
  bool opened;
  try {
    opened = await launchUrl(lecture.youtubeUri);
  } catch (_) {
    opened = false;
  }
  if (opened && lecture.id.isNotEmpty) {
    await getIt<StudentApi>().markVisitorLectureWatched(lecture.id);
  }
  return opened;
}

/// Books a demo class, a centre visit or a counsellor call
/// (`POST /v1/visitor/visits`): asks the kind, the centre and the time,
/// then sends it. True once the server has booked it. A refusal is shown
/// in [context]'s snack bar and gives false, as does closing the form.
Future<bool> bookVisit(BuildContext context, List<Branch> branches) async {
  if (branches.isEmpty) return false;
  final at = TextEditingController();
  var kind = 'demo_class';
  int? locationId = branches.first.id;
  DateTime? preferred;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: Text(tr(context, 'Book a visit', 'विज़िट बुक करें')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: kind,
              decoration: InputDecoration(
                labelText: tr(context, 'Kind', 'प्रकार'),
              ),
              items: [
                DropdownMenuItem(
                  value: 'demo_class',
                  child: Text(tr(context, 'Demo class', 'डेमो क्लास')),
                ),
                DropdownMenuItem(
                  value: 'centre_visit',
                  child: Text(tr(context, 'Centre visit', 'सेंटर विज़िट')),
                ),
                DropdownMenuItem(
                  value: 'counsellor_call',
                  child: Text(tr(context, 'Counsellor call', 'काउंसलर कॉल')),
                ),
              ],
              onChanged: (value) =>
                  setDialog(() => kind = value ?? 'demo_class'),
            ),
            DropdownButtonFormField<int>(
              initialValue: locationId,
              decoration: InputDecoration(
                labelText: tr(context, 'Centre', 'सेंटर'),
              ),
              items: [
                for (final branch in branches)
                  DropdownMenuItem(value: branch.id, child: Text(branch.name)),
              ],
              onChanged: (value) => setDialog(() => locationId = value),
            ),
            TextField(
              controller: at,
              readOnly: true,
              decoration: InputDecoration(
                labelText: tr(context, 'When', 'कब'),
                suffixIcon: const Icon(Icons.calendar_month_rounded),
              ),
              onTap: () async {
                final day = await PickedDate.pickDate(
                  context,
                  first: DateTime.now(),
                  last: DateTime.now().add(const Duration(days: 90)),
                );
                if (day == null || !context.mounted) return;
                final time = await showTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 10, minute: 0),
                  helpText: tr(context, 'Pick a time', 'समय चुनें'),
                );
                if (time == null) return;
                final picked = DateTime(
                  day.year,
                  day.month,
                  day.day,
                  time.hour,
                  time.minute,
                );
                setDialog(() {
                  preferred = picked;
                  at.text =
                      '${PickedDate.show(context, picked)}, '
                      '${PickedDate.showTime(context, time)}';
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'Cancel', 'रद्द')),
          ),
          FilledButton(
            onPressed: preferred == null || locationId == null
                ? null
                : () => Navigator.pop(context, true),
            child: Text(tr(context, 'Book', 'बुक')),
          ),
        ],
      ),
    ),
  );
  if (ok != true || preferred == null || locationId == null) return false;
  final result = await getIt<StudentApi>().tryPostJson('/v1/visitor/visits', {
    'kind': kind,
    'location_id': locationId,
    'preferred_at': PickedDate.isoDateTimeIst(preferred!),
  });
  if (!context.mounted) return false;
  final failure = result.$2;
  if (failure != null) {
    showFailureSnackBar(context, failure);
    return false;
  }
  return true;
}
