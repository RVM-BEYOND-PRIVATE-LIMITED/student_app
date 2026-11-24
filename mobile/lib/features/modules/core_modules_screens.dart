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
import '../../core/format/server_text.dart';
import '../../core/async/observed_future.dart';
import '../../core/payments/payment_refusals.dart';
import '../../core/payments/razorpay_checkout.dart';
import '../../core/push/notification_routes.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/states.dart';
import 'api_list_screen.dart';

/* ── Fees, receipts and payments (#4) ──────────────────────────────────── */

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

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// The non-refundable tick beside the server's payment terms
  /// (`GET /v1/me/payment-terms`, contract 0.35.0). The text can be long, so
  /// the dialog scrolls.
  Future<bool> _confirmPayment(BuildContext context, PaymentTerms terms) async {
    var accepted = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          scrollable: true,
          title: Text(tr(context, 'Before you pay', 'भुगतान से पहले')),
          content: CheckboxListTile(
            value: accepted,
            onChanged: (value) => setDialog(() => accepted = value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              terms.text,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'Cancel', 'रद्द')),
            ),
            FilledButton(
              onPressed: accepted ? () => Navigator.pop(context, true) : null,
              child: Text(tr(context, 'Continue', 'आगे बढ़ें')),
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
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 4);
          }
          final (feesJson, failure) = snapshot.data ?? (null, null);
          if (failure != null) {
            // A 404 on fees means this account is not linked to an admission
            // yet. That is the normal state for a visitor, not a crash.
            if (failure.statusCode == 404) {
              return StudentEmptyState(
                icon: Icons.link_off_rounded,
                title: context.l10n.errorNotLinkedTitle,
                message: context.l10n.errorNotLinkedBody,
                action: TextButton(
                  onPressed: _reload,
                  child: Text(context.l10n.retry),
                ),
              );
            }
            return StudentErrorState(failure: failure, onRetry: _reload);
          }
          final fees = feesJson ?? const <String, dynamic>{};
          final plan = (fees['plan'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          bool payable(Map<String, dynamic> row) =>
              (row['balance_due_paise'] as num?)?.toInt() != 0;
          // One fade per screen (rvm-ds@1): the instalment due first, by its
          // date, wears it; any later one is a dark pill.
          Map<String, dynamic>? next;
          for (final row in plan.where(payable)) {
            final due = '${row['due_date'] ?? ''}';
            if (next == null ||
                due.compareTo('${next['due_date'] ?? ''}') < 0) {
              next = row;
            }
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              // The FutureBuilder shows a failed reload; consuming the error
              // here keeps it from escaping as an uncaught failure.
              try {
                await _fees;
              } catch (_) {}
            },
            child: ListView(
              padding: const EdgeInsets.all(RvmSpacing.lg),
              children: [
                ModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        money((fees['total_paise'] as num?)?.toInt() ?? 0),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(tr(context, 'Course fee', 'कोर्स फीस')),
                      const SizedBox(height: RvmSpacing.sm),
                      _kv(
                        context,
                        tr(context, 'Paid', 'चुकाया'),
                        money((fees['paid_paise'] as num?)?.toInt() ?? 0),
                      ),
                      _kv(
                        context,
                        tr(context, 'Due', 'बाकी'),
                        money((fees['due_paise'] as num?)?.toInt() ?? 0),
                      ),
                      if (fees['next_due_date'] != null)
                        _kv(
                          context,
                          tr(context, 'Next due', 'अगली तारीख'),
                          dateText('${fees['next_due_date']}'),
                        ),
                      if (fees['on_hold'] == true)
                        Text(
                          tr(context, 'Fees are on hold.', 'फीस होल्ड पर है।'),
                          style: TextStyle(color: context.palette.danger),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: RvmSpacing.md),
                Text(
                  tr(context, 'Plan', 'प्लान'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: RvmSpacing.sm),
                if (fees['plan_pending'] == true)
                  Text(
                    tr(
                      context,
                      'Your centre is setting your fee plan.',
                      'आपका सेंटर आपकी फीस योजना बना रहा है।',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.palette.fg2,
                    ),
                  ),
                for (final row in plan)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                    child: ModuleCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${row['due_date'] ?? ''}'),
                                Text(
                                  '${tr(context, 'Due', 'बाकी')}: ${money((row['balance_due_paise'] as num?)?.toInt() ?? 0)} · ${serverText(context, '${row['status'] ?? ''}')}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (identical(row, next))
                            StudentFadeButton(
                              onPressed: _paying ? null : () => _pay(row),
                              // As wide as its label, beside the Expanded
                              // column.
                              expand: false,
                              child: Text(tr(context, 'Pay', 'भुगतान')),
                            )
                          else if (payable(row))
                            FilledButton(
                              onPressed: _paying ? null : () => _pay(row),
                              // The button theme sets an infinite minimum
                              // width; beside the Expanded row that is invalid.
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 52),
                              ),
                              child: Text(tr(context, 'Pay', 'भुगतान')),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: RvmSpacing.md),
                Text(
                  tr(context, 'Receipts', 'रसीदें'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: RvmSpacing.sm),
                FutureBuilder<(Map<String, dynamic>?, Failure?)>(
                  future: _receipts,
                  builder: (context, receipts) {
                    final rows =
                        (receipts.data?.$1?['receipts'] as List<dynamic>? ??
                                const [])
                            .whereType<Map<String, dynamic>>()
                            .toList();
                    if (rows.isEmpty) {
                      return Text(
                        tr(context, 'No receipts yet.', 'अभी कोई रसीद नहीं।'),
                      );
                    }
                    return Column(
                      children: [
                        for (final row in rows)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: RvmSpacing.sm,
                            ),
                            child: ModuleCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('${row['receipt_number'] ?? ''}'),
                                        Text(
                                          '${dateText(row['payment_date']?.toString())} · ${money((row['amount_paise'] as num?)?.toInt() ?? 0)}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: tr(
                                      context,
                                      'Share PDF',
                                      'PDF साझा करें',
                                    ),
                                    onPressed: () => _shareReceipt(row),
                                    icon: const Icon(Icons.ios_share_rounded),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _kv(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

/* ── Attendance (#4) ────────────────────────────────────────────────────── */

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

  Future<void> _askCorrection(Map<String, dynamic> session) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'Ask for a correction', 'सुधार के लिए कहें')),
        content: TextField(
          controller: reason,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: tr(
              context,
              'Why were you in this class?',
              'आप इस क्लास में क्यों थे?',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'Cancel', 'रद्द')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'Send', 'भेजें')),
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
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 4);
          }
          final (data, failure) = snapshot.data ?? (null, null);
          if (failure != null) {
            // 403 STAGE_REQUIRED / 404 NOT_FOUND are the normal answers for a
            // Visitor, not a crash.
            return StudentErrorState(failure: failure, onRetry: _reload);
          }
          final json = data ?? const <String, dynamic>{};
          final overall =
              (json['overall'] as Map<String, dynamic>?) ??
              const <String, dynamic>{};
          final sessions = (json['sessions'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          return ListView(
            padding: const EdgeInsets.all(RvmSpacing.lg),
            children: [
              ModuleCard(
                child: Row(
                  children: [
                    Text(
                      '${overall['percent'] ?? 0}%',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(width: RvmSpacing.md),
                    Expanded(
                      child: Text(
                        '${tr(context, 'Present', 'उपस्थित')}: ${overall['present'] ?? 0}/${overall['marked'] ?? 0}',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: RvmSpacing.md),
              for (final session in sessions)
                Padding(
                  padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                  child: ModuleCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${dateText(session['date']?.toString())} · ${serverText(context, '${session['status'] ?? ''}')}',
                          ),
                        ),
                        if (session['status'] != 'present')
                          TextButton(
                            onPressed: () => _askCorrection(session),
                            child: Text(tr(context, 'Ask', 'पूछें')),
                          ),
                      ],
                    ),
                  ),
                ),
              FutureBuilder<(Map<String, dynamic>?, Failure?)>(
                future: _corrections,
                builder: (context, snapshot) {
                  final rows =
                      (snapshot.data?.$1?['requests'] as List<dynamic>? ??
                              const [])
                          .whereType<Map<String, dynamic>>()
                          .toList();
                  if (rows.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: RvmSpacing.md),
                      Text(
                        tr(
                          context,
                          'My correction requests',
                          'मेरे सुधार अनुरोध',
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: RvmSpacing.sm),
                      for (final row in rows)
                        Padding(
                          padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                          child: ModuleCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${dateText(row['date']?.toString())} · ${serverText(context, '${row['status'] ?? ''}')}',
                                ),
                                if (row['reason'] != null)
                                  Text(
                                    '${row['reason']}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                if (row['note'] != null)
                                  Text(
                                    '${row['note']}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/* ── Timetable (#4) ─────────────────────────────────────────────────────── */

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
      body: FutureBuilder<(Map<String, dynamic>?, Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 4);
          }
          final (classes, practice, failure) =
              snapshot.data ?? (null, null, null);
          if (failure != null) {
            return StudentErrorState(failure: failure, onRetry: _reload);
          }
          final rows = (classes?['classes'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          final slots = (practice?['slots'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          if (rows.isEmpty && slots.isEmpty) {
            return StudentEmptyState(
              icon: Icons.calendar_month_outlined,
              title: tr(context, 'No classes yet.', 'अभी कोई क्लास नहीं।'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              // The FutureBuilder shows a failed reload; consuming the error
              // here keeps it from escaping as an uncaught failure.
              try {
                await _future;
              } catch (_) {}
            },
            child: ListView(
              padding: const EdgeInsets.all(RvmSpacing.lg),
              children: [
                for (final item in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                    child: ModuleCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${dateText(item['date']?.toString())} · ${item['start_time'] ?? ''}–${item['end_time'] ?? ''}',
                          ),
                          if (item['faculty_name'] != null)
                            Text(
                              '${item['faculty_name']}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          if (item['courses'] is List)
                            Text(
                              (item['courses'] as List).join(', '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                if (slots.isNotEmpty) ...[
                  const SizedBox(height: RvmSpacing.md),
                  Text(
                    tr(context, 'Practice timings', 'अभ्यास का समय'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: RvmSpacing.sm),
                  for (final slot in slots)
                    Padding(
                      padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                      child: ModuleCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${dateText(slot['date']?.toString())} · ${slot['start_time'] ?? ''}–${slot['end_time'] ?? ''}',
                                  ),
                                  Text(
                                    '${asMap(slot['branch'])['name'] ?? ''}'
                                    '${slot['lab_note'] == null ? '' : ' · ${slot['lab_note']}'}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (Branch.fromJson(
                                  asMap(slot['branch']),
                                ).phoneUri !=
                                null)
                              TextButton.icon(
                                onPressed: () => launchUrl(
                                  Branch.fromJson(
                                    asMap(slot['branch']),
                                  ).phoneUri!,
                                ),
                                icon: const Icon(Icons.call_rounded, size: 18),
                                label: Text(tr(context, 'Call', 'कॉल')),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/* ── Announcements (#4) ─────────────────────────────────────────────────── */

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ApiListScreen(
      title: tr(context, 'Announcements', 'घोषणाएँ'),
      path: '/v1/me/announcements',
      listKey: 'announcements',
      emptyText: tr(context, 'No announcements.', 'कोई घोषणा नहीं।'),
      itemBuilder: (context, item) => ModuleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item['title'] ?? ''}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text('${item['message'] ?? ''}'),
            const SizedBox(height: 4),
            Text(
              dateText(item['created_at']?.toString()),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/* ── Notifications (#4) ─────────────────────────────────────────────────── */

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
      appBar: AppBar(
        title: Text(tr(context, 'Notifications', 'सूचनाएँ')),
        actions: [
          TextButton(
            onPressed: _markRead,
            // On the shell app bar the text button takes the shell's text.
            style: TextButton.styleFrom(
              foregroundColor: context.palette.onShell,
            ),
            child: Text(tr(context, 'Read all', 'सभी पढ़ें')),
          ),
        ],
      ),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 4);
          }
          final (data, failure) = snapshot.data ?? (null, null);
          if (failure != null) {
            return StudentErrorState(
              failure: failure,
              onRetry: () => setState(() {
                _future = getIt<StudentApi>()
                    .tryGetJsonResult('/v1/me/notifications')
                    .observed();
              }),
            );
          }
          final rows = (data?['notifications'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          if (rows.isEmpty) {
            return StudentEmptyState(
              icon: Icons.notifications_none_rounded,
              title: tr(context, 'No notifications.', 'कोई सूचना नहीं।'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(RvmSpacing.lg),
            children: [
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                  child: ModuleCard(
                    onTap: () => _open(row),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${row['title'] ?? ''}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text('${row['body'] ?? ''}'),
                        const SizedBox(height: 4),
                        Text(
                          dateText(row['created_at']?.toString()),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
