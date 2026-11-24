import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/states.dart';
import '../join/join_screen.dart';
import '../modules/api_list_screen.dart';

/// A visitor quiz (`GET /v1/visitor/quizzes/{id}`): its questions, the
/// student's answers sent for the server to score, and the course the
/// course quiz suggests, with Join this course. Opened from the Visits
/// screen and from Home's "Before you join" (student_app #103, N03).
class VisitorQuizScreen extends StatefulWidget {
  const VisitorQuizScreen({super.key, required this.id, required this.title});
  final String id;
  final String title;
  @override
  State<VisitorQuizScreen> createState() => _VisitorQuizScreenState();
}

class _VisitorQuizScreenState extends State<VisitorQuizScreen> {
  late final Future<(Map<String, dynamic>?, Failure?)> _future =
      getIt<StudentApi>()
          .tryGetJsonResult('/v1/visitor/quizzes/${widget.id}')
          .observed();
  final Map<String, String> _answers = {};
  String? _result;
  Map<String, dynamic>? _suggested;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          if (failure != null) {
            return StudentErrorState(failure: failure);
          }
          if (data == null) {
            // A skeleton, never a spinner on a blank screen (rvm-ds@1).
            return const SkeletonList(count: 3);
          }
          final questions = (data['questions'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          return ListView(
            padding: const EdgeInsets.all(RvmSpacing.lg),
            children: [
              for (final question in questions) ...[
                Text(
                  '${question['prompt'] ?? ''}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                RadioGroup<String>(
                  groupValue: _answers['${question['id']}'],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _answers['${question['id']}'] = value);
                  },
                  child: Column(
                    children: [
                      for (final option
                          in (question['options'] as List<dynamic>? ?? const [])
                              .whereType<Map<String, dynamic>>())
                        RadioListTile<String>(
                          value: '${option['key']}',
                          title: Text('${option['label'] ?? ''}'),
                        ),
                    ],
                  ),
                ),
              ],
              if (_result != null)
                Text('${tr(context, 'Score', 'स्कोर')}: $_result'),
              if (_suggested != null) ...[
                ModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context, 'A course for you', 'आपके लिए एक कोर्स'),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_suggested!['name'] ?? ''} · '
                        '${money((_suggested!['price_paise'] as num?)?.toInt() ?? 0)}',
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () async {
                            await getIt<StudentApi>()
                                .tryPostJson('/v1/visitor/events', {
                                  'kind': 'want_to_join',
                                  'course_id': '${_suggested!['id'] ?? ''}',
                                });
                            if (!context.mounted) return;
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const JoinScreen(),
                              ),
                            );
                          },
                          child: Text(
                            tr(
                              context,
                              'Join this course',
                              'इस कोर्स में जुड़ें',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              // The quiz's one main action.
              StudentFadeButton(
                onPressed: _submit,
                child: Text(tr(context, 'Submit', 'जमा करें')),
              ),
            ],
          );
        },
      ),
    );
  }
}
