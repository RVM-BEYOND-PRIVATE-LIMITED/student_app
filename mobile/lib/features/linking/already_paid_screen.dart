import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/format/display_format.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';
import '../auth/bloc/auth_bloc.dart';

/// "I have already paid" (student_app #2, item 5). The server matches the
/// sign-in phone to a Scheduler admission; nothing is worked out on the phone.
/// No match, or more than one, sends the student to "Ask your centre", where
/// he picks his branch and asks it to link the admission.
///
/// The rvm-ds@1 template look (#102), in the design's order: the found
/// admission and its amounts, or the form that asks the centre, under the
/// dark app bar; grey blocks while it checks.
class AlreadyPaidScreen extends StatefulWidget {
  const AlreadyPaidScreen({super.key});

  @override
  State<AlreadyPaidScreen> createState() => _AlreadyPaidScreenState();
}

class _AlreadyPaidScreenState extends State<AlreadyPaidScreen> {
  final _name = TextEditingController();
  final _admissionNumber = TextEditingController();
  bool _loading = true;
  bool _requesting = false;
  Admission? _admission;
  List<Branch> _branches = const [];
  int? _branchId;
  Failure? _failure;
  String? _requestMessage;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _name.dispose();
    _admissionNumber.dispose();
    super.dispose();
  }

  /// The linked admission, or null when this account is not linked yet.
  /// The 404 is the expected answer here and is not thrown (see
  /// [StudentApi.admissionIfLinked]); any other refusal is thrown and shown.
  Future<Admission?> _admissionIfLinked() =>
      getIt<StudentApi>().admissionIfLinked();

  Future<void> _showAdmission(
    Admission admission,
    StudentAccount? account,
  ) async {
    if (!mounted) return;
    if (account != null) {
      context.read<AuthBloc>().add(AuthAccountUpdated(account));
    }
    setState(() {
      _admission = admission;
      _failure = null;
      _loading = false;
    });
  }

  Future<void> _check() async {
    setState(() {
      _loading = true;
      _failure = null;
      _requestMessage = null;
    });
    final api = getIt<StudentApi>();
    try {
      // An account already linked at sign-in (or by a previous tap, or by the
      // centre) must show its admission at once. Before this, link/auto
      // answered 409 ALREADY_LINKED and the screen showed "Request not
      // completed", even though the admission was there to read.
      final already = await _admissionIfLinked();
      if (already != null) {
        await _showAdmission(already, null);
        return;
      }

      final result = await api.tryLinkAutomatically();
      if (result != null && result.state == LinkResultState.linked) {
        final admission = await api.admissionIfLinked();
        if (admission != null) {
          await _showAdmission(admission, result.account);
          return;
        }
      }
      final branches = await api.branches();
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _branchId ??= branches.isEmpty ? null : branches.first.id;
        _loading = false;
      });
    } on Failure catch (failure) {
      // A race or an older server can still answer 409 ALREADY_LINKED; the
      // admission is the right screen in that case, never an error.
      if (failure.statusCode == 409 && failure.code == 'ALREADY_LINKED') {
        try {
          final admission = await api.admissionIfLinked();
          if (admission != null) {
            await _showAdmission(admission, null);
            return;
          }
          if (!mounted) return;
          setState(() {
            _failure = failure;
            _loading = false;
          });
          return;
        } on Failure catch (again) {
          if (!mounted) return;
          setState(() {
            _failure = again;
            _loading = false;
          });
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failure = const UnknownFailure();
        _loading = false;
      });
    }
  }

  Future<void> _requestLink() async {
    final branchId = _branchId;
    final name = _name.text.trim();
    if (branchId == null || name.length < 2 || _requesting) return;
    setState(() {
      _requesting = true;
      _failure = null;
    });
    try {
      final result = await getIt<StudentApi>().requestLink(
        branchId: branchId,
        name: name,
        admissionNumber: _admissionNumber.text.trim(),
      );
      if (!mounted) return;
      context.read<AuthBloc>().add(AuthAccountUpdated(result.account));
      setState(() {
        _requesting = false;
        _requestMessage = context.l10n.alreadyPaidRequested;
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _requesting = false;
        _failure = failure;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _requesting = false;
        _failure = const UnknownFailure();
      });
    }
  }

  Future<void> _call(String? number) async {
    if (number == null || number.trim().isEmpty) return;
    final uri = Uri(
      scheme: 'tel',
      path: number.replaceAll(RegExp(r'[^0-9+]'), ''),
    );
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.alreadyPaidTitle)),
      body: _loading
          ? const SkeletonList(count: 3)
          : _failure != null
          ? StudentErrorState(failure: _failure!, onRetry: _check)
          : _admission != null
          ? _AdmissionView(admission: _admission!)
          : _AskCentre(
              branches: _branches,
              branchId: _branchId,
              name: _name,
              admissionNumber: _admissionNumber,
              requesting: _requesting,
              requestMessage: _requestMessage,
              onBranch: (id) => setState(() => _branchId = id),
              onRequest: _requestLink,
              onCall: _call,
              onCheckAgain: _check,
            ),
    );
  }
}

/// The admission the server matched (the rvm-ds@1 template look): the
/// heading, the admission number in the heading's size, each amount as its
/// muted label over the amount (big numbers in the display face), the old
/// portal's line where no paid figure is shown, then the fee plan as rows
/// in a card.
class _AdmissionView extends StatelessWidget {
  const _AdmissionView({required this.admission});

  final Admission admission;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final plan = admission.plan;
    return StudentPageBody(
      children: [
        StudentHeading(l10n.alreadyPaidFound),
        HeadlineText(admission.admissionNumber, style: text.headlineSmall),
        _Money(
          label: l10n.alreadyPaidTotal,
          value: MoneyText.fromPaise(admission.totalFeesPaise),
        ),
        if (admission.totalPaidPaise != null)
          _Money(
            label: l10n.alreadyPaidPaid,
            value: MoneyText.fromPaise(admission.totalPaidPaise!),
          )
        else
          StudentParagraph(l10n.alreadyPaidLegacy),
        _Money(
          label: l10n.alreadyPaidDue,
          value: MoneyText.fromPaise(admission.remainingDuePaise),
        ),
        StudentParagraph(l10n.alreadyPaidPlan),
        if (plan.isNotEmpty)
          StudentCard(
            padding: const EdgeInsets.all(RvmSpacing.sm),
            child: Column(
              children: [
                for (final (i, row) in plan.indexed)
                  _PlanRow(row: row, showDivider: i < plan.length - 1),
              ],
            ),
          ),
      ],
    );
  }
}

/// One amount: its muted label over the amount in the heading's size (the
/// design system's big numbers). A long amount at large text keeps to one
/// line and shrinks to the width rather than break.
class _Money extends StatelessWidget {
  const _Money({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudentParagraph(label),
        const SizedBox(height: RvmSpacing.xs),
        HeadlineText(value, style: Theme.of(context).textTheme.headlineSmall),
      ],
    );
  }
}

/// One instalment of the plan as a row: its due date and its status under
/// it, the amount at the end; on a narrow phone or at large text the
/// amount goes under the status (StudentEndOrBelow).
class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.row, required this.showDivider});

  final Installment row;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final due = row.dueDate;
    final date = due == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(due);
    final amount = MoneyText.fromPaise(row.amountPaise);
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (date != null) WholeWordsText(date, style: text.titleSmall),
        WholeWordsText(row.status, style: text.labelSmall),
      ],
    );
    final money = WholeWordsText(amount, style: text.titleSmall);
    Widget content = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: ConstrainedBox(
        // 56 with the padding above and below.
        constraints: const BoxConstraints(minHeight: 56 - 2 * RvmSpacing.sm),
        child: StudentEndOrBelow(main: words, end: money),
      ),
    );
    if (showDivider) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          content,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
            child: Divider(),
          ),
        ],
      );
    }
    return MergeSemantics(child: content);
  }
}

/// No match for the phone (the rvm-ds@1 template look): the heading and its
/// line, the request's answer once sent, the centre, the name and the
/// admission number as fields with their labels above, then Call (outline,
/// when the centre has a number), Ask your centre to link (the one fade)
/// and Check again (text).
class _AskCentre extends StatelessWidget {
  const _AskCentre({
    required this.branches,
    required this.branchId,
    required this.name,
    required this.admissionNumber,
    required this.requesting,
    required this.requestMessage,
    required this.onBranch,
    required this.onRequest,
    required this.onCall,
    required this.onCheckAgain,
  });

  final List<Branch> branches;
  final int? branchId;
  final TextEditingController name;
  final TextEditingController admissionNumber;
  final bool requesting;
  final String? requestMessage;
  final ValueChanged<int> onBranch;
  final VoidCallback onRequest;
  final Future<void> Function(String?) onCall;
  final VoidCallback onCheckAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final selected = branches
        .where((branch) => branch.id == branchId)
        .cast<Branch?>()
        .firstWhere((branch) => true, orElse: () => null);
    final message = requestMessage;
    return StudentPageBody(
      children: [
        StudentHeading(l10n.alreadyPaidNotFound),
        StudentParagraph(l10n.alreadyPaidNotFoundBody),
        if (message != null)
          Semantics(
            liveRegion: true,
            child: StudentCard(
              child: WholeWordsText(message, style: text.bodyMedium),
            ),
          ),
        StudentStack(
          children: [
            StudentField(
              label: l10n.alreadyPaidBranch,
              child: DropdownButtonFormField<int>(
                initialValue: branchId,
                isExpanded: true,
                // A long centre name at large text wraps and the menu row
                // grows with it, rather than overflow a fixed height.
                itemHeight: null,
                items: [
                  for (final branch in branches)
                    DropdownMenuItem(
                      value: branch.id,
                      child: Text(branch.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) onBranch(value);
                },
              ),
            ),
            StudentField(
              label: l10n.alreadyPaidName,
              child: TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
              ),
            ),
            StudentField(
              label: l10n.alreadyPaidAdmissionNumber,
              child: TextField(controller: admissionNumber),
            ),
          ],
        ),
        StudentStack(
          children: [
            if (selected?.callNumber != null)
              OutlinedButton.icon(
                onPressed: () => onCall(selected?.callNumber),
                icon: const Icon(Icons.call_rounded),
                label: Text(l10n.alreadyPaidCall, textAlign: TextAlign.center),
              ),
            // The screen's one main action; a spinner while the request
            // goes.
            StudentFadeButton(
              onPressed: onRequest,
              busy: requesting,
              child: Text(l10n.alreadyPaidRequest),
            ),
            Center(
              child: TextButton(
                onPressed: onCheckAgain,
                child: Text(l10n.jobsCheckAgain, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
