import 'dart:convert';
import 'dart:io';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../core/payments/payment_refusals.dart';
import '../../core/payments/razorpay_checkout.dart';
import '../../core/push/notification_routes.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'api_list_screen.dart';
import 'module_dialog.dart';

// The module screens' rvm-ds@1 template pass (#102): the dark app bar, the
// white working area 20 around and 16 between its parts (StudentPageBody),
// lists as rows in one grey card, a state as its pill (good news on the
// yellow tint, bad news in crimson), grey blocks while a read runs and the
// shared empty and error states, each faded in as it comes (StudentReveal:
// 200 ms on the design system's easing, at once with less motion). Today's
// words, data and handlers stay; nothing new is called.

/* ── Fees, receipts and payments (#4) ──────────────────────────────────── */

/// Fees in the template look: the course fee and what is paid and due in a
/// card (a state of hold as its crimson pill), the plan as rows (the due
/// date, the amount still due, the instalment's state as its pill, and Pay
/// at the end as the dark pill: rvm-ds@1's Fees has no fade, plan question
/// Q-S16), then the receipts as rows with their share button (the tonal
/// icon button), which load, fail and come back on their own.
class FeesScreen extends StatefulWidget {
  const FeesScreen({super.key});
  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _fees = _load().observed();
  late Future<(Map<String, dynamic>?, Failure?)> _receipts = _loadReceipts()
      .observed();
  bool _paying = false;

  Future<(Map<String, dynamic>?, Failure?)> _load() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/me/fees').observed();
  Future<(Map<String, dynamic>?, Failure?)> _loadReceipts() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/me/receipts').observed();

  void _reload() => setState(() {
    _fees = _load().observed();
    _receipts = _loadReceipts().observed();
  });

  /// The receipts alone, after their own read failed.
  void _reloadReceipts() => setState(() {
    _receipts = _loadReceipts().observed();
  });

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// The non-refundable tick beside the server's payment terms
  /// (`GET /v1/me/payment-terms`, contract 0.35.0): the terms as a check
  /// row in a card (the box at the end, the whole row one tap), as on
  /// Join. The text can be long, so the dialog scrolls.
  Future<bool> _confirmPayment(BuildContext context, PaymentTerms terms) async {
    var accepted = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => ModuleDialog(
          title: tr(context, 'Before you pay', 'भुगतान से पहले'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Continue', 'आगे बढ़ें'),
          canConfirm: accepted,
          children: [
            StudentCard(
              padding: const EdgeInsets.all(RvmSpacing.sm),
              child: StudentCheckRow(
                value: accepted,
                onChanged: (value) => setDialog(() => accepted = value),
                title: terms.text,
              ),
            ),
          ],
        ),
      ),
    );
    return ok == true && accepted;
  }

  String get _paymentsClosed => tr(
    context,
    'Payments are not open yet. Your centre will confirm it.',
    'भुगतान अभी खुला नहीं है। आपका सेंटर इसकी पुष्टि करेगा।',
  );

  Future<void> _pay(Map<String, dynamic> row) async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      final api = getIt<StudentApi>();
      // Read each time: a new text comes with a new version, and an order
      // with the old one is refused ACCEPTANCE_REQUIRED.
      final (terms, termsFailure) = await api.paymentTermsResult();
      if (!mounted) return;
      if (terms == null) {
        final failure = termsFailure ?? const ParseFailure();
        _toast(
          failure.code == 'MODULE_OFF'
              ? _paymentsClosed
              : failureLine(failure, context.l10n),
        );
        return;
      }
      if (!await _confirmPayment(context, terms)) return;
      if (!mounted) return;
      final (orderData, failure) = await api
          .tryPostJson('/v1/me/payment-orders', {
            'purpose': 'instalment',
            'due_date': row['due_date'],
            'accept_non_refundable': true,
            'text_version': terms.version,
          });
      if (!mounted) return;
      if (failure != null) {
        // ACCEPTANCE_REQUIRED: the terms changed after they were read. The
        // app's line says so, and the next Pay reads the new terms.
        final message =
            failure.code == 'MODULE_OFF' || failure.code == 'NOT_READY'
            ? _paymentsClosed
            : PaymentRefusal.line(context, failure) ??
                  failureLine(failure, context.l10n);
        _toast(message);
        return;
      }
      final order = orderData ?? const <String, dynamic>{};
      if (order['mode'] == 'dry_run') {
        _toast(
          tr(
            context,
            'Payment is not live yet. Your centre will confirm it.',
            'भुगतान अभी लाइव नहीं है। आपका सेंटर इसे पुष्ट करेगा।',
          ),
        );
        return;
      }
      final checkout = order['checkout'];
      if (checkout is! Map) {
        _toast(
          tr(
            context,
            'Payment could not start. Try again.',
            'भुगतान शुरू नहीं हो सका। फिर कोशिश करें।',
          ),
        );
        return;
      }
      final result = await RazorpayCheckout.open(
        Map<String, dynamic>.from(checkout),
      );
      if (!mounted) return;
      switch (result) {
        case CheckoutResult.paid:
          final reply =
              await api.tryGetJson('/v1/me/payment-orders/${order['id']}') ??
              const <String, dynamic>{};
          if (!mounted) return;
          _toast(
            reply['paid'] == true
                ? tr(
                    context,
                    'Payment received. The receipt is below.',
                    'भुगतान मिल गया। रसीद नीचे है।',
                  )
                : tr(
                    context,
                    'Payment received. It shows once the bank confirms it.',
                    'भुगतान मिल गया। बैंक की पुष्टि पर दिखेगा।',
                  ),
          );
          _reload();
        case CheckoutResult.cancelled:
          _toast(tr(context, 'Payment cancelled.', 'भुगतान रद्द हुआ।'));
        case CheckoutResult.failed:
        case CheckoutResult.unavailable:
          _toast(
            tr(
              context,
              'Payment did not complete. Try again.',
              'भुगतान पूरा नहीं हुआ। फिर कोशिश करें।',
            ),
          );
      }
    } catch (error) {
      if (!mounted) return;
      final failure = error is Failure ? error : const UnknownFailure();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureLine(failure, context.l10n))),
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _shareReceipt(Map<String, dynamic> row) async {
    final id = '${row['id'] ?? ''}';
    if (id.isEmpty) return;
    final subject = tr(context, 'RVM receipt', 'RVM रसीद');
    try {
      final json = await getIt<StudentApi>().tryGetJson(
        '/v1/me/receipts/$id/pdf',
      );
      final base64 = '${json?['pdf_base64'] ?? ''}';
      if (base64.isEmpty) return;
      final dir = await getTemporaryDirectory();
      final name = '${json?['filename'] ?? 'receipt.pdf'}';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(base64Decode(base64), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          subject: subject,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final failure = error is Failure ? error : const UnknownFailure();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureLine(failure, context.l10n))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Fees and receipts', 'फीस और रसीदें')),
      ),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _fees,
        builder: (context, snapshot) {
          final (feesJson, failure) = snapshot.data ?? (null, null);
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 4),
            ),
            // A 404 on fees means this account is not linked to an
            // admission yet. That is the normal state for a visitor, not a
            // crash.
            _ when failure?.statusCode == 404 => (
              'not-linked',
              StudentEmptyState(
                icon: Icons.link_off_rounded,
                title: context.l10n.errorNotLinkedTitle,
                message: context.l10n.errorNotLinkedBody,
                action: TextButton(
                  onPressed: _reload,
                  child: Text(context.l10n.retry),
                ),
              ),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ => ('fees', _content(feesJson ?? const <String, dynamic>{})),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(Map<String, dynamic> fees) {
    final plan = (fees['plan'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    String dueLine(Map<String, dynamic> row) =>
        '${tr(context, 'Due', 'बाकी')}: ${money((row['balance_due_paise'] as num?)?.toInt() ?? 0)}';
    // The due date as every other date here (it was the server's raw
    // yyyy-mm-dd beside the summary's dd/mm/yyyy).
    String dueDate(Map<String, dynamic> row) =>
        row['due_date'] == null ? '' : dateText('${row['due_date']}');
    final dates = [for (final row in plan) dueDate(row)];
    final dues = [for (final row in plan) dueLine(row)];
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        // The FutureBuilder shows a failed reload; consuming the error
        // here keeps it from escaping as an uncaught failure.
        try {
          await _fees;
        } catch (_) {}
      },
      child: StudentPageBody(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _FeeSummary(fees: fees),
          StudentStack(
            children: [
              StudentSectionTitle(tr(context, 'Plan', 'प्लान')),
              if (fees['plan_pending'] == true)
                StudentParagraph(
                  tr(
                    context,
                    'Your centre is setting your fee plan.',
                    'आपका सेंटर आपकी फीस योजना बना रहा है।',
                  ),
                ),
              if (plan.isNotEmpty)
                StudentListCard(
                  children: [
                    for (final (i, row) in plan.indexed)
                      StudentListRow(
                        title: dueDate(row),
                        lines: [dueLine(row)],
                        pill: '${row['status'] ?? ''}'.isEmpty
                            ? null
                            : StudentStatusPill('${row['status']}'),
                        // Each instalment's Pay is the dark pill:
                        // rvm-ds@1's Fees has no fade button.
                        end: (row['balance_due_paise'] as num?)?.toInt() != 0
                            ? FilledButton(
                                onPressed: _paying ? null : () => _pay(row),
                                style: StudentButtonStyles.dark(
                                  context,
                                  size: StudentButtonSize.md,
                                  expand: false,
                                ),
                                child: Text(tr(context, 'Pay', 'भुगतान')),
                              )
                            : null,
                        showDivider: i < plan.length - 1,
                        fitTitlesWith: dates,
                        fitLinesWith: dues,
                      ),
                  ],
                ),
            ],
          ),
          StudentStack(
            children: [
              StudentSectionTitle(tr(context, 'Receipts', 'रसीदें')),
              _receiptsPart(),
            ],
          ),
        ],
      ),
    );
  }

  /// The receipts: a grey block while they load, their own error with Try
  /// again, the empty line, or the rows with their share buttons.
  Widget _receiptsPart() => FutureBuilder<(Map<String, dynamic>?, Failure?)>(
    future: _receipts,
    builder: (context, receipts) {
      if (receipts.connectionState == ConnectionState.waiting) {
        return Semantics(
          label: context.l10n.loading,
          child: const ExcludeSemantics(
            child: ShimmerBox(height: 88, radius: StudentRadii.card),
          ),
        );
      }
      final (json, failure) = receipts.data ?? (null, null);
      if (failure != null) {
        return StudentSectionError(failure: failure, onRetry: _reloadReceipts);
      }
      final rows = (json?['receipts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (rows.isEmpty) {
        return StudentSectionEmpty(
          icon: Icons.receipt_long_outlined,
          message: tr(context, 'No receipts yet.', 'अभी कोई रसीद नहीं।'),
        );
      }
      String line(Map<String, dynamic> row) =>
          '${dateText(row['payment_date']?.toString())} · ${money((row['amount_paise'] as num?)?.toInt() ?? 0)}';
      final numbers = [
        for (final row in rows) '${row['receipt_number'] ?? ''}',
      ];
      final lines = [for (final row in rows) line(row)];
      return StudentListCard(
        children: [
          for (final (i, row) in rows.indexed)
            StudentListRow(
              title: '${row['receipt_number'] ?? ''}',
              lines: [line(row)],
              // rvm-ds@1's tonal icon button.
              end: IconButton.filledTonal(
                tooltip: tr(context, 'Share PDF', 'PDF साझा करें'),
                onPressed: () => _shareReceipt(row),
                icon: const Icon(Icons.ios_share_rounded),
              ),
              showDivider: i < rows.length - 1,
              fitTitlesWith: numbers,
              fitLinesWith: lines,
            ),
        ],
      );
    },
  );
}

/// The course fee in the heading's size with its name under it, then what
/// is paid, what is due and when the next instalment falls, each its muted
/// name with the amount at the end (under it at large text, so neither is
/// squeezed: at three times text the amount had pushed its name into
/// broken words). A fee hold is the crimson pill.
class _FeeSummary extends StatelessWidget {
  const _FeeSummary({required this.fees});

  final Map<String, dynamic> fees;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // The contract's `fee_hold.on_hold`: classes are closed until the
    // overdue instalment is paid.
    final onHold = asMap(fees['fee_hold'])['on_hold'] == true;
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeadlineText(
            money((fees['total_paise'] as num?)?.toInt() ?? 0),
            style: text.headlineSmall,
          ),
          const SizedBox(height: RvmSpacing.xs),
          StudentParagraph(tr(context, 'Course fee', 'कोर्स फीस')),
          const SizedBox(height: RvmSpacing.sm),
          _FeeLine(
            label: tr(context, 'Paid', 'चुकाया'),
            value: money((fees['paid_paise'] as num?)?.toInt() ?? 0),
          ),
          _FeeLine(
            label: tr(context, 'Due', 'बाकी'),
            value: money((fees['due_paise'] as num?)?.toInt() ?? 0),
          ),
          if (fees['next_due_date'] != null)
            _FeeLine(
              label: tr(context, 'Next due', 'अगली तारीख'),
              value: dateText('${fees['next_due_date']}'),
            ),
          if (onHold) ...[
            const SizedBox(height: RvmSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StudentPill(
                label: tr(context, 'Fees are on hold.', 'फीस होल्ड पर है।'),
                tone: StudentPillTone.bad,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One line of the fee summary: its muted name, the value at the end at
/// 700, or under the name on a narrow card or at large text.
class _FeeLine extends StatelessWidget {
  const _FeeLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: RvmSpacing.xs),
      child: MergeSemantics(
        child: StudentEndOrBelow(
          main: WholeWordsText(
            label,
            style: text.bodyLarge?.copyWith(color: context.palette.fg2),
          ),
          end: WholeWordsText(value, style: text.titleSmall),
        ),
      ),
    );
  }
}

/* ── Attendance (#4) ────────────────────────────────────────────────────── */

/// Attendance in the template look: the share of classes attended in the
/// heading's size and the count under it, in a card; every class as a row
/// with its state as a pill (present on the yellow tint, absent in
/// crimson), and Ask at its end for a class marked absent or not marked;
/// then the correction requests as rows, each with its state.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/attendance')
      .observed();
  late Future<(Map<String, dynamic>?, Failure?)> _corrections =
      getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/attendance-corrections')
          .observed();

  void _reload() => setState(() {
    _future = getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/attendance')
        .observed();
    _corrections = getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/attendance-corrections')
        .observed();
  });

  /// The correction requests alone, after their own read failed.
  void _reloadCorrections() => setState(() {
    _corrections = getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/attendance-corrections')
        .observed();
  });

  Future<void> _askCorrection(Map<String, dynamic> session) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: tr(context, 'Ask for a correction', 'सुधार के लिए कहें'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Send', 'भेजें'),
        children: [
          StudentField(
            label: tr(
              context,
              'Why were you in this class?',
              'आप इस क्लास में क्यों थे?',
            ),
            child: TextField(controller: reason, minLines: 2, maxLines: 4),
          ),
        ],
      ),
    );
    if (ok != true || reason.text.trim().length < 5) return;
    final result = await getIt<StudentApi>()
        .tryPostJson('/v1/me/attendance-corrections', {
          'batch_id': session['batch_id'],
          'date': session['date'],
          'reason': reason.text.trim(),
        });
    if (!mounted) return;
    final failure = result.$2;
    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureLine(failure, context.l10n))),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(context, 'Sent to your centre.', 'आपके सेंटर को भेज दिया।'),
        ),
      ),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Attendance', 'उपस्थिति'))),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 4),
            ),
            // 403 STAGE_REQUIRED / 404 NOT_FOUND are the normal answers
            // for a Visitor, not a crash.
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ => ('attendance', _content(data ?? const <String, dynamic>{})),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(Map<String, dynamic> json) {
    final text = Theme.of(context).textTheme;
    final overall =
        (json['overall'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final sessions = (json['sessions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final dates = [
      for (final session in sessions) dateText(session['date']?.toString()),
    ];
    // The correction requests come on their own; their part joins the page
    // only once it has something to show, so it leaves no gap before then.
    return FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _corrections,
      builder: (context, corrections) => StudentPageBody(
        children: [
          StudentCard(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HeadlineText(
                    '${overall['percent'] ?? 0}%',
                    style: text.headlineSmall,
                  ),
                  const SizedBox(height: RvmSpacing.xs),
                  StudentParagraph(
                    '${tr(context, 'Present', 'उपस्थित')}: ${overall['present'] ?? 0}/${overall['marked'] ?? 0}',
                  ),
                ],
              ),
            ),
          ),
          if (sessions.isNotEmpty)
            StudentListCard(
              children: [
                for (final (i, session) in sessions.indexed)
                  _sessionRow(
                    session,
                    showDivider: i < sessions.length - 1,
                    dates: dates,
                  ),
              ],
            ),
          ?_correctionsPart(corrections),
        ],
      ),
    );
  }

  /// One class: its date, its state as the pill (the contract's `state`:
  /// present, absent, not_marked or not_counted), and Ask at the end for a
  /// class marked absent or not marked: the classes the server takes a
  /// correction for (`POST /v1/me/attendance-corrections`). Its 7-day
  /// window is the server's to apply (plan question Q-S26): an older class
  /// keeps Ask, and the server's refusal says why.
  Widget _sessionRow(
    Map<String, dynamic> session, {
    required bool showDivider,
    required List<String> dates,
  }) {
    final state = '${session['state'] ?? ''}';
    return StudentListRow(
      title: dateText(session['date']?.toString()),
      pill: state.isEmpty ? null : StudentStatusPill(state),
      end: state == 'absent' || state == 'not_marked'
          ? TextButton(
              onPressed: () => _askCorrection(session),
              child: Text(tr(context, 'Ask', 'पूछें')),
            )
          : null,
      showDivider: showDivider,
      fitTitlesWith: dates,
    );
  }

  /// The correction requests, once there are any: each as a row (its date,
  /// the reason and the centre's note, its state as the pill). A failed
  /// read shows its own error with Try again. Nothing (null) while they
  /// load or when there are none, so the page leaves no gap for them.
  Widget? _correctionsPart(
    AsyncSnapshot<(Map<String, dynamic>?, Failure?)> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) return null;
    final (data, failure) = snapshot.data ?? (null, null);
    final title = StudentSectionTitle(
      tr(context, 'My correction requests', 'मेरे सुधार अनुरोध'),
    );
    if (failure != null) {
      return StudentStack(
        children: [
          title,
          StudentSectionError(failure: failure, onRetry: _reloadCorrections),
        ],
      );
    }
    final rows = (data?['requests'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (rows.isEmpty) return null;
    List<String> lines(Map<String, dynamic> row) => [
      if (row['reason'] != null) '${row['reason']}',
      if (row['note'] != null) '${row['note']}',
    ];
    final dates = [for (final row in rows) dateText(row['date']?.toString())];
    final allLines = [for (final row in rows) ...lines(row)];
    return StudentStack(
      children: [
        title,
        StudentListCard(
          children: [
            for (final (i, row) in rows.indexed)
              StudentListRow(
                title: dateText(row['date']?.toString()),
                lines: lines(row),
                pill: '${row['status'] ?? ''}'.isEmpty
                    ? null
                    : StudentStatusPill('${row['status']}'),
                showDivider: i < rows.length - 1,
                fitTitlesWith: dates,
                fitLinesWith: allLines,
              ),
          ],
        ),
      ],
    );
  }
}

/* ── Timetable (#4) ─────────────────────────────────────────────────────── */

/// The timetable in the template look: each class as a row (its date and
/// hours, who teaches it and the courses under), then a hybrid student's
/// practice timings as rows with the centre and its lab, and Call at the
/// end when the centre has a number.
class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  late Future<(Map<String, dynamic>?, Map<String, dynamic>?, Failure?)>
  _future = _load().observed();

  Future<(Map<String, dynamic>?, Map<String, dynamic>?, Failure?)>
  _load() async {
    final api = getIt<StudentApi>();
    final classes = await api.tryGetJsonResult('/v1/me/timetable');
    if (classes.$2 != null) return (null, null, classes.$2);
    // Only hybrid students get slots; a closed switch or another stage must
    // never hide the timetable.
    final practice = await api.tryGetJsonResult('/v1/me/practice-slots');
    return (classes.$1, practice.$1, null);
  }

  void _reload() => setState(() {
    _future = _load().observed();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Timetable', 'समय-सारिणी'))),
      body:
          FutureBuilder<
            (Map<String, dynamic>?, Map<String, dynamic>?, Failure?)
          >(
            future: _future,
            builder: (context, snapshot) {
              final (classes, practice, failure) =
                  snapshot.data ?? (null, null, null);
              final rows = (classes?['classes'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
              final slots = (practice?['slots'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
              final (String state, Widget shown) = switch (snapshot) {
                _ when snapshot.connectionState == ConnectionState.waiting => (
                  'loading',
                  const SkeletonList(count: 4),
                ),
                _ when failure != null => (
                  'failure',
                  StudentErrorState(failure: failure, onRetry: _reload),
                ),
                _ when rows.isEmpty && slots.isEmpty => (
                  'empty',
                  StudentEmptyState(
                    icon: Icons.calendar_month_outlined,
                    title: tr(
                      context,
                      'No classes yet.',
                      'अभी कोई क्लास नहीं।',
                    ),
                  ),
                ),
                _ => ('timetable', _content(rows, slots)),
              };
              return StudentReveal(stateKey: state, child: shown);
            },
          ),
    );
  }

  Widget _content(
    List<Map<String, dynamic>> rows,
    List<Map<String, dynamic>> slots,
  ) {
    String classTitle(Map<String, dynamic> item) =>
        '${dateText(item['date']?.toString())} · ${item['start_time'] ?? ''}–${item['end_time'] ?? ''}';
    List<String> classLines(Map<String, dynamic> item) => [
      if (item['faculty_name'] != null) '${item['faculty_name']}',
      if (item['courses'] is List) (item['courses'] as List).join(', '),
    ];
    String slotTitle(Map<String, dynamic> slot) =>
        '${dateText(slot['date']?.toString())} · ${slot['start_time'] ?? ''}–${slot['end_time'] ?? ''}';
    String slotLine(Map<String, dynamic> slot) =>
        '${asMap(slot['branch'])['name'] ?? ''}'
        '${slot['lab_note'] == null ? '' : ' · ${slot['lab_note']}'}';
    final classTitles = [for (final item in rows) classTitle(item)];
    final classLineList = [for (final item in rows) ...classLines(item)];
    final slotTitles = [for (final slot in slots) slotTitle(slot)];
    final slotLines = [for (final slot in slots) slotLine(slot)];
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        // The FutureBuilder shows a failed reload; consuming the error
        // here keeps it from escaping as an uncaught failure.
        try {
          await _future;
        } catch (_) {}
      },
      child: StudentPageBody(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (rows.isNotEmpty)
            StudentListCard(
              children: [
                for (final (i, item) in rows.indexed)
                  StudentListRow(
                    title: classTitle(item),
                    lines: classLines(item),
                    showDivider: i < rows.length - 1,
                    fitTitlesWith: classTitles,
                    fitLinesWith: classLineList,
                  ),
              ],
            ),
          if (slots.isNotEmpty)
            StudentStack(
              children: [
                StudentSectionTitle(
                  tr(context, 'Practice timings', 'अभ्यास का समय'),
                ),
                StudentListCard(
                  children: [
                    for (final (i, slot) in slots.indexed)
                      StudentListRow(
                        title: slotTitle(slot),
                        lines: [slotLine(slot)],
                        end: _call(slot),
                        showDivider: i < slots.length - 1,
                        fitTitlesWith: slotTitles,
                        fitLinesWith: slotLines,
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// Call, when the slot's centre has a number to call.
  Widget? _call(Map<String, dynamic> slot) {
    final phone = Branch.fromJson(asMap(slot['branch'])).phoneUri;
    if (phone == null) return null;
    return TextButton.icon(
      onPressed: () => launchUrl(phone),
      icon: const Icon(Icons.call_rounded, size: 18),
      label: Text(tr(context, 'Call', 'कॉल')),
    );
  }
}

/* ── Announcements (#4) ─────────────────────────────────────────────────── */

/// Announcements in the template look: each one a card, its title at 700,
/// the message and its date under it.
class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ApiListScreen(
      title: tr(context, 'Announcements', 'घोषणाएँ'),
      path: '/v1/me/announcements',
      listKey: 'announcements',
      emptyText: tr(context, 'No announcements.', 'कोई घोषणा नहीं।'),
      emptyIcon: Icons.campaign_outlined,
      listBuilder: (context, items) => [
        StudentStack(
          children: [for (final item in items) _AnnouncementCard(item: item)],
        ),
      ],
    );
  }
}

/// One announcement: its title, the message and the date, read as one.
class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = '${item['title'] ?? ''}';
    final message = '${item['message'] ?? ''}';
    final date = dateText(item['created_at']?.toString());
    return StudentCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title.isNotEmpty) WholeWordsText(title, style: text.titleSmall),
            if (message.isNotEmpty) ...[
              const SizedBox(height: RvmSpacing.xs),
              WholeWordsText(message, style: text.bodyLarge),
            ],
            if (date.isNotEmpty) ...[
              const SizedBox(height: RvmSpacing.xs),
              WholeWordsText(date, style: text.labelSmall),
            ],
          ],
        ),
      ),
    );
  }
}

/* ── Notifications (#4) ─────────────────────────────────────────────────── */

/// Notifications in the template look: every notification as a row in one
/// card (its title, the message and its date, a chevron: a tap marks it
/// read and opens the screen it names), then "Read all" as the text
/// button, where rvm-ds@1 puts it, after the list.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/notifications')
      .observed();

  Future<void> _open(Map<String, dynamic> row) async {
    final id = '${row['id'] ?? ''}';
    if (id.isNotEmpty && row['read_at'] == null) {
      await getIt<StudentApi>().tryPostJson('/v1/me/notifications/read', {
        'ids': [id],
      });
    }
    final route = NotificationRoutes.forServerRoute('${row['route'] ?? ''}');
    if (!mounted) return;
    if (route != null) await context.push(route);
    if (!mounted) return;
    setState(() {
      _future = getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/notifications')
          .observed();
    });
  }

  Future<void> _markRead() async {
    final result = await getIt<StudentApi>().tryPostJson(
      '/v1/me/notifications/read',
      {},
    );
    if (!mounted) return;
    final failure = result.$2;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    setState(() {
      _future = getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/notifications')
          .observed();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Notifications', 'सूचनाएँ'))),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final rows = (data?['notifications'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 4),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(
                failure: failure,
                onRetry: () => setState(() {
                  _future = getIt<StudentApi>()
                      .tryGetJsonResult('/v1/me/notifications')
                      .observed();
                }),
              ),
            ),
            _ when rows.isEmpty => (
              'empty',
              StudentEmptyState(
                icon: Icons.notifications_none_rounded,
                title: tr(context, 'No notifications.', 'कोई सूचना नहीं।'),
              ),
            ),
            _ => ('notifications', _content(rows)),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(List<Map<String, dynamic>> rows) {
    List<String> lines(Map<String, dynamic> row) => [
      '${row['body'] ?? ''}',
      dateText(row['created_at']?.toString()),
    ];
    final titles = [for (final row in rows) '${row['title'] ?? ''}'];
    final allLines = [for (final row in rows) ...lines(row)];
    return StudentPageBody(
      children: [
        StudentListCard(
          children: [
            for (final (i, row) in rows.indexed)
              StudentListRow(
                title: '${row['title'] ?? ''}',
                lines: lines(row),
                onTap: () => _open(row),
                showDivider: i < rows.length - 1,
                fitTitlesWith: titles,
                fitLinesWith: allLines,
              ),
          ],
        ),
        Center(
          child: TextButton(
            onPressed: _markRead,
            child: Text(
              tr(context, 'Read all', 'सभी पढ़ें'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}
