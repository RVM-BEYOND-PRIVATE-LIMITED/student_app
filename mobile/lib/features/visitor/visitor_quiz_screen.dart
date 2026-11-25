import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import '../join/join_screen.dart';
import '../modules/api_list_screen.dart';

/// A visitor quiz (`GET /v1/visitor/quizzes/{id}`): its questions, the
/// student's answers sent for the server to score, and the course the
/// course quiz suggests, with Join this course. Opened from the Visits
/// screen and from Home's "Before you join" (student_app #103, N03).
///
/// The rvm-ds@1 template look (#102): each question's prompt over its
/// answers as radio rows in one card, Submit as the screen's one fade, then
/// the score (the h2) and the suggested course as a row with Join this
/// course at its end. Grey blocks while the quiz loads; a failed read is
/// the error state with Try again; each faded in.
class VisitorQuizScreen extends StatefulWidget {
  const VisitorQuizScreen({super.key, required this.id, required this.title});
  final String id;
  final String title;
  @override
  State<VisitorQuizScreen> createState() => _VisitorQuizScreenState();
}

class _VisitorQuizScreenState extends State<VisitorQuizScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _load();
  final Map<String, String> _answers = {};
  String? _result;
  Map<String, dynamic>? _suggested;

  Future<(Map<String, dynamic>?, Failure?)> _load() => getIt<StudentApi>()
      .tryGetJsonResult('/v1/visitor/quizzes/${widget.id}')
      .observed();

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _submit() async {
    final reply = await getIt<StudentApi>().tryPostJson(
      '/v1/visitor/quizzes/${widget.id}/attempts',
      {'answers': _answers},
    );
    if (!mounted) return;
    final failure = reply.$2;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    final result = reply.$1 ?? const <String, dynamic>{};
    final suggested = asMap(result['suggested_course']);
    setState(() {
      _result = '${result['score'] ?? 0}/${result['max_score'] ?? 0}';
      _suggested = suggested.isEmpty ? null : suggested;
    });
  }

  Future<void> _joinSuggested() async {
    await getIt<StudentApi>().tryPostJson('/v1/visitor/events', {
      'kind': 'want_to_join',
      'course_id': '${_suggested!['id'] ?? ''}',
    });
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const JoinScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final (String state, Widget shown) = switch (snapshot) {
            // A skeleton, never a spinner on a blank screen (rvm-ds@1).
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 3),
            ),
            _ when failure != null => (
              'failure',
              StudentErrorState(failure: failure, onRetry: _reload),
            ),
            _ => ('quiz', _content(data ?? const <String, dynamic>{})),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(Map<String, dynamic> data) {
    final questions = (data['questions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final suggested = _suggested;
    return StudentPageBody(
      children: [
        for (final question in questions) _question(question),
        // The quiz's one main action.
        StudentFadeButton(
          onPressed: _submit,
          child: Text(tr(context, 'Submit', 'जमा करें')),
        ),
        if (_result != null)
          StudentHeading('${tr(context, 'Score', 'स्कोर')}: $_result'),
        if (suggested != null)
          StudentStack(
            children: [
              StudentSectionTitle(
                tr(context, 'A course for you', 'आपके लिए एक कोर्स'),
              ),
              StudentListCard(
                children: [
                  StudentListRow(
                    title:
                        '${suggested['name'] ?? ''} · '
                        '${money((suggested['price_paise'] as num?)?.toInt() ?? 0)}',
                    end: TextButton(
                      onPressed: _joinSuggested,
                      child: WholeWordsText(
                        tr(context, 'Join this course', 'इस कोर्स में जुड़ें'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  /// One question: its prompt (`.p.muted`) over its answers as radio rows
  /// in one card; a tap chooses an answer.
  Widget _question(Map<String, dynamic> question) {
    final id = '${question['id']}';
    final options = (question['options'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    String label(Map<String, dynamic> option) => '${option['label'] ?? ''}';
    return StudentStack(
      children: [
        StudentParagraph('${question['prompt'] ?? ''}'),
        if (options.isNotEmpty)
          StudentListCard(
            children: [
              for (final (i, option) in options.indexed)
                StudentRadioRow(
                  title: label(option),
                  selected: _answers[id] == '${option['key']}',
                  onTap: () =>
                      setState(() => _answers[id] = '${option['key']}'),
                  showDivider: i < options.length - 1,
                  fitTitlesWith: options.map(label),
                ),
            ],
          ),
      ],
    );
  }
}
