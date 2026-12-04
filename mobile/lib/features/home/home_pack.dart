import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/format/display_format.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_list.dart';
import '../modules/video_player_screen.dart';
import 'home_parts.dart';

/// The data Home needs beyond today's class and attendance, each read from
/// its own route and kept even when another part cannot be read.
class HomeExtras {
  const HomeExtras({
    this.fees,
    this.scores,
    this.quiz,
    this.communityPost,
    this.communityGroup,
    this.communityGroupName,
    this.referral,
    this.coins,
    this.videos,
    this.continueWatching,
    this.feedback,
    this.failures = const [],
  });

  final Map<String, dynamic>? fees;
  final Map<String, dynamic>? scores;
  final Map<String, dynamic>? quiz;
  final Map<String, dynamic>? communityPost;
  final String? communityGroup;
  final String? communityGroupName;
  final Map<String, dynamic>? referral;
  final Map<String, dynamic>? coins;

  /// `GET /v1/me/videos` and `GET /v1/me/videos/continue`: the recorded
  /// videos, null while videos are not open.
  final Map<String, dynamic>? videos;
  final Map<String, dynamic>? continueWatching;

  /// `GET /v1/me/feedback` (contract 0.47.0), null while it is switched off.
  final Map<String, dynamic>? feedback;
  final List<Object> failures;

  bool get anyAvailable =>
      fees != null ||
      scores != null ||
      quiz != null ||
      communityPost != null ||
      coins != null;

  int? get testScore {
    final value = scores?['overall_pct'];
    return value is num ? value.round() : null;
  }

  /// The coin balance the server sends, or null when it did not.
  int? get coinBalance {
    final value = coins?['balance'];
    return value is num ? value.toInt() : null;
  }

  /// The streak's days from `/v1/me/coins`, or null when it did not send it.
  int? get streakDays {
    final value = asMap(coins?['streak'])['days'];
    return value is num ? value.toInt() : null;
  }

  int get totalDue => (fees?['due_paise'] as num?)?.toInt() ?? 0;

  int get paid => (fees?['paid_paise'] as num?)?.toInt() ?? 0;

  int get total => (fees?['total_paise'] as num?)?.toInt() ?? 0;

  bool get onHold => asMap(fees?['fee_hold'])['on_hold'] == true;

  /// The first instalment still to pay, as the plan orders them.
  Map<String, dynamic>? get nextInstalment {
    final plan = (fees?['plan'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    for (final row in plan) {
      final balance = (row['balance_due_paise'] as num?)?.toInt() ?? 0;
      if (balance > 0) return row;
    }
    return null;
  }
}

/// Reads the parts Home shows under its summary block. A part that cannot
/// be read is null and the rest still show.
Future<HomeExtras> loadHomeExtras(StudentApi api) async {
  final failures = <Object>[];
  Future<Map<String, dynamic>?> read(String path) async {
    final (data, failure) = await api.tryGetJsonResult(path);
    if (failure != null) failures.add(failure);
    return data;
  }

  // Videos and feedback are read alongside the rest, not after it.
  final videos = read('/v1/me/videos');
  final continueWatching = read('/v1/me/videos/continue');
  final feedback = read('/v1/me/feedback');
  final fees = await read('/v1/me/fees');
  final scores = await read('/v1/me/test-scores');
  final quiz = await read('/v1/quizzes/daily');
  final referral = await read('/v1/me/referral');
  final coins = await read('/v1/me/coins');
  String? groupId;
  String? groupName;
  Map<String, dynamic>? post;
  final groups = await read('/v1/community/groups');
  final rows = (groups?['groups'] as List<dynamic>? ?? const [])
      .whereType<Map<String, dynamic>>()
      .toList();
  if (rows.isNotEmpty) {
    final group = rows.firstWhere(
      (row) => '${row['kind'] ?? ''}' == 'course',
      orElse: () => rows.first,
    );
    groupId = '${group['id'] ?? ''}';
    groupName = '${group['name'] ?? ''}';
    if (groupId.isNotEmpty) {
      final feed = await read('/v1/community/groups/$groupId/posts');
      final posts = (feed?['posts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      if (posts.isNotEmpty) post = posts.first;
    }
  }
  return HomeExtras(
    fees: fees,
    scores: scores,
    quiz: quiz,
    communityPost: post,
    communityGroup: groupId,
    communityGroupName: groupName,
    referral: referral,
    coins: coins,
    videos: await videos,
    continueWatching: await continueWatching,
    feedback: await feedback,
    failures: failures,
  );
}

/// The recorded videos on Home: the ones started and not finished first
/// (Continue watching), else the first of the library (Your videos), at
/// most three, with See all to the Videos list. Nothing shows while there
/// are none (Learn says why).
class HomeVideosCard extends StatelessWidget {
  const HomeVideosCard({
    super.key,
    required this.extras,
    this.onPlayed,
  });

  final HomeExtras extras;

  /// Called when a video that was opened from here is closed.
  final VoidCallback? onPlayed;

  /// How many videos Home lists.
  static const shown = 3;

  static List<Map<String, dynamic>> _list(Map<String, dynamic>? json) =>
      (json?['videos'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

  @override
  Widget build(BuildContext context) {
    final started = _list(extras.continueWatching);
    final library = _list(extras.videos);
    final resuming = started.isNotEmpty;
    final videos = (resuming ? started : library).take(shown).toList();
    if (videos.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    String minutes(Object? seconds) => seconds is num && seconds > 0
        ? '${(seconds / 60).ceil()} ${tr(context, 'min', 'मिनट')}'
        : '';
    String line(Map<String, dynamic> video) {
      final at = video['last_position_s'];
      final locked = video['locked_reason'] != null;
      return [
        if ('${video['module_name'] ?? ''}'.isNotEmpty) '${video['module_name']}',
        if (at is num && at > 0)
          tr(
            context,
            'Stopped at ${minutes(at)}',
            '${minutes(at)} पर रुके',
          )
        else if (minutes(video['duration_s']).isNotEmpty)
          minutes(video['duration_s']),
        if (locked) tr(context, 'Locked', 'बंद'),
      ].join(' · ');
    }

    final titles = [for (final video in videos) '${video['title'] ?? ''}'];
    final lines = [for (final video in videos) line(video)];
    return Column(
      key: const ValueKey('home-videos-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // See all goes under the title on a narrow phone or at large text.
        HomeEndOrBelow(
          main: Row(
            children: [
              Icon(
                Icons.play_circle_outline_rounded,
                size: StudentSizes.iconMd,
                color: palette.fg1,
              ),
              const SizedBox(width: RvmSpacing.xs),
              Expanded(
                child: WholeWordsText(
                  resuming
                      ? tr(context, 'Continue watching', 'देखना जारी रखें')
                      : tr(context, 'Your videos', 'आपके वीडियो'),
                  style: text.titleSmall,
                ),
              ),
            ],
          ),
          end: TextButton(
            key: const ValueKey('home-videos-all'),
            onPressed: () => context.push(Routes.learning),
            child: Text(tr(context, 'See all', 'सभी देखें')),
          ),
        ),
        const SizedBox(height: RvmSpacing.xs),
        StudentListCard(
          children: [
            for (final (i, video) in videos.indexed)
              StudentListRow(
                key: ValueKey('home-video-${video['id']}'),
                title: titles[i],
                lines: [lines[i]],
                onTap: () async {
                  if (!await confirmCountedPlay(context, video)) return;
                  if (!context.mounted) return;
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => VideoPlaybackScreen(video: video),
                    ),
                  );
                  onPlayed?.call();
                },
                showDivider: i < videos.length - 1,
                fitTitlesWith: titles,
                fitLinesWith: lines,
              ),
          ],
        ),
      ],
    );
  }
}

/// The "Next fee" card (Pack 03): the amount, when it is due, all that is
/// left, and Pay. Nothing shows when the fee is fully paid.
class HomeFeeCard extends StatelessWidget {
  const HomeFeeCard({super.key, required this.extras, this.fade = true});

  final HomeExtras extras;
  final bool fade;

  @override
  Widget build(BuildContext context) {
    final next = extras.nextInstalment;
    if (extras.totalDue <= 0 && !extras.onHold) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final amount = next == null
        ? extras.totalDue
        : (next['balance_due_paise'] as num?)?.toInt() ?? 0;
    final dueDate = next?['due_date']?.toString();
    void pay() => context.push(Routes.fees);
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StudentPill(
                label: extras.onHold
                    ? tr(context, 'Fee hold', 'फीस होल्ड')
                    : tr(context, 'Next fee', 'अगली फीस'),
                tone: extras.onHold
                    ? StudentPillTone.bad
                    : StudentPillTone.neutral,
              ),
              const Spacer(),
              if (dueDate != null && dueDate.isNotEmpty)
                Text(
                  tr(
                    context,
                    'Due ${_dateLabel(context, dueDate)}',
                    'देय ${_dateLabel(context, dueDate)}',
                  ),
                  style: text.bodySmall?.copyWith(color: palette.fg2),
                ),
            ],
          ),
          const SizedBox(height: RvmSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: HeadlineText(
                  MoneyText.fromPaise(amount),
                  style: text.headlineMedium,
                ),
              ),
              if (fade)
                StudentFadeButton(
                  onPressed: pay,
                  size: StudentButtonSize.md,
                  expand: false,
                  icon: Icons.currency_rupee_rounded,
                  child: Text(tr(context, 'Pay', 'भुगतान')),
                )
              else
                FilledButton.icon(
                  style: StudentButtonStyles.dark(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  onPressed: pay,
                  icon: const Icon(Icons.currency_rupee_rounded),
                  label: Text(tr(context, 'Pay', 'भुगतान')),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            tr(
              context,
              '${MoneyText.fromPaise(extras.totalDue)} left in all',
              'कुल ${MoneyText.fromPaise(extras.totalDue)} बाकी',
            ),
            style: text.bodySmall?.copyWith(color: palette.fg2),
          ),
        ],
      ),
    );
  }
}

/// The "Quiz of the day" card (Pack 03): the day's question and Answer now.
class HomeQuizCard extends StatelessWidget {
  const HomeQuizCard({super.key, required this.quiz});

  final Map<String, dynamic>? quiz;

  @override
  Widget build(BuildContext context) {
    final data = quiz;
    if (data == null || data['available'] != true) {
      return const SizedBox.shrink();
    }
    final answered = data['answered'] == true;
    final prompt = (data['questions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .firstOrNull;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_fire_department_outlined,
                size: StudentSizes.iconMd,
                color: palette.fg1,
              ),
              const SizedBox(width: RvmSpacing.xs),
              Expanded(
                child: Text(
                  tr(context, 'Quiz of the day', 'आज की क्विज़'),
                  style: text.titleSmall,
                ),
              ),
              if (answered)
                Text(
                  '${data['score'] ?? 0}/${data['max_score'] ?? 0}',
                  style: text.labelSmall,
                ),
            ],
          ),
          if (prompt != null && !answered) ...[
            const SizedBox(height: RvmSpacing.sm),
            Text('${prompt['prompt'] ?? ''}', style: text.bodyLarge),
          ],
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          if (!answered)
            FilledButton(
              style: StudentButtonStyles.dark(
                context,
                size: StudentButtonSize.lg,
              ),
              onPressed: () => context.push(Routes.dailyQuiz),
              child: Text(tr(context, 'Answer now', 'अभी जवाब दें')),
            )
          else
            OutlinedButton(
              style: StudentButtonStyles.outline(
                context,
                size: StudentButtonSize.md,
              ),
              onPressed: () => context.push(Routes.learning),
              child: Text(tr(context, 'Open full quiz', 'पूरी क्विज़ खोलें')),
            ),
        ],
      ),
    );
  }
}

/// The eight shortcut tiles of Pack 03. Each tile opens its screen.
class HomeTileGrid extends StatelessWidget {
  const HomeTileGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <({IconData icon, String label, String route})>[
      (
        icon: Icons.calendar_month_outlined,
        label: tr(context, 'Timetable', 'समय-सारिणी'),
        route: Routes.timetable,
      ),
      (
        icon: Icons.receipt_long_rounded,
        label: tr(context, 'Fees', 'फीस'),
        route: Routes.fees,
      ),
      (
        icon: Icons.videocam_outlined,
        label: tr(context, 'Videos', 'वीडियो'),
        route: Routes.learning,
      ),
      (
        icon: Icons.article_outlined,
        label: tr(context, 'Interview prep', 'इंटरव्यू तैयारी'),
        route: Routes.interviewPrep,
      ),
      (
        icon: Icons.help_outline_rounded,
        label: tr(context, 'Complaints', 'शिकायतें'),
        route: Routes.complaints,
      ),
      (
        icon: Icons.card_giftcard_rounded,
        label: tr(context, 'Refer, earn ₹1,000', 'रेफ़र करें, ₹1,000 कमाएँ'),
        route: Routes.referral,
      ),
      (
        icon: Icons.stars_outlined,
        label: tr(context, 'Coins', 'कॉइन'),
        route: Routes.coins,
      ),
      (
        icon: Icons.campaign_outlined,
        label: tr(context, 'Notices', 'सूचनाएँ'),
        route: Routes.announcements,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 4;
        const gap = RvmSpacing.sm;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _HomeTile(
                  icon: item.icon,
                  label: item.label,
                  onTap: () => context.push(item.route),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(StudentRadii.card);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(StudentRadii.lg),
              ),
              child: Icon(icon, color: palette.fg1, size: StudentSizes.iconLg),
            ),
            const SizedBox(height: RvmSpacing.xs + 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// "From your community": the newest post of the student's course group,
/// with its author, body, likes and comments. The report control is not
/// drawn here: a report needs the post screen's confirm step.
class HomeCommunityCard extends StatelessWidget {
  const HomeCommunityCard({
    super.key,
    required this.post,
    required this.groupName,
  });

  final Map<String, dynamic>? post;
  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final data = post;
    if (data == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final author = '${data['author'] ?? ''}';
    final initials = _initials(author);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr(context, 'From your community', 'आपके समुदाय से'),
                style: text.titleLarge,
              ),
            ),
            if (groupName != null)
              Text(
                groupName!,
                style: text.labelSmall?.copyWith(color: palette.fg2),
              ),
          ],
        ),
        const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        StudentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: palette.secondary,
                    child: Text(
                      initials,
                      style: text.labelSmall?.copyWith(
                        color: palette.onSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: RvmSpacing.sm),
                  Expanded(child: Text(author, style: text.titleSmall)),
                ],
              ),
              const SizedBox(height: RvmSpacing.sm),
              Text('${data['body'] ?? ''}', style: text.bodyLarge),
              if (asStringOrNull(asMap(data['media'])['url']) != null) ...[
                const SizedBox(height: RvmSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(StudentRadii.md),
                  child: Image.network(
                    asStringOrNull(asMap(data['media'])['url'])!,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => Container(
                      height: 100,
                      alignment: Alignment.center,
                      color: palette.surface2,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: palette.fg2,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
              Row(
                children: [
                  Icon(
                    Icons.thumb_up_outlined,
                    size: StudentSizes.iconMd,
                    color: palette.fg2,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${data['reaction_count'] ?? 0}',
                    style: text.bodySmall?.copyWith(color: palette.fg2),
                  ),
                  const SizedBox(width: RvmSpacing.md),
                  Icon(
                    Icons.mode_comment_outlined,
                    size: StudentSizes.iconMd,
                    color: palette.fg2,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${data['comment_count'] ?? 0}',
                    style: text.bodySmall?.copyWith(color: palette.fg2),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _initials(String author) {
    final words = author
        .split(RegExp(r'[\s·]+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    String first(String word) => word.substring(0, 1).toUpperCase();
    if (words.length == 1) return first(words.first);
    return '${first(words[0])}${first(words[1])}';
  }
}

/// The alumnus block (Pack 03): "Got a job? Get ₹1,000 cash back" and the
/// upload door.
class HomeAlumniCta extends StatelessWidget {
  const HomeAlumniCta({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return HomeShellCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr(
              context,
              'Got a job? Get ₹1,000 cash back.',
              'नौकरी मिली? ₹1,000 कैश बैक पाएँ।',
            ),
            style: text.titleLarge?.copyWith(color: palette.onShell),
          ),
          const SizedBox(height: RvmSpacing.xs),
          Text(
            tr(
              context,
              'Upload your offer or joining letter. The placement team checks '
                  'it within 14 days and the money comes to your UPI.',
              'अपना ऑफर या जॉइनिंग लेटर अपलोड करें। प्लेसमेंट टीम 14 दिनों में '
                  'जाँच करती है और पैसा आपके UPI पर आता है।',
            ),
            style: text.bodySmall?.copyWith(color: palette.shellMuted),
          ),
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          StudentFadeButton(
            onPressed: () => context.push(Routes.placement, extra: true),
            size: StudentButtonSize.md,
            icon: Icons.upload_rounded,
            child: Text(
              tr(
                context,
                'Upload placement proof',
                'प्लेसमेंट प्रमाण अपलोड करें',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The "Your friends can learn here too" card of the alumnus Home: the
/// student's referral code and a share action.
class HomeReferralCard extends StatelessWidget {
  const HomeReferralCard({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr(
              context,
              'Your friends can learn here too',
              'आपके दोस्त भी यहाँ सीख सकते हैं',
            ),
            style: text.titleSmall,
          ),
          const SizedBox(height: RvmSpacing.xs),
          Text(
            tr(
              context,
              'Each friend who joins with your code gets ₹1,000 off. You get '
                  '₹1,000 cash once his full fee is paid.',
              'आपके कोड से जुड़ने वाले हर दोस्त को ₹1,000 की छूट। उसकी पूरी फीस '
                  'मिलने पर आपको ₹1,000 नकद।',
            ),
            style: text.bodySmall?.copyWith(color: palette.fg2),
          ),
          const SizedBox(height: RvmSpacing.sm),
          FilledButton.icon(
            style: StudentButtonStyles.dark(
              context,
              size: StudentButtonSize.md,
            ),
            onPressed: () => context.push(Routes.referral),
            icon: const Icon(Icons.chat_rounded),
            label: Text(tr(context, 'Share my code', 'मेरा कोड साझा करें')),
          ),
        ],
      ),
    );
  }
}

/// The coin balance on the Home shell (Pack 03): a small pill under the
/// greeting, opening Coins. Nothing shows when `/v1/me/coins` did not send
/// a balance.
class HomeCoinsPill extends StatelessWidget {
  const HomeCoinsPill({super.key, required this.extras});

  final HomeExtras extras;

  @override
  Widget build(BuildContext context) {
    final balance = extras.coinBalance;
    if (balance == null) return const SizedBox.shrink();
    final palette = context.palette;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: GestureDetector(
        onTap: () => context.push(Routes.coins),
        child: StudentPill(
          icon: Icons.stars_rounded,
          label: tr(context, '$balance coins', '$balance कॉइन'),
          color: palette.onYellow,
          background: palette.yellow,
        ),
      ),
    );
  }
}

String _dateLabel(BuildContext context, String iso) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final locale = Localizations.localeOf(context).toLanguageTag();
  try {
    return DateFormat.yMMMd(locale).format(parsed);
  } catch (_) {
    return DateFormat.yMMMd().format(parsed);
  }
}
