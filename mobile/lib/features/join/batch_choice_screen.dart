import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import '../modules/api_list_screen.dart' show dateText;

/// Pack 03 `student.batch_choice` as its own screen: a registered student
/// with no batch picks one from the batches open to his course and centre.
/// Only the course and timings show, never faculty names or seat counts.
/// Confirm checks the room on the server and puts him on the roster; Call
/// centre opens the dialer.
class BatchChoiceScreen extends StatefulWidget {
  const BatchChoiceScreen({super.key});

  @override
  State<BatchChoiceScreen> createState() => _BatchChoiceScreenState();
}

class _BatchChoiceScreenState extends State<BatchChoiceScreen> {
  late Future<_BatchData> _future;
  BatchOption? _selected;
  Branch? _centre;
  bool _sending = false;
  String? _confirmed;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _future = _read();
    });
  }

  Future<_BatchData> _read() async {
    final api = getIt<StudentApi>();
    final (batchesJson, batchesFailure) = await api.tryGetJsonResult(
      '/v1/me/batches',
    );
    if (batchesFailure != null) {
      return _BatchData(failure: batchesFailure);
    }
    final batches = [
      for (final row in asList(batchesJson?['batches']))
        BatchOption.fromJson(asMap(row)),
    ];
    // The centre's number is a courtesy; a refusal only hides the button.
    Branch? centre;
    try {
      final (branches, _) = await api.publicBranchesResult();
      centre = branches?.isNotEmpty == true ? branches!.first : null;
    } catch (_) {
      centre = null;
    }
    return _BatchData(batches: batches, centre: centre);
  }

  Future<void> _confirm(BatchOption batch) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final (json, failure) = await getIt<StudentApi>().tryPostJson(
        '/v1/me/batch-choices',
        {'batch_id': batch.batchId, 'course_id': batch.courseId},
      );
      if (!mounted) return;
      if (failure != null) {
        showFailureSnackBar(context, failure);
        return;
      }
      final state = json?['state'];
      setState(() {
        _confirmed = state == 'recorded_dry_run'
            ? tr(
                context,
                'Choice recorded; the centre will confirm it.',
                'चुनाव दर्ज हुआ; सेंटर पुष्टि करेगा।',
              )
            : tr(context, 'Seat taken.', 'सीट ले ली।');
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _call() async {
    var centre = _centre;
    if (centre?.phoneUri == null) {
      try {
        final (branches, _) =
            await getIt<StudentApi>().publicBranchesResult();
        if (branches != null && branches.isNotEmpty) {
          centre = branches.first;
          if (mounted) setState(() => _centre = centre);
        }
      } catch (_) {
        // The read is best effort; the button does nothing without a number.
      }
    }
    final uri = centre?.phoneUri;
    if (uri == null) return;
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Choose your batch', 'बैच चुनें'))),
      body: FutureBuilder<_BatchData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 3);
          }
          final data = snapshot.data;
          if (snapshot.hasError || (data?.failure != null)) {
            return StudentErrorState(
              failure: data?.failure ?? UnknownFailure(),
              onRetry: _load,
            );
          }
          final batches = data?.batches ?? const <BatchOption>[];
          if (_confirmed != null) {
            return _Confirmed(message: _confirmed!, centre: _centre);
          }
          if (batches.isEmpty) {
            return StudentPageBody(
              children: [
                StudentCard(
                  child: Text(
                    tr(
                      context,
                      'No batch is open for your course right now. The centre will open the next one soon.',
                      'अभी आपके कोर्स के लिए कोई बैच खुला नहीं है। सेंटर जल्द अगला बैच खोलेगा।',
                    ),
                  ),
                ),
                StudentFadeButton(
                  onPressed: _call,
                  icon: Icons.call_outlined,
                  child: Text(tr(context, 'Call centre', 'सेंटर को कॉल करें')),
                ),
              ],
            );
          }
          return StudentPageBody(
            children: [
              Text(
                tr(
                  context,
                  'Pick the batch that suits your timings. Only the course and timings show.',
                  'अपने समय के अनुसार बैच चुनें। सिर्फ़ कोर्स और समय दिखेगा।',
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              StudentCard(
                padding: const EdgeInsets.all(RvmSpacing.sm),
                child: Column(
                  children: [
                    for (final (i, batch) in batches.indexed)
                      _BatchChoiceRow(
                        batch: batch,
                        selected: _selected?.batchId == batch.batchId,
                        onSelect: () => setState(() => _selected = batch),
                        showDivider: i < batches.length - 1,
                      ),
                  ],
                ),
              ),
              StudentFadeButton(
                onPressed:
                    _selected == null || _sending ? null : () => _confirm(_selected!),
                busy: _sending,
                icon: Icons.check_circle_outline_rounded,
                child: Text(tr(context, 'Confirm batch', 'बैच पक्का करें')),
              ),
              OutlinedButton.icon(
                onPressed: _call,
                icon: const Icon(Icons.call_outlined),
                label: Text(tr(context, 'Call centre', 'सेंटर को कॉल करें')),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BatchData {
  const _BatchData({this.batches = const [], this.centre, this.failure});
  final List<BatchOption> batches;
  final Branch? centre;
  final Failure? failure;
}

class _BatchChoiceRow extends StatelessWidget {
  const _BatchChoiceRow({
    required this.batch,
    required this.selected,
    required this.onSelect,
    required this.showDivider,
  });

  final BatchOption batch;
  final bool selected;
  final VoidCallback onSelect;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final days = batch.daysOfWeek.isNotEmpty ? batch.daysOfWeek.join(', ') : '';
    final row = InkWell(
      onTap: batch.batchId.isEmpty ? null : onSelect,
      child: Padding(
        padding: const EdgeInsets.all(RvmSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? palette.accentDark : palette.fg2,
            ),
            const SizedBox(width: RvmSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WholeWordsText(batch.courseName, style: text.titleSmall),
                  WholeWordsText(
                    [
                      if (batch.startDate != null)
                        dateText(batch.startDate),
                      if (days.isNotEmpty) days,
                      if (batch.startTime != null && batch.endTime != null)
                        '${batch.startTime}–${batch.endTime}',
                    ].join(' · '),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (!showDivider) return row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
          child: Divider(),
        ),
      ],
    );
  }
}

class _Confirmed extends StatelessWidget {
  const _Confirmed({required this.message, this.centre});

  final String message;
  final Branch? centre;

  @override
  Widget build(BuildContext context) {
    return StudentPageBody(
      children: [
        StudentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: context.palette.accentDark,
                  ),
                  const SizedBox(width: RvmSpacing.sm),
                  Expanded(
                    child: WholeWordsText(
                      message,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (centre?.phoneUri != null)
          OutlinedButton.icon(
            onPressed: () => launchUrl(centre!.phoneUri!),
            icon: const Icon(Icons.call_outlined),
            label: Text(tr(context, 'Call centre', 'सेंटर को कॉल करें')),
          ),
      ],
    );
  }
}
