import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';

/// One question as the contract sends it: an id, a prompt and its options.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
  });

  final String id;
  final String prompt;
  final List<QuizOption> options;

  static QuizQuestion? fromJson(Object? value) {
    final map = asMap(value);
    final id = '${map['id'] ?? ''}';
    final prompt = '${map['prompt'] ?? ''}';
    if (id.isEmpty || prompt.isEmpty) return null;
    return QuizQuestion(
      id: id,
      prompt: prompt,
      options: [
        for (final option in asList(map['options']))
          if (asMap(option)['key'] != null)
            QuizOption(
              key: '${asMap(option)['key']}',
              text: '${asMap(option)['text'] ?? ''}',
            ),
      ],
    );
  }

  static List<QuizQuestion> listFromJson(Object? value) => [
    for (final row in asList(value))
      if (fromJson(row) != null) fromJson(row)!,
  ];
}

class QuizOption {
  const QuizOption({required this.key, required this.text});
  final String key;
  final String text;
}

/// The quiz of the day (#9 item 11). The server decides whether there is a
/// quiz, whether it is already answered and the score; this screen only sends
/// the chosen option key for each question.
///
/// The rvm-ds@1 template look (#102): the score as the h2 once there is
/// one (before, the line that asks for every answer), then each question's
/// prompt over its answers as radio rows in one card, and Send answers as
/// the screen's one fade, enabled once every question has an answer. No
/// quiz today is the empty state.
class DailyQuizScreen extends StatefulWidget {
  const DailyQuizScreen({super.key, required this.quiz});

  final Map<String, dynamic> quiz;

  @override
  State<DailyQuizScreen> createState() => _DailyQuizScreenState();
}

class _DailyQuizScreenState extends State<DailyQuizScreen> {
  final Map<String, String> _answers = {};
  Map<String, dynamic>? _result;
  bool _busy = false;

  List<QuizQuestion> get _questions =>
      QuizQuestion.listFromJson(widget.quiz['questions']);

  Future<void> _submit() async {
    if (_busy || _answers.length != _questions.length) return;
    setState(() => _busy = true);
    try {
      final (result, failure) = await getIt<StudentApi>().tryPostJson(
        '/v1/quizzes/daily/submit',
        {'answers': _answers},
      );
      if (!mounted) return;
      if (failure != null) {
        showFailureSnackBar(context, failure);
        return;
      }
      setState(() => _result = result ?? const <String, dynamic>{});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = widget.quiz['available'] == true;
    final answered = widget.quiz['answered'] == true;
    final result = _result;
    final correct = asMap(result?['answers'] ?? widget.quiz);
    final questions = _questions;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Quiz of the day', 'आज की क्विज़')),
      ),
      body: !available
          ? StudentEmptyState(
              icon: Icons.quiz_outlined,
              title: tr(
                context,
                'There is no quiz today.',
                'आज कोई क्विज़ नहीं है।',
              ),
            )
          : StudentPageBody(
              children: [
                if (answered || result != null)
                  StudentHeading(
                    '${tr(context, 'Score', 'स्कोर')}: '
                    '${result?['score'] ?? widget.quiz['score'] ?? 0}/'
                    '${result?['max_score'] ?? widget.quiz['max_score'] ?? 0}',
                  )
                else
                  StudentParagraph(
                    tr(
                      context,
                      'Answer every question, then send.',
                      'सभी सवालों के जवाब दें, फिर भेजें।',
                    ),
                    color: context.palette.fg1,
                  ),
                for (final question in questions)
                  QuizQuestionPart(
                    question: question,
                    selected: _answers[question.id],
                    correctKey: result == null
                        ? null
                        : '${correct[question.id] ?? ''}',
                    onChanged: result != null
                        ? null
                        : (key) => setState(() => _answers[question.id] = key),
                  ),
                if (result == null && !answered)
                  // The quiz's one main action.
                  StudentFadeButton(
                    onPressed: _answers.length != questions.length
                        ? null
                        : _submit,
                    busy: _busy,
                    child: Text(tr(context, 'Send answers', 'जवाब भेजें')),
                  )
                else if (result?['late'] == true)
                  StudentNote(
                    tr(
                      context,
                      'Sent after the time was over; it was not scored.',
                      'समय खत्म होने के बाद भेजा गया; स्कोर नहीं हुआ।',
                    ),
                  ),
              ],
            ),
    );
  }
}

/// A timed mock interview quiz (#9 item 12). The server sets the deadline and
/// keeps the time; the app sends its answers at the deadline even if the
/// student has not pressed Send.
///
/// The rvm-ds@1 template look (#102): grey blocks while the attempt
/// starts (a refused start is the error state, with Try again); then the
/// time left in the h2's place, counting down each second in figures that
/// keep their width, and once sent the score there instead; each question
/// as a prompt over radio rows; Send answers as the screen's one fade.
class MockQuizScreen extends StatefulWidget {
  const MockQuizScreen({super.key, required this.role});

  final Map<String, dynamic> role;

  @override
  State<MockQuizScreen> createState() => _MockQuizScreenState();
}

class _MockQuizScreenState extends State<MockQuizScreen> {
  final Map<String, String> _answers = {};
  Map<String, dynamic>? _started;
  Map<String, dynamic>? _result;
  Failure? _startFailure;
  Timer? _clock;
  Duration _left = Duration.zero;
  bool _busy = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _startFailure = null;
    });
    try {
      final (started, failure) = await getIt<StudentApi>().tryPostJson(
        '/v1/quizzes/mock/attempts',
        {'role_id': widget.role['id']},
      );
      if (!mounted) return;
      if (failure != null) {
        // The page says why, with Try again (it was a snack bar over a
        // spinner that never ended).
        setState(() => _startFailure = failure);
        return;
      }
      final data = started ?? const <String, dynamic>{};
      setState(() {
        _started = data;
        _left = _deadlineLeft(data['deadline_at']);
      });
      _clock?.cancel();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _submitted) return;
        final left = _deadlineLeft(_started?['deadline_at']);
        setState(() => _left = left);
        if (left == Duration.zero) unawaited(_submit(automatic: true));
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Duration _deadlineLeft(Object? raw) {
    final deadline = DateTime.tryParse('$raw');
    if (deadline == null) return Duration.zero;
    final left = deadline.difference(DateTime.now().toUtc());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> _submit({bool automatic = false}) async {
    final started = _started;
    if (_busy || _submitted || started == null) return;
    _submitted = true;
    _clock?.cancel();
    setState(() => _busy = true);
    try {
      final (result, failure) = await getIt<StudentApi>().tryPostJson(
        '/v1/quizzes/attempts/${started['attempt_id']}/submit',
        {'answers': _answers},
      );
      if (!mounted) return;
      if (failure != null) {
        _submitted = false;
        showFailureSnackBar(context, failure);
        return;
      }
      setState(() => _result = result ?? const <String, dynamic>{});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final started = _started;
    final startFailure = _startFailure;
    final (String state, Widget shown) = switch (started) {
      _ when startFailure != null => (
        'failure',
        StudentErrorState(failure: startFailure, onRetry: _start),
      ),
      null => ('loading', const SkeletonList(count: 3)),
      final started => ('quiz', _content(started)),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.role['name'] ?? tr(context, 'Mock interview', 'मॉक इंटरव्यू')}',
        ),
      ),
      body: StudentReveal(stateKey: state, child: shown),
    );
  }

  Widget _content(Map<String, dynamic> started) {
    final questions = QuizQuestion.listFromJson(started['questions']);
    final result = _result;
    final correct = asMap(result?['answers']);
    final text = Theme.of(context).textTheme;
    return StudentPageBody(
      children: [
        if (result == null)
          // The time left, in the h2's place; its figures keep one width,
          // so the line does not shift as they change.
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.timer_outlined,
                  color: context.palette.fg1,
                  size: StudentSizes.iconLg,
                ),
              ),
              const SizedBox(width: RvmSpacing.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: HeadlineText(
                    '${tr(context, 'Time left', 'बचा समय')}: ${_clockText(_left)}',
                    style: text.headlineSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          StudentHeading(
            '${tr(context, 'Score', 'स्कोर')}: ${result['score'] ?? 0}/${result['max_score'] ?? 0}',
          ),
        for (final question in questions)
          QuizQuestionPart(
            question: question,
            selected: _answers[question.id],
            correctKey: result == null ? null : '${correct[question.id] ?? ''}',
            onChanged: result != null
                ? null
                : (key) => setState(() => _answers[question.id] = key),
          ),
        if (result == null)
          // The quiz's one main action.
          StudentFadeButton(
            onPressed: () => _submit(),
            busy: _busy,
            child: Text(tr(context, 'Send answers', 'जवाब भेजें')),
          )
        else if (result['late'] == true)
          StudentNote(
            tr(
              context,
              'Sent after the time was over; it was not scored.',
              'समय खत्म होने के बाद भेजा गया; स्कोर नहीं हुआ।',
            ),
          ),
      ],
    );
  }

  String _clockText(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// One question of a quiz (rvm-ds@1 template look, #102): its prompt
/// (`.p.muted`) over its answers as radio rows in one card. [onChanged]
/// null once the answers are sent. With [correctKey] (the answers scored),
/// the right answer is marked with a tick and a wrong choice with a cross
/// in crimson.
class QuizQuestionPart extends StatelessWidget {
  const QuizQuestionPart({
    super.key,
    required this.question,
    required this.selected,
    required this.correctKey,
    required this.onChanged,
  });

  final QuizQuestion question;
  final String? selected;
  final String? correctKey;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final change = onChanged;
    final options = question.options;
    Widget? result(QuizOption option) {
      final key = correctKey;
      if (key == null) return null;
      if (key == option.key) {
        return Icon(Icons.check_circle_rounded, color: palette.fg1);
      }
      if (selected == option.key) {
        return Icon(Icons.cancel_rounded, color: palette.danger);
      }
      return null;
    }

    return StudentStack(
      children: [
        StudentParagraph(question.prompt),
        if (options.isNotEmpty)
          StudentListCard(
            children: [
              for (final (i, option) in options.indexed)
                StudentRadioRow(
                  title: option.text,
                  selected: selected == option.key,
                  onTap: change == null ? null : () => change(option.key),
                  result: result(option),
                  showDivider: i < options.length - 1,
                  fitTitlesWith: options.map((option) => option.text),
                ),
            ],
          ),
      ],
    );
  }
}
