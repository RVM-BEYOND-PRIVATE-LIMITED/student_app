import 'package:flutter/widgets.dart';

import '../../l10n/tr.dart';

/// The new words on the redesigned Home (student_app #102 and #103), kept in
/// one place for review. The English is the hand-drawn design's.
///
/// The Hindi lines are drafts, not approved copy: each needs a review by the
/// design owner before release (plan question Q-S10). Today's words that
/// Home keeps stay where they were (`app_en.arb` / `app_hi.arb`, or beside
/// the screen).
abstract final class HomeCopy {
  // ── Linked student (#102, step 15) ─────────────────────────────────────

  /// N07, on today's class card. Hindi: draft, for review.
  static String fullTimetable(BuildContext context) =>
      tr(context, 'Full timetable', 'पूरी समय-सारिणी');

  /// N08, the attendance number (today's word for Attendance).
  static String attendance(BuildContext context) =>
      tr(context, 'Attendance', 'उपस्थिति');

  /// N08, the fees number. Hindi: draft, for review.
  static String feesDue(BuildContext context) =>
      tr(context, 'Fees due', 'बाकी फीस');
}
