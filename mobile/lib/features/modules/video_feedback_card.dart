import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/format/display_format.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';

/// "Your feedback" under the player (contract 0.45.0, KP 4 Dec 2026): 1 to 5
/// stars and an optional comment of at most 500 characters, one per video
/// and editable, and RVM's reply with its date. Private to RVM staff: no
/// other student sees it, and the card says so.
///
/// It is built only once the playback has started, so the server already
/// knows I opened the video (`can_give`). A server without feedback yet (or
/// any failed read) shows nothing: the player never depends on it.
class VideoFeedbackCard extends StatefulWidget {
  const VideoFeedbackCard({super.key, required this.videoId});

  final String videoId;

  @override
  State<VideoFeedbackCard> createState() => _VideoFeedbackCardState();
}

class _VideoFeedbackCardState extends State<VideoFeedbackCard> {
  final _comment = TextEditingController();
  MyVideoFeedback? _mine;
  bool _loaded = false;
  bool _editing = false;
  bool _saving = false;
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final (mine, failure) = await getIt<StudentApi>().videoFeedbackResult(
      widget.videoId,
    );
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _mine = failure == null ? mine : null;
      _editing = mine?.feedback == null;
      _fill(mine?.feedback);
    });
  }

  void _fill(VideoFeedback? feedback) {
    _rating = feedback?.rating ?? 0;
    _comment.text = feedback?.comment ?? '';
  }

  Future<void> _save() async {
    if (_rating < 1 || _saving) return;
    setState(() => _saving = true);
    final (mine, failure) = await getIt<StudentApi>().setVideoFeedback(
      widget.videoId,
      rating: _rating,
      comment: _comment.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure != null) {
      final notWatched = failure.code == 'NOT_WATCHED';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notWatched
                ? tr(
                    context,
                    'Watch the video first, then give your feedback.',
                    'पहले वीडियो देखें, फिर अपनी राय दें।',
                  )
                : failureLine(failure, context.l10n),
          ),
        ),
      );
      return;
    }
    setState(() {
      _mine = mine;
      _editing = false;
      _fill(mine?.feedback);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            context,
            'Thank you. Feedback saved.',
            'धन्यवाद। आपकी राय सेव हुई।',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mine = _mine;
    if (!_loaded || mine == null) return const SizedBox.shrink();
    final saved = mine.feedback;
    if (!mine.canGive && saved == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Semantics(
      container: true,
      label: tr(context, 'Your feedback', 'आपकी राय'),
      child: StudentCard(
        child: StudentStack(
          children: [
            Text(
              tr(context, 'Your feedback', 'आपकी राय'),
              style: text.titleSmall?.copyWith(color: palette.fg1),
            ),
            WholeWordsText(
              tr(
                context,
                'Only RVM sees it. Other students do not.',
                'इसे केवल RVM देखता है, दूसरे छात्र नहीं।',
              ),
              style: text.labelSmall?.copyWith(color: palette.fg2),
            ),
            if (_editing) ..._form(context) else ..._saved(context, saved!),
            if (saved?.reply case final reply? when reply.trim().isNotEmpty)
              _Reply(reply: reply, at: saved?.repliedAt),
          ],
        ),
      ),
    );
  }

  List<Widget> _form(BuildContext context) {
    final hasSaved = _mine?.feedback != null;
    return [
      _StarPicker(
        rating: _rating,
        enabled: !_saving,
        onChanged: (value) => setState(() => _rating = value),
      ),
      StudentField(
        label: tr(context, 'Comment (optional)', 'टिप्पणी (वैकल्पिक)'),
        child: TextField(
          key: const ValueKey('video-feedback-comment'),
          controller: _comment,
          enabled: !_saving,
          minLines: 2,
          maxLines: 5,
          maxLength: StudentApi.videoFeedbackCommentMax,
          textInputAction: TextInputAction.newline,
          onChanged: (_) => setState(() {}),
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          if (hasSaved)
            TextButton(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                      _editing = false;
                      _fill(_mine?.feedback);
                    }),
              child: Text(tr(context, 'Cancel', 'रद्द')),
            ),
          FilledButton(
            key: const ValueKey('video-feedback-save'),
            onPressed: _rating < 1 || _saving ? null : _save,
            child: Text(
              _saving
                  ? tr(context, 'Saving…', 'सेव हो रहा है…')
                  : tr(context, 'Save', 'सेव करें'),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _saved(BuildContext context, VideoFeedback saved) {
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final at = saved.updatedAt;
    return [
      _Stars(rating: saved.rating),
      if ((saved.comment ?? '').trim().isNotEmpty)
        WholeWordsText(saved.comment!, style: text.bodyMedium),
      Row(
        children: [
          Expanded(
            child: WholeWordsText(
              at == null
                  ? tr(context, 'Saved', 'सेव हुई')
                  : '${tr(context, 'Saved', 'सेव हुई')} · ${IstTime.date(at, locale)}',
              style: text.labelSmall?.copyWith(color: context.palette.fg2),
            ),
          ),
          TextButton(
            key: const ValueKey('video-feedback-edit'),
            onPressed: () => setState(() => _editing = true),
            child: Text(tr(context, 'Edit', 'बदलें')),
          ),
        ],
      ),
    ];
  }
}

/// Five star buttons, each read out with its number ("3 stars").
class _StarPicker extends StatelessWidget {
  const _StarPicker({
    required this.rating,
    required this.enabled,
    required this.onChanged,
  });

  final int rating;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Wrap(
      children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            key: ValueKey('video-feedback-star-$n'),
            tooltip: n == 1
                ? tr(context, '1 star', '1 स्टार')
                : tr(context, '$n stars', '$n स्टार'),
            isSelected: n <= rating,
            onPressed: enabled ? () => onChanged(n) : null,
            icon: Icon(
              n <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: n <= rating ? palette.accent : palette.fg3,
              size: 32,
            ),
          ),
      ],
    );
  }
}

/// The saved stars, read out once as "4 of 5 stars".
class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: tr(context, '$rating of 5 stars', '5 में से $rating स्टार'),
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var n = 1; n <= 5; n++)
            Icon(
              n <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: n <= rating ? context.palette.accent : context.palette.fg3,
              size: 22,
            ),
        ],
      ),
    ),
  );
}

/// RVM's reply under mine, with its date.
class _Reply extends StatelessWidget {
  const _Reply({required this.reply, this.at});

  final String reply;
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final when = at;
    return Container(
      key: const ValueKey('video-feedback-reply'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.accentTint,
        borderRadius: BorderRadius.circular(StudentRadii.md),
        border: Border.all(color: palette.accentSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WholeWordsText(
            when == null
                ? tr(context, 'Reply from RVM', 'RVM का जवाब')
                : '${tr(context, 'Reply from RVM', 'RVM का जवाब')} · ${IstTime.date(when, locale)}',
            style: text.labelSmall?.copyWith(
              color: palette.fg2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          WholeWordsText(reply, style: text.bodyMedium),
        ],
      ),
    );
  }
}
