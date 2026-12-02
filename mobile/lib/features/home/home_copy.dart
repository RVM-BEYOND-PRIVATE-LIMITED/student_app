import 'package:flutter/widgets.dart';

import '../../l10n/tr.dart';

/// The new words on the redesigned Home (student_app #102 and #103), kept in
/// one place for review. The English is the hand-drawn design's.
///
/// The Hindi lines are drafts, not approved copy: each needs a review by the
/// design owner before release (plan question Q-S10). Today's words that
/// Home keeps stay where they were (`app_en.arb` / `app_hi.arb`, or beside
/// the screen).
///
/// Also waiting for the design owner:
/// * the English here that the kit does not draw ("No free lessons yet.
///   Check back soon.", "Nothing to try here yet. Check back soon.",
///   "Visit booked.", "Watched", "[n] min", "[n] questions"): placeholders
///   until approved (plan question Q-S20);
/// * today's Home words the redesign no longer shows (the linked block's
///   eyebrow, masked phone, link pill, fee sentence and stage line; the
///   "At a glance" card; the visitor's "Start here" and the doors' action
///   lines), each listed with its Hindi under plan question Q-S19.
///
/// The out-of-scope guard reads these words as it reads the ARB files
/// (test/guards/out_of_scope_surfaces_test.dart).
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

  // ── Visitor (#103, step 16) ────────────────────────────────────────────

  /// N02's heading. Hindi: draft, for review; "लेक्चर" as in today's
  /// "विज़िट और मुफ़्त लेक्चर" (Explore, More) and the Visits screen's
  /// "मुफ़्त लेक्चर", so one thing has one word.
  static String freeLessons(BuildContext context) =>
      tr(context, 'Free lessons', 'मुफ़्त लेक्चर');

  /// N02's caption. Hindi: draft, for review.
  static String noPaymentNeeded(BuildContext context) =>
      tr(context, 'No payment needed', 'कोई भुगतान नहीं');

  /// N02 when nothing is published. Hindi: draft, for review.
  static String noFreeLessons(BuildContext context) => tr(
    context,
    'No free lessons yet. Check back soon.',
    'अभी कोई मुफ़्त लेक्चर नहीं है। जल्द फिर देखें।',
  );

  /// A lecture's length, as the server gives it. Hindi: draft, for review.
  static String minutes(BuildContext context, int minutes) =>
      tr(context, '$minutes min', '$minutes मिनट');

  /// A lecture this student has opened. Hindi: draft, for review.
  static String watched(BuildContext context) =>
      tr(context, 'Watched', 'देखा हुआ');

  /// The heading over N03 and N04. Hindi: draft, for review.
  static String beforeYouJoin(BuildContext context) =>
      tr(context, 'Before you join', 'जुड़ने से पहले');

  /// N03's line when the quiz has no description: how many questions the
  /// server says it has. Hindi: draft, for review.
  static String questions(BuildContext context, int count) => count == 1
      ? tr(context, '1 question', '1 सवाल')
      : tr(context, '$count questions', '$count सवाल');

  /// N04's title (today's words from the old Home shortcut).
  static String visitACentre(BuildContext context) =>
      tr(context, 'Visit a centre', 'सेंटर देखें');

  /// N04's line. Hindi: draft, for review.
  static String demoOrCall(BuildContext context) => tr(
    context,
    'Demo class or a counsellor call',
    'डेमो क्लास या काउंसलर कॉल',
  );

  /// After N04 books a visit. Hindi: draft, for review.
  static String visitBooked(BuildContext context) =>
      tr(context, 'Visit booked.', 'विज़िट बुक हो गई।');

  /// "Before you join" with nothing in it. Hindi: draft, for review.
  static String nothingToTryYet(BuildContext context) => tr(
    context,
    'Nothing to try here yet. Check back soon.',
    'अभी यहाँ आज़माने को कुछ नहीं है। जल्द फिर देखें।',
  );

  // ── N05 next batches ───────────────────────────────────────────────────

  /// N05's heading. Hindi: draft, for review.
  static String nextBatches(BuildContext context) =>
      tr(context, 'Next batches', 'अगले बैच');

  /// N05 when the endpoint is open but sends no batch. Hindi: draft, for
  /// review.
  static String noBatches(BuildContext context) => tr(
    context,
    'No batches open right now. Check back soon.',
    'अभी कोई बैच खुला नहीं है। जल्द फिर देखें।',
  );

  /// A projected row's label; the server sends "Regular timing". Hindi:
  /// draft, for review.
  static String regularTiming(BuildContext context) =>
      tr(context, 'Regular timing', 'नियमित समय');

  /// A batch created in the last few days. Hindi: draft, for review.
  static String newBatch(BuildContext context) =>
      tr(context, 'New', 'नया');

  /// At least half the seats are taken. Hindi: draft, for review.
  static String fillingFast(BuildContext context) =>
      tr(context, 'Filling fast', 'तेज़ी से भर रहा है');

  /// No seats left. Hindi: draft, for review.
  static String fullBatch(BuildContext context) => tr(context, 'Full', 'भर गया');

  /// Three or fewer seats left, the server's number. Hindi: draft, for
  /// review.
  static String seatsLeft(BuildContext context, int count) => count == 1
      ? tr(context, 'Only 1 seat left', 'केवल 1 सीट बची है')
      : tr(
          context,
          'Only $count seats left',
          'केवल $count सीटें बची हैं',
        );

  /// When the batch starts, the server's date. Hindi: draft, for review.
  static String batchStarts(BuildContext context, String date) =>
      tr(context, 'Starts $date', '$date से शुरू');

  /// The last day to join, the server's date. Hindi: draft, for review.
  static String joiningCloses(BuildContext context, String date) =>
      tr(context, 'Joining closes $date', '$date तक जुड़ सकते हैं');

  /// The row's action. Hindi: draft, for review.
  static String requestThisSeat(BuildContext context) =>
      tr(context, 'Request this seat', 'इस सीट के लिए अनुरोध');

  /// After the enquiry reached the server. Hindi: draft, for review.
  static String seatRequestSent(BuildContext context) => tr(
    context,
    'Request sent. The centre will call you.',
    'अनुरोध भेज दिया। सेंटर आपको कॉल करेगा।',
  );

  // ── N06 placement stories ──────────────────────────────────────────────

  /// N06's heading. Hindi: draft, for review.
  static String placementStories(BuildContext context) =>
      tr(context, 'Placement stories', 'प्लेसमेंट कहानियाँ');

  /// N06's action. Hindi: draft, for review.
  static String seeAll(BuildContext context) =>
      tr(context, 'See all', 'सभी देखें');
}
