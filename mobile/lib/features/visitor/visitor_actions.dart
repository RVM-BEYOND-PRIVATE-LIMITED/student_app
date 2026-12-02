import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../widgets/date_field.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_form.dart';
import '../modules/module_dialog.dart';

/// The visitor module's actions (student_app #6, #103), shared by the Visits
/// screen and Home's visitor sections: open a free lecture, open a public
/// story or placement video, book a visit, ask for a seat in a batch.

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

/// Opens a public video where it plays: YouTube, a Short or an Instagram
/// reel, in its own app or the browser. True when it opened.
Future<bool> openPublicVideo(PublicVideo video) async {
  final uri = video.uri;
  if (uri == null) return false;
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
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
    // The module screens' dialog (rvm-ds@1 template look, #102): the
    // fields with their labels above, the whole dialog scrolling at large
    // text with the keyboard up, Book (the dark pill) waiting for a time.
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) => ModuleDialog(
        title: tr(context, 'Book a visit', 'विज़िट बुक करें'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Book', 'बुक'),
        canConfirm: preferred != null && locationId != null,
        children: [
          StudentField(
            label: tr(context, 'Kind', 'प्रकार'),
            child: DropdownButtonFormField<String>(
              initialValue: kind,
              isExpanded: true,
              // A long name at large text wraps and its menu row grows
              // with it, rather than overflow a fixed height.
              itemHeight: null,
              items: [
                DropdownMenuItem(
                  value: 'demo_class',
                  child: WholeWordsText(
                    tr(context, 'Demo class', 'डेमो क्लास'),
                  ),
                ),
                DropdownMenuItem(
                  value: 'centre_visit',
                  child: WholeWordsText(
                    tr(context, 'Centre visit', 'सेंटर विज़िट'),
                  ),
                ),
                DropdownMenuItem(
                  value: 'counsellor_call',
                  child: WholeWordsText(
                    tr(context, 'Counsellor call', 'काउंसलर कॉल'),
                  ),
                ),
              ],
              onChanged: (value) =>
                  setDialog(() => kind = value ?? 'demo_class'),
            ),
          ),
          StudentField(
            label: tr(context, 'Centre', 'सेंटर'),
            child: DropdownButtonFormField<int>(
              initialValue: locationId,
              isExpanded: true,
              itemHeight: null,
              items: [
                for (final branch in branches)
                  DropdownMenuItem(
                    value: branch.id,
                    child: WholeWordsText(branch.name),
                  ),
              ],
              onChanged: (value) => setDialog(() => locationId = value),
            ),
          ),
          StudentField(
            label: tr(context, 'When', 'कब'),
            child: TextField(
              controller: at,
              readOnly: true,
              decoration: const InputDecoration(
                suffixIcon: Icon(Icons.calendar_month_rounded),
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

/// "Request this seat" on a batch (`POST /v1/public/enquiries` with
/// `form_type: seat_request` and `source: student_app`): asks the person's
/// name and number, their preferred time, when they can start and their
/// qualification, then sends the same enquiry the website sends. True once
/// the server has stored it. A refusal is shown in [context]'s snack bar.
Future<bool> requestSeat(BuildContext context, PublicBatch batch) async {
  final name = TextEditingController();
  final phone = TextEditingController();
  String? slot;
  String? startWhen;
  String? qualification;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) {
        final canSend =
            name.text.trim().isNotEmpty &&
            _normalizePhone(phone.text) != null &&
            slot != null &&
            startWhen != null &&
            qualification != null;
        return ModuleDialog(
          title: tr(context, 'Request this seat', 'इस सीट के लिए अनुरोध'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Send request', 'अनुरोध भेजें'),
          canConfirm: canSend,
          children: [
            StudentField(
              label: tr(context, 'Your name', 'आपका नाम'),
              child: TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                maxLength: 120,
                decoration: const InputDecoration(counterText: ''),
                onChanged: (_) => setDialog(() {}),
              ),
            ),
            StudentField(
              label: tr(context, 'Mobile number', 'मोबाइल नंबर'),
              child: TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                maxLength: 16,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                ],
                decoration: const InputDecoration(
                  prefixText: '+91 ',
                  counterText: '',
                ),
                onChanged: (_) => setDialog(() {}),
              ),
            ),
            StudentField(
              label: tr(context, 'Preferred time', 'पसंदीदा समय'),
              child: DropdownButtonFormField<String>(
                initialValue: slot,
                isExpanded: true,
                itemHeight: null,
                items: [
                  DropdownMenuItem(
                    value: 'morning',
                    child: WholeWordsText(tr(context, 'Morning', 'सुबह')),
                  ),
                  DropdownMenuItem(
                    value: 'afternoon',
                    child: WholeWordsText(tr(context, 'Afternoon', 'दोपहर')),
                  ),
                  DropdownMenuItem(
                    value: 'evening',
                    child: WholeWordsText(tr(context, 'Evening', 'शाम')),
                  ),
                  DropdownMenuItem(
                    value: 'weekend',
                    child: WholeWordsText(
                      tr(context, 'Weekend', 'सप्ताहांत'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'other',
                    child: WholeWordsText(tr(context, 'Other', 'अन्य')),
                  ),
                ],
                onChanged: (picked) => setDialog(() => slot = picked),
              ),
            ),
            StudentField(
              label: tr(context, 'Can start', 'कब शुरू कर सकते हैं'),
              child: DropdownButtonFormField<String>(
                initialValue: startWhen,
                isExpanded: true,
                itemHeight: null,
                items: [
                  DropdownMenuItem(
                    value: 'this_week',
                    child: WholeWordsText(
                      tr(context, 'This week', 'इस सप्ताह'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'next_week',
                    child: WholeWordsText(
                      tr(context, 'Next week', 'अगले सप्ताह'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'this_month',
                    child: WholeWordsText(
                      tr(context, 'This month', 'इस महीने'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'not_sure',
                    child: WholeWordsText(tr(context, 'Not sure', 'पता नहीं')),
                  ),
                ],
                onChanged: (picked) => setDialog(() => startWhen = picked),
              ),
            ),
            StudentField(
              label: tr(context, 'Qualification', 'योग्यता'),
              child: DropdownButtonFormField<String>(
                initialValue: qualification,
                isExpanded: true,
                itemHeight: null,
                items: [
                  const DropdownMenuItem(
                    value: '10th',
                    child: WholeWordsText('10th'),
                  ),
                  const DropdownMenuItem(
                    value: '12th',
                    child: WholeWordsText('12th'),
                  ),
                  const DropdownMenuItem(
                    value: 'iti',
                    child: WholeWordsText('ITI'),
                  ),
                  DropdownMenuItem(
                    value: 'diploma',
                    child: WholeWordsText(tr(context, 'Diploma', 'डिप्लोमा')),
                  ),
                  const DropdownMenuItem(
                    value: 'btech',
                    child: WholeWordsText('B.Tech'),
                  ),
                  DropdownMenuItem(
                    value: 'other',
                    child: WholeWordsText(tr(context, 'Other', 'अन्य')),
                  ),
                ],
                onChanged: (picked) =>
                    setDialog(() => qualification = picked),
              ),
            ),
          ],
        );
      },
    ),
  );
  final studentName = name.text.trim();
  final normalized = _normalizePhone(phone.text);
  name.dispose();
  phone.dispose();
  if (ok != true || normalized == null) return false;
  final result = await getIt<StudentApi>().sendEnquiry({
    'name': studentName,
    'phone': normalized,
    'form_type': 'seat_request',
    'source': 'student_app',
    'location_id': batch.centreId,
    if (batch.batchId != null) 'batch_id': batch.batchId,
    'preferred_slot': slot!,
    'start_when': startWhen!,
    'qualification': qualification!,
    'page': '/home',
  });
  if (!context.mounted) return false;
  final failure = result.$2;
  if (failure != null) {
    showFailureSnackBar(context, failure);
    return false;
  }
  return true;
}

/// The contract's phone rule for a public enquiry: spaces, dashes and a
/// leading +91 or 0 are removed; what is left must be 10 digits starting
/// with 6 to 9.
String? _normalizePhone(String raw) {
  var value = raw.replaceAll(RegExp(r'[\s-]'), '');
  if (value.startsWith('+91')) value = value.substring(3);
  if (value.startsWith('0') && value.length == 11) value = value.substring(1);
  return RegExp(r'^[6-9][0-9]{9}$').hasMatch(value) ? value : null;
}
