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
import '../../core/format/display_format.dart';
import '../../core/format/server_text.dart';
import '../../core/payments/payment_refusals.dart';
import '../../core/payments/razorpay_checkout.dart';
import '../../core/push/notification_routes.dart';
import '../../injection.dart';
import '../../router/app_router.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'api_list_screen.dart';
import 'attendance_parts.dart';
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
      barrierDismissible: false,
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

  /// Pays one instalment of the plan: its balance and every earlier one
  /// still due, so a later instalment can be paid early.
  Future<void> _pay(Map<String, dynamic> row) =>
      _startPayment({'purpose': 'instalment', 'due_date': row['due_date']});

  /// Pay another amount (contract 0.43.0): any whole rupee amount from ₹1 up
  /// to all that is still due, asked for in a dialog first.
  Future<void> _payAnother(int duePaise) async {
    if (_paying || duePaise < 100) return;
    int? chosen;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => ModuleDialog(
          title: tr(context, 'Pay another amount', 'कोई और राशि दें'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Continue', 'आगे बढ़ें'),
          canConfirm: chosen != null,
          children: [
            FeeAmountField(
              duePaise: duePaise,
              onChanged: (paise) => setDialog(() => chosen = paise),
            ),
          ],
        ),
      ),
    );
    final paise = chosen;
    if (ok != true || paise == null || !mounted) return;
    await _startPayment({'purpose': 'balance', 'amount_paise': paise});
  }

  Future<void> _startPayment(Map<String, dynamic> what) async {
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
            ...what,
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
        title: Text(tr(context, 'Fees', 'फीस')),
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
        '${dateText(row['due_date']?.toString())} · '
        '${tr(context, 'Due', 'बाकी')} '
        '${MoneyText.fromPaise((row['balance_due_paise'] as num?)?.toInt() ?? 0)}';
    String rowTitle(int i) => i == 0
        ? tr(context, 'Registration', 'रजिस्ट्रेशन')
        : tr(context, 'Instalment ${i + 1}', 'किस्त ${i + 1}');
    final titles = [for (var i = 0; i < plan.length; i++) rowTitle(i)];
    final lines = [for (final row in plan) dueLine(row)];
    final duePaise = (fees['due_paise'] as num?)?.toInt() ?? 0;
    final unpaid = plan.any(
      (row) => ((row['balance_due_paise'] as num?)?.toInt() ?? 0) > 0,
    );
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        try {
          await _fees;
        } catch (_) {}
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          _FeeHero(fees: fees, paying: _paying, onPay: _pay),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              StudentPageBody.side,
              StudentPageBody.gap,
              StudentPageBody.side,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: RvmSpacing.sm,
                  runSpacing: 2,
                  children: [
                    StudentSectionTitle(
                      tr(context, 'Fee plan', 'फीस प्लान'),
                    ),
                    Text(
                      tr(context, 'Set by your centre', 'सेंटर तय करता है'),
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(
                        color: context.palette.fg2,
                      ),
                    ),
                  ],
                ),
                if (fees['plan_pending'] == true) ...[
                  const SizedBox(height: RvmSpacing.xs),
                  StudentParagraph(
                    tr(
                      context,
                      'Your centre is setting your fee plan.',
                      'आपका सेंटर आपकी फीस योजना बना रहा है।',
                    ),
                  ),
                ],
                if (plan.isNotEmpty) ...[
                  const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                  StudentListCard(
                    children: [
                      for (final (i, row) in plan.indexed)
                        StudentListRow(
                          title: titles[i],
                          lines: [lines[i]],
                          pill: '${row['status'] ?? ''}'.isEmpty
                              ? null
                              : StudentStatusPill('${row['status']}'),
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
                          fitTitlesWith: titles,
                          fitLinesWith: lines,
                        ),
                    ],
                  ),
                ],
                if (duePaise >= 100 && unpaid) ...[
                  const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                  OutlinedButton(
                    key: const ValueKey('fees-pay-another'),
                    onPressed: _paying ? null : () => _payAnother(duePaise),
                    style: StudentButtonStyles.outline(
                      context,
                      size: StudentButtonSize.md,
                    ),
                    child: Text(
                      tr(context, 'Pay another amount', 'कोई और राशि दें'),
                    ),
                  ),
                ],
                if (_followUpsOf(fees) case final followUps?) ...[
                  const SizedBox(height: StudentPageBody.gap),
                  StudentSectionTitle(
                    tr(context, 'Follow-ups from RVM', 'RVM के फ़ॉलो-अप'),
                  ),
                  const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                  FeeFollowUpsPart(followUps: followUps),
                ],
                const SizedBox(height: StudentPageBody.gap),
                StudentSectionTitle(tr(context, 'Receipts', 'रसीदें')),
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                _receiptsPart(),
                const SizedBox(height: StudentPageBody.gap),
                StudentNote(
                  tr(
                    context,
                    'Every payment is part of the course fee and is '
                    'non-refundable and non-transferable in every case.',
                    'हर भुगतान कोर्स फीस का हिस्सा है और हर हाल में न वापस होने '
                    'योग्य है और न हस्तांतरणीय।',
                  ),
                ),
              ],
            ),
          ),
          ],
        ),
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
          '${dateText(row['payment_date']?.toString())} · ${MoneyText.fromPaise((row['amount_paise'] as num?)?.toInt() ?? 0)}';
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

/// The amount for Pay another amount: whole rupees from ₹1 up to all that is
/// still due. Reports the amount in paise while it is valid, null otherwise,
/// and says why when it is not.
class FeeAmountField extends StatefulWidget {
  const FeeAmountField({
    super.key,
    required this.duePaise,
    required this.onChanged,
  });

  final int duePaise;
  final ValueChanged<int?> onChanged;

  @override
  State<FeeAmountField> createState() => _FeeAmountFieldState();
}

class _FeeAmountFieldState extends State<FeeAmountField> {
  final _amount = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int? _paiseOf(String text) {
    final rupees = int.tryParse(text.trim());
    if (rupees == null || rupees < 1) return null;
    final paise = rupees * 100;
    return paise <= widget.duePaise ? paise : null;
  }

  @override
  Widget build(BuildContext context) {
    final most = MoneyText.fromPaise(widget.duePaise ~/ 100 * 100);
    return StudentField(
      label: tr(
        context,
        'Amount in rupees, ₹1 to $most',
        'राशि रुपये में, ₹1 से $most तक',
      ),
      child: TextField(
        key: const ValueKey('fees-another-amount'),
        controller: _amount,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: InputDecoration(
          prefixText: '₹ ',
          errorText: _wrong
              ? tr(
                  context,
                  'Enter a whole amount from ₹1 to $most.',
                  '₹1 से $most तक पूरी राशि लिखें।',
                )
              : null,
        ),
        onChanged: (text) {
          final paise = _paiseOf(text);
          setState(() => _wrong = text.trim().isNotEmpty && paise == null);
          widget.onChanged(paise);
        },
      ),
    );
  }
}

/// `follow_ups` from `GET /v1/me/fees` (contract 0.47.0) when RVM followed
/// the fees up at least once; null otherwise, and before migration 196.
Map<String, dynamic>? _followUpsOf(Map<String, dynamic> fees) {
  final followUps = fees['follow_ups'];
  if (followUps is! Map<String, dynamic>) return null;
  return ((followUps['count'] as num?)?.toInt() ?? 0) > 0 ? followUps : null;
}

/// RVM's follow-ups on the fees: how many, how many were answered and the
/// last date, then each one (its date, how RVM reached out, and whether it
/// was answered), newest first. Never the staff's notes or names (the
/// server does not send them).
class FeeFollowUpsPart extends StatefulWidget {
  const FeeFollowUpsPart({super.key, required this.followUps});

  final Map<String, dynamic> followUps;

  @override
  State<FeeFollowUpsPart> createState() => _FeeFollowUpsPartState();
}

class _FeeFollowUpsPartState extends State<FeeFollowUpsPart> {
  /// The rows shown before Show all.
  static const _first = 5;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final followUps = widget.followUps;
    final count = (followUps['count'] as num?)?.toInt() ?? 0;
    final answered = (followUps['answered'] as num?)?.toInt() ?? 0;
    final last = dateText(followUps['last_date']?.toString());
    final items = (followUps['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final shown = _all ? items : items.take(_first).toList();
    String channel(Object? value) => switch ('$value') {
      'whatsapp' => tr(context, 'WhatsApp', 'व्हाट्सऐप'),
      'message' => tr(context, 'Message', 'मैसेज'),
      'visit' => tr(context, 'At the centre', 'सेंटर पर'),
      _ => tr(context, 'Call', 'कॉल'),
    };
    Widget outcome(Object? value) => switch ('$value') {
      'answered' => StudentPill(
        label: tr(context, 'Answered', 'जवाब मिला'),
        tone: StudentPillTone.good,
      ),
      'not_answered' => StudentPill(
        label: tr(context, 'Not answered', 'जवाब नहीं मिला'),
        tone: StudentPillTone.bad,
      ),
      _ => StudentPill(label: tr(context, 'Reached out', 'संपर्क किया')),
    };
    final dates = [for (final item in shown) dateText('${item['date']}')];
    final channels = [for (final item in shown) channel(item['channel'])];
    return StudentStack(
      children: [
        StudentCard(
          key: const ValueKey('fees-follow-ups-summary'),
          child: WholeWordsText(
            [
              count == 1
                  ? tr(context, '1 follow-up', '1 फ़ॉलो-अप')
                  : tr(context, '$count follow-ups', '$count फ़ॉलो-अप'),
              tr(context, '$answered answered', '$answered का जवाब मिला'),
              if (last.isNotEmpty) tr(context, 'last on $last', 'आख़िरी $last'),
            ].join(' · '),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        if (shown.isNotEmpty)
          StudentListCard(
            children: [
              for (final (i, item) in shown.indexed)
                StudentListRow(
                  title: dates[i],
                  lines: [channels[i]],
                  pill: outcome(item['outcome']),
                  showDivider: i < shown.length - 1,
                  fitTitlesWith: dates,
                  fitLinesWith: channels,
                ),
            ],
          ),
        if (items.length > _first && !_all)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('fees-follow-ups-all'),
              onPressed: () => setState(() => _all = true),
              child: Text(
                tr(
                  context,
                  'Show all ${items.length}',
                  'सभी ${items.length} देखें',
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The pack's edge-to-edge dark fee block: what is paid against the course
/// fee, the progress bar and the next instalment with Pay now. A fee hold
/// is the crimson pill; a fully paid fee is the good-news pill.
class _FeeHero extends StatelessWidget {
  const _FeeHero({
    required this.fees,
    required this.paying,
    required this.onPay,
  });

  final Map<String, dynamic> fees;
  final bool paying;
  final Future<void> Function(Map<String, dynamic>) onPay;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final largeText = MediaQuery.textScalerOf(context).scale(10) / 10 > 1.5;
    final total = (fees['total_paise'] as num?)?.toInt() ?? 0;
    final paid = (fees['paid_paise'] as num?)?.toInt() ?? 0;
    final due = (fees['due_paise'] as num?)?.toInt() ?? 0;
    final onHold = asMap(fees['fee_hold'])['on_hold'] == true;
    final fullyPaid = total > 0 && due <= 0;
    Map<String, dynamic>? next;
    for (final row in (fees['plan'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()) {
      if (((row['balance_due_paise'] as num?)?.toInt() ?? 0) > 0) {
        next = row;
        break;
      }
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        StudentPageBody.side,
        RvmSpacing.md,
        StudentPageBody.side,
        RvmSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: palette.shell,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(StudentRadii.hero),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: StudentPageBody.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (largeText)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeroFigure(
                      caption: tr(context, 'Paid', 'चुकाया'),
                      value: MoneyText.fromPaise(paid),
                    ),
                    const SizedBox(height: RvmSpacing.sm),
                    _HeroFigure(
                      caption: tr(context, 'Course fee', 'कोर्स फीस'),
                      value: MoneyText.fromPaise(total),
                    ),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _HeroFigure(
                        caption: tr(context, 'Paid', 'चुकाया'),
                        value: MoneyText.fromPaise(paid),
                      ),
                    ),
                    _HeroFigure(
                      caption: tr(context, 'Course fee', 'कोर्स फीस'),
                      value: MoneyText.fromPaise(total),
                      alignEnd: true,
                    ),
                  ],
                ),
              const SizedBox(height: RvmSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(StudentRadii.full),
                child: LinearProgressIndicator(
                  value: total <= 0 ? 0 : (paid / total).clamp(0.0, 1.0),
                  minHeight: 10,
                  color: palette.accent,
                  backgroundColor: palette.shellSurface2,
                ),
              ),
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              if (onHold)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StudentPill(
                    label: tr(context, 'Fee hold', 'फीस होल्ड'),
                    tone: StudentPillTone.bad,
                  ),
                )
              else if (fullyPaid)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StudentPill(
                    label: tr(context, 'Fully paid', 'पूरी फीस जमा'),
                    tone: StudentPillTone.good,
                  ),
                ),
              if (next != null && !fullyPaid) ...[
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(RvmSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.shellSurface,
                    borderRadius: BorderRadius.circular(StudentRadii.card),
                  ),
                  child: largeText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _NextInstalmentText(next: next, text: text),
                            const SizedBox(height: RvmSpacing.sm),
                            StudentFadeButton(
                              onPressed: paying ? null : () => onPay(next!),
                              size: StudentButtonSize.md,
                              icon: Icons.currency_rupee_rounded,
                              child: Text(
                                tr(context, 'Pay now', 'अभी भुगतान'),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: _NextInstalmentText(
                                next: next,
                                text: text,
                              ),
                            ),
                            const SizedBox(width: RvmSpacing.sm),
                            StudentFadeButton(
                              onPressed: paying ? null : () => onPay(next!),
                              size: StudentButtonSize.md,
                              expand: false,
                              icon: Icons.currency_rupee_rounded,
                              child: Text(
                                tr(context, 'Pay now', 'अभी भुगतान'),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NextInstalmentText extends StatelessWidget {
  const _NextInstalmentText({required this.next, required this.text});

  final Map<String, dynamic> next;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeadlineText(
          MoneyText.fromPaise(
            (next['balance_due_paise'] as num?)?.toInt() ?? 0,
          ),
          style: text.headlineSmall?.copyWith(color: palette.onShell),
        ),
        const SizedBox(height: 2),
        WholeWordsText(
          tr(
            context,
            'Next instalment · due ${dateText('${next['due_date']}')}',
            'अगली किस्त · देय ${dateText('${next['due_date']}')}',
          ),
          style: text.bodySmall?.copyWith(color: palette.shellMuted),
        ),
      ],
    );
  }
}

class _HeroFigure extends StatelessWidget {
  const _HeroFigure({
    required this.caption,
    required this.value,
    this.alignEnd = false,
  });

  final String caption;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        WholeWordsText(
          caption,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: text.bodySmall?.copyWith(color: palette.shellMuted),
        ),
        const SizedBox(height: 2),
        HeadlineText(
          value,
          style: text.headlineMedium?.copyWith(color: palette.onShell),
        ),
      ],
    );
  }
}

/* ── Attendance (#4) ────────────────────────────────────────────────────── */

/// Attendance in the template look: the share of classes attended in the
/// heading's size and the count under it, in a card; every class as a row
/// with its state as a pill (present on the yellow tint, absent in
/// crimson), and Ask at its end for a class marked absent or not marked;
/// then the correction requests as rows, each with its state.
/// The 85% target from the joining terms (a sample rule), said in words.
String _attendanceTargetNote(BuildContext context, int? percent) {
  const target = 85;
  if (percent == null) {
    return tr(context, 'You need $target%.', '$target% चाहिए।');
  }
  return percent >= target
      ? tr(
          context,
          'You need $target%. You are fine.',
          '$target% चाहिए। आप ठीक हैं।',
        )
      : tr(
          context,
          'You need $target%. Ask your centre about the classes you missed.',
          '$target% चाहिए। छूटी कक्षाओं के बारे में सेंटर से पूछें।',
        );
}

class _AttendanceHero extends StatelessWidget {
  const _AttendanceHero({
    required this.percent,
    required this.present,
    required this.marked,
    this.course = const <String, dynamic>{},
  });

  final int percent;
  final int present;
  final int marked;

  /// The whole course so far (`course_to_date`, 0.47.0), or empty.
  final Map<String, dynamic> course;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final coursePercent = percentOf(course);
    return StudentCard(
      tint: palette.shell,
      child: Row(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(
                    value: (percent / 100).clamp(0.0, 1.0),
                    strokeWidth: 9,
                    color: palette.accent,
                    backgroundColor: palette.shellSurface2,
                  ),
                ),
                HeadlineText(
                  '$percent%',
                  style: text.headlineSmall?.copyWith(color: palette.onShell),
                ),
              ],
            ),
          ),
          const SizedBox(width: RvmSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WholeWordsText(
                  tr(
                    context,
                    '$present of $marked sessions',
                    '$marked में से $present कक्षाएँ',
                  ),
                  style: text.titleSmall?.copyWith(color: palette.onShell),
                ),
                const SizedBox(height: 2),
                WholeWordsText(
                  _attendanceTargetNote(context, coursePercent ?? percent),
                  style: text.bodySmall?.copyWith(color: palette.shellMuted),
                ),
                if (coursePercent != null) ...[
                  const SizedBox(height: RvmSpacing.xs),
                  WholeWordsText(
                    tr(
                      context,
                      'Whole course so far: $coursePercent% '
                          '(${course['present'] ?? 0} of '
                          '${course['marked'] ?? 0})',
                      'पूरा कोर्स अब तक: $coursePercent% '
                          '(${course['marked'] ?? 0} में से '
                          '${course['present'] ?? 0})',
                    ),
                    key: const ValueKey('attendance-course-to-date'),
                    style: text.bodySmall?.copyWith(color: palette.onShell),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Attendance a month at a time (contract 0.47.0, KP 4 Dec 2026): the month
/// switcher held above the page, then the month's share and the whole
/// course so far in the dark card, the batch chips when there are several,
/// the month as a calendar (each day in its state; a day with a class shows
/// its classes), each batch's card (faculty, courses, timing, where, its
/// figures so far), the classes as rows with Ask, and the correction
/// requests. One request a month, never more than the server's 62 days.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, this.today});

  /// Today's date in India; the phone's clock read in India time when null.
  /// Tests set it.
  final DateTime? today;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late final DateTime _today = AttendanceMonths.day(
    widget.today ?? IstTime.wallClock(DateTime.now()),
  );
  late DateTime _month = AttendanceMonths.first(_today);

  /// The first month the course has classes in, once the server said.
  DateTime? _firstMonth;

  /// The batch the page shows, or every batch when null.
  String? _batch;

  /// The day picked on the calendar (yyyy-mm-dd), or every day when null.
  String? _day;

  late Future<(Map<String, dynamic>?, Failure?)> _future = _read();
  late Future<(Map<String, dynamic>?, Failure?)> _corrections =
      _readCorrections();

  Future<(Map<String, dynamic>?, Failure?)> _read() {
    final (from, to) = AttendanceMonths.range(_month, _today);
    return getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/attendance?from=$from&to=$to')
        .observed();
  }

  Future<(Map<String, dynamic>?, Failure?)> _readCorrections() =>
      getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/attendance-corrections')
          .observed();

  void _reload() => setState(() {
    _future = _read();
    _corrections = _readCorrections();
  });

  /// The correction requests alone, after their own read failed.
  void _reloadCorrections() => setState(() {
    _corrections = _readCorrections();
  });

  void _moveMonth(int by) => setState(() {
    _month = AttendanceMonths.shift(_month, by);
    _day = null;
    _future = _read();
  });

  Future<void> _askCorrection(Map<String, dynamic> session) async {
    final reason = TextEditingController();
    var kind = tr(context, 'Present', 'उपस्थित');
    final reasons = [
      (tr(context, 'Present', 'उपस्थित')),
      (tr(context, 'Online', 'ऑनलाइन')),
      (tr(context, 'Medical', 'मेडिकल')),
      (tr(context, 'Other', 'अन्य')),
    ];
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => ModuleDialog(
          title: tr(context, 'Ask for a correction', 'सुधार के लिए कहें'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Send', 'भेजें'),
          children: [
            StudentField(
              label: tr(context, 'Reason', 'कारण'),
              child: Wrap(
                spacing: RvmSpacing.xs,
                runSpacing: RvmSpacing.xs,
                children: [
                  for (final label in reasons)
                    ChoiceChip(
                      label: Text(label),
                      selected: kind == label,
                      onSelected: (_) => setDialog(() => kind = label),
                    ),
                ],
              ),
            ),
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
      ),
    );
    if (ok != true || reason.text.trim().length < 5) return;
    final result = await getIt<StudentApi>()
        .tryPostJson('/v1/me/attendance-corrections', {
          'batch_id': session['batch_id'],
          'date': session['date'],
          'reason': '$kind: ${reason.text.trim()}',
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
    final first = _firstMonth;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Attendance', 'उपस्थिति'))),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AttendanceMonthBar(
            month: _month,
            onPrevious:
                (first != null && !_month.isAfter(first)) ||
                    !_month.isAfter(AttendanceMonths.shift(_today, -36))
                ? null
                : () => _moveMonth(-1),
            onNext: _month.isBefore(AttendanceMonths.first(_today))
                ? () => _moveMonth(1)
                : null,
          ),
          Expanded(
            child: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
              future: _future,
              builder: (context, snapshot) {
                final (data, failure) = snapshot.data ?? (null, null);
                final (String state, Widget shown) = switch (snapshot) {
                  _ when snapshot.connectionState == ConnectionState.waiting =>
                    ('loading', const SkeletonList(count: 4)),
                  // 403 STAGE_REQUIRED / 404 NOT_FOUND are the normal
                  // answers for a Visitor, not a crash.
                  _ when failure != null => (
                    'failure',
                    StudentErrorState(failure: failure, onRetry: _reload),
                  ),
                  _ => (
                    'attendance',
                    _content(data ?? const <String, dynamic>{}),
                  ),
                };
                return StudentReveal(stateKey: state, child: shown);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Notes the course's first month from `course_to_date` once it comes,
  /// so the month bar stops there.
  void _noteFirstMonth(Map<String, dynamic> course) {
    final from = DateTime.tryParse('${course['from'] ?? ''}');
    if (from == null) return;
    final month = AttendanceMonths.first(from);
    if (_firstMonth == month) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _firstMonth = month);
    });
  }

  Widget _content(Map<String, dynamic> json) {
    final overall = asMap(json['overall']);
    final course = asMap(json['course_to_date']);
    _noteFirstMonth(course);
    final batches = (json['batches'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final allSessions = (json['sessions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final batch = batches.any((b) => '${b['batch_id']}' == _batch)
        ? _batch
        : null;
    final inBatch = batch == null
        ? allSessions
        : allSessions.where((s) => '${s['batch_id']}' == batch).toList();
    final sessions = _day == null
        ? inBatch
        : inBatch.where((s) => '${s['date']}' == _day).toList();
    final shownBatches = [
      for (final b in batches)
        if ((batch == null || '${b['batch_id']}' == batch) && hasBatchFacts(b))
          b,
    ];
    final summary = batch == null
        ? overall
        : batches.firstWhere((b) => '${b['batch_id']}' == batch);
    final dates = [
      for (final session in sessions) dateText(session['date']?.toString()),
    ];
    // The correction requests come on their own; their part joins the page
    // only once it has something to show, so it leaves no gap before then.
    return FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _corrections,
      builder: (context, corrections) => StudentPageBody(
        children: [
          _AttendanceHero(
            percent: (summary['percent'] as num?)?.toInt() ?? 0,
            present: (summary['present'] as num?)?.toInt() ?? 0,
            marked: (summary['marked'] as num?)?.toInt() ?? 0,
            course: batch == null ? course : const <String, dynamic>{},
          ),
          if (batches.length > 1) _batchChips(batches, batch),
          AttendanceCalendar(
            month: _month,
            today: _today,
            sessions: inBatch,
            selected: _day,
            onDay: (day) => setState(() => _day = _day == day ? null : day),
          ),
          for (final b in shownBatches) AttendanceBatchCard(batch: b),
          if (_day != null) _dayHeading(_day!),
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

  /// One chip a batch, and All: the page then shows that batch's share,
  /// days and classes.
  Widget _batchChips(List<Map<String, dynamic>> batches, String? selected) {
    String name(Map<String, dynamic> b) {
      final value = '${b['batch_name'] ?? ''}'.trim();
      return value.isEmpty ? tr(context, 'Batch', 'बैच') : value;
    }

    return Wrap(
      key: const ValueKey('attendance-batch-chips'),
      spacing: RvmSpacing.xs,
      runSpacing: RvmSpacing.xs,
      children: [
        ChoiceChip(
          label: Text(tr(context, 'All batches', 'सभी बैच')),
          selected: selected == null,
          onSelected: (_) => setState(() {
            _batch = null;
            _day = null;
          }),
        ),
        for (final b in batches)
          ChoiceChip(
            label: Text(name(b)),
            selected: selected == '${b['batch_id']}',
            onSelected: (_) => setState(() {
              _batch = '${b['batch_id']}';
              _day = null;
            }),
          ),
      ],
    );
  }

  /// The picked day's heading, with All days to show the month again.
  Widget _dayHeading(String day) => Row(
    children: [
      Expanded(
        child: StudentSectionTitle(
          tr(
            context,
            'Classes on ${dateText(day)}',
            '${dateText(day)} की कक्षाएँ',
          ),
        ),
      ),
      TextButton(
        key: const ValueKey('attendance-all-days'),
        onPressed: () => setState(() => _day = null),
        child: Text(tr(context, 'All days', 'सभी दिन')),
      ),
    ],
  );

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

/// The pack's "Now" card: the online class that can be joined, with Join on
/// Meet when the server sent a link. The card comes from
/// `/v1/me/online-classes`; the timetable rows carry no link.
class _NowClassCard extends StatelessWidget {
  const _NowClassCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final batch = '${item['batch_name'] ?? ''}';
    final start = '${item['start'] ?? ''}';
    final end = '${item['end'] ?? ''}';
    final link = '${item['link'] ?? ''}';
    final canJoin = item['can_join'] == true && link.isNotEmpty;
    final reason = '${item['reason'] ?? ''}';
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StudentPill(
                label: tr(context, 'Now', 'अभी'),
                tone: StudentPillTone.inverse,
              ),
              const Spacer(),
              if (start.isNotEmpty)
                Text(
                  end.isEmpty ? start : '$start–$end',
                  style: text.labelSmall,
                ),
            ],
          ),
          const SizedBox(height: RvmSpacing.sm),
          Text(
            batch.isEmpty ? tr(context, 'Online class', 'ऑनलाइन क्लास') : batch,
            style: text.titleLarge,
          ),
          if (!canJoin && reason.isNotEmpty) ...[
            const SizedBox(height: RvmSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StudentPill(label: serverText(context, reason)),
            ),
          ],
          if (canJoin) ...[
            const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
            StudentFadeButton(
              onPressed: () => launchUrl(Uri.parse(link)),
              size: StudentButtonSize.md,
              icon: Icons.videocam_rounded,
              child: Text(tr(context, 'Join on Meet', 'Meet पर जुड़ें')),
            ),
          ],
        ],
      ),
    );
  }
}

/// The pack's Day / Week switch and the day strip above the classes.
class _TimetableViewBar extends StatelessWidget {
  const _TimetableViewBar({
    required this.week,
    required this.days,
    required this.selected,
    required this.onWeek,
    required this.onDay,
  });

  final bool week;
  final List<String> days;
  final String? selected;
  final ValueChanged<bool> onWeek;
  final ValueChanged<String> onDay;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    Widget segment(String label, bool value) {
      final on = week == value;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: GestureDetector(
            onTap: () => onWeek(value),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: RvmSpacing.sm + 2),
              decoration: BoxDecoration(
                color: on ? palette.onShell : null,
                borderRadius: BorderRadius.circular(StudentRadii.full),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: text.labelSmall?.copyWith(
                  color: on ? palette.shell : palette.fg2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(StudentRadii.full),
          ),
          child: Row(
            children: [
              segment(tr(context, 'Day', 'दिन'), false),
              segment(tr(context, 'Week', 'हफ़्ता'), true),
            ],
          ),
        ),
        if (days.isNotEmpty) ...[
          const SizedBox(height: RvmSpacing.sm),
          Wrap(
            spacing: RvmSpacing.xs,
            runSpacing: RvmSpacing.xs,
            children: [
              for (final date in days)
                _DayChip(
                  label: dateText(date),
                  selected: !week && date == selected,
                  onTap: () => onDay(date),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    return Material(
      color: selected ? palette.secondary : palette.surface,
      borderRadius: BorderRadius.circular(StudentRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StudentRadii.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RvmSpacing.sm,
            vertical: RvmSpacing.xs,
          ),
          child: Text(
            label,
            style: text.labelSmall?.copyWith(
              color: selected ? palette.onSecondary : palette.fg1,
            ),
          ),
        ),
      ),
    );
  }
}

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
  bool _week = true;
  String? _day;
  late Future<
    (
      Map<String, dynamic>?,
      Map<String, dynamic>?,
      Map<String, dynamic>?,
      Failure?,
    )
  >
  _future = _load().observed();

  Future<
    (
      Map<String, dynamic>?,
      Map<String, dynamic>?,
      Map<String, dynamic>?,
      Failure?,
    )
  >
  _load() async {
    final api = getIt<StudentApi>();
    final classes = await api.tryGetJsonResult('/v1/me/timetable');
    if (classes.$2 != null) return (null, null, null, classes.$2);
    // Only hybrid students get slots; a closed switch or another stage must
    // never hide the timetable. The online classes give the Join link.
    final practice = await api.tryGetJsonResult('/v1/me/practice-slots');
    final online = await api.tryGetJsonResult('/v1/me/online-classes');
    return (classes.$1, practice.$1, online.$1, null);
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
            (
              Map<String, dynamic>?,
              Map<String, dynamic>?,
              Map<String, dynamic>?,
              Failure?,
            )
          >(
            future: _future,
            builder: (context, snapshot) {
              final (classes, practice, online, failure) =
                  snapshot.data ?? (null, null, null, null);
              final rows = (classes?['classes'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
              final slots = (practice?['slots'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
              final onlineClasses =
                  (online?['classes'] as List<dynamic>? ?? const [])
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
                _ => (
                  'timetable',
                  _content(rows, slots, onlineClasses),
                ),
              };
              return StudentReveal(stateKey: state, child: shown);
            },
          ),
    );
  }

  Widget _content(
    List<Map<String, dynamic>> rows,
    List<Map<String, dynamic>> slots,
    List<Map<String, dynamic>> online,
  ) {
    final days = <String>[];
    for (final row in rows) {
      final date = '${row['date'] ?? ''}';
      if (date.isNotEmpty && !days.contains(date)) days.add(date);
    }
    final selected = _day ?? (days.isEmpty ? null : days.first);
    final shown = _week
        ? rows
        : rows.where((row) => '${row['date'] ?? ''}' == selected).toList();
    Map<String, dynamic>? now;
    for (final item in online) {
      if (item['can_join'] == true) {
        now = item;
        break;
      }
    }
    final feeHold = online.any((item) => '${item['reason'] ?? ''}' == 'fee_hold');
    String classTitle(Map<String, dynamic> item) =>
        '${dateText(item['date']?.toString())} · ${item['start_time'] ?? ''}–${item['end_time'] ?? ''}';
    List<String> classLines(Map<String, dynamic> item) => [
      if ('${item['batch_name'] ?? ''}'.trim().isNotEmpty)
        '${item['batch_name']}'.trim(),
      if (item['faculty_name'] != null) '${item['faculty_name']}',
      if (item['courses'] is List) (item['courses'] as List).join(', '),
    ];
    String slotTitle(Map<String, dynamic> slot) =>
        '${dateText(slot['date']?.toString())} · ${slot['start_time'] ?? ''}–${slot['end_time'] ?? ''}';
    String slotLine(Map<String, dynamic> slot) =>
        '${asMap(slot['branch'])['name'] ?? ''}'
        '${slot['lab_note'] == null ? '' : ' · ${slot['lab_note']}'}';
    final classTitles = [for (final item in shown) classTitle(item)];
    final classLineList = [for (final item in shown) ...classLines(item)];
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
          if (now != null) _NowClassCard(item: now),
          _TimetableViewBar(
            week: _week,
            days: days,
            selected: selected,
            onWeek: (value) => setState(() => _week = value),
            onDay: (date) => setState(() {
              _week = false;
              _day = date;
            }),
          ),
          if (shown.isNotEmpty)
            StudentListCard(
              children: [
                for (final (i, item) in shown.indexed)
                  StudentListRow(
                    title: classTitle(item),
                    lines: classLines(item),
                    showDivider: i < shown.length - 1,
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
          StudentListCard(
            children: [
              StudentListRow(
                title: tr(context, 'Quiz of the day', 'आज की क्विज़'),
                onTap: () => context.push(Routes.dailyQuiz),
              ),
              if (feeHold) ...[
                const Divider(height: 1),
                StudentListRow(
                  title: tr(context, 'Pay fees', 'फीस जमा करें'),
                  onTap: () => context.push(Routes.fees),
                ),
              ],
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
      title: tr(context, 'Notices', 'सूचनाएँ'),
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
    final palette = context.palette;
    final title = '${item['title'] ?? ''}';
    final message = '${item['message'] ?? ''}';
    final scope = serverText(context, '${item['scope'] ?? ''}');
    final date = dateText(item['created_at']?.toString());
    return StudentCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: RvmSpacing.sm,
              runSpacing: RvmSpacing.xs,
              children: [
                if (scope.isNotEmpty)
                  StudentPill(label: scope, tone: StudentPillTone.inverse),
                if (date.isNotEmpty)
                  WholeWordsText(
                    date,
                    style: text.labelSmall?.copyWith(color: palette.fg2),
                  ),
              ],
            ),
            if (title.isNotEmpty) ...[
              const SizedBox(height: RvmSpacing.sm),
              WholeWordsText(title, style: text.titleMedium),
            ],
            if (message.isNotEmpty) ...[
              const SizedBox(height: RvmSpacing.xs),
              WholeWordsText(message, style: text.bodyLarge),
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
    return FutureBuilder<(Map<String, dynamic>?, Failure?)>(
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
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'Notifications', 'सूचनाएँ')),
            actions: [
              if (state == 'notifications')
                TextButton(
                  onPressed: _markRead,
                  child: Text(tr(context, 'Read all', 'सभी पढ़ें')),
                ),
            ],
          ),
          body: StudentReveal(stateKey: state, child: shown),
        );
      },
    );
  }

  Widget _content(List<Map<String, dynamic>> rows) {
    final now = IstTime.wallClock(DateTime.now());
    final today = <Map<String, dynamic>>[];
    final earlier = <Map<String, dynamic>>[];
    for (final row in rows) {
      final at = DateTime.tryParse('${row['created_at'] ?? ''}');
      final local = at == null ? null : IstTime.wallClock(at);
      final isToday =
          local != null &&
          local.year == now.year &&
          local.month == now.month &&
          local.day == now.day;
      (isToday ? today : earlier).add(row);
    }
    Widget group(String heading, List<Map<String, dynamic>> items) {
      return StudentStack(
        children: [
          StudentSectionTitle(heading),
          StudentListCard(
            children: [
              for (final (i, row) in items.indexed)
                StudentModuleTile(
                  icon: _categoryIcon('${row['category'] ?? ''}'),
                  title: '${row['title'] ?? ''}',
                  detail: '${row['body'] ?? ''}',
                  detailMaxLines: null,
                  onTap: () => _open(row),
                  showDivider: i < items.length - 1,
                ),
            ],
          ),
        ],
      );
    }

    return StudentPageBody(
      children: [
        if (today.isNotEmpty) group(tr(context, 'Today', 'आज'), today),
        if (earlier.isNotEmpty) group(tr(context, 'Earlier', 'पहले'), earlier),
      ],
    );
  }

  static IconData _categoryIcon(String category) => switch (category) {
    'classes' => Icons.calendar_month_outlined,
    'fees' => Icons.receipt_long_outlined,
    'complaints' => Icons.help_outline_rounded,
    'community' => Icons.forum_outlined,
    'placement' => Icons.work_outline_rounded,
    'account' => Icons.person_outline_rounded,
    _ => Icons.notifications_none_rounded,
  };
}
