import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';

/// Coins (Pack 03 `student.coins`): the balance and level on the dark block,
/// the streak, the Earn and History tabs, then this week's leaderboard.
/// Every figure comes from `/v1/me/coins` and `/v1/me/leaderboard`; when a
/// part is missing it is left out, never filled with a guessed number.
class CoinsScreen extends StatefulWidget {
  const CoinsScreen({super.key});

  @override
  State<CoinsScreen> createState() => _CoinsScreenState();
}

class _CoinsData {
  const _CoinsData({required this.coins, required this.board});

  final (CoinSummary?, Failure?) coins;
  final (Leaderboard?, Failure?) board;

  bool get anyAvailable => coins.$1 != null || board.$1 != null;

  Failure? get firstFailure => coins.$2 ?? board.$2;
}

class _CoinsScreenState extends State<CoinsScreen> {
  int _tab = 0;
  late Future<_CoinsData> _future = _load().observed();

  Future<_CoinsData> _load() async {
    final api = getIt<StudentApi>();
    final values = await Future.wait([
      api.tryGetJsonResult('/v1/me/coins'),
      api.tryGetJsonResult('/v1/me/leaderboard'),
    ]);
    final (coinJson, coinFailure) = values[0];
    final (boardJson, boardFailure) = values[1];
    return _CoinsData(
      coins: (
        coinJson == null ? null : CoinSummary.fromJson(coinJson),
        coinFailure,
      ),
      board: (
        boardJson == null ? null : Leaderboard.fromJson(boardJson),
        boardFailure,
      ),
    );
  }

  void _reload() => setState(() => _future = _load().observed());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Coins', 'कॉइन'))),
      body: FutureBuilder<_CoinsData>(
        future: _future,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final (String state, Widget shown) = switch (snapshot) {
            _ when snapshot.connectionState == ConnectionState.waiting => (
              'loading',
              const SkeletonList(count: 3),
            ),
            _
                when data != null &&
                    data.firstFailure != null &&
                    !data.anyAvailable =>
              (
                'failure',
                StudentErrorState(
                  failure: data.firstFailure ?? const UnknownFailure(),
                  onRetry: _reload,
                ),
              ),
            _ when data != null && data.anyAvailable => (
              'coins',
              _content(context, data),
            ),
            _ => (
              'empty',
              StudentEmptyState(
                icon: Icons.stars_outlined,
                title: tr(context, 'No coins yet.', 'अभी कोई कॉइन नहीं।'),
                message: tr(
                  context,
                  'Answer the quiz of the day or come to class to start '
                      'earning.',
                  'कॉइन कमाने के लिए आज की क्विज़ का जवाब दें या क्लास में आएँ।',
                ),
                action: OutlinedButton(
                  style: StudentButtonStyles.outline(
                    context,
                    size: StudentButtonSize.md,
                    expand: false,
                  ),
                  onPressed: _reload,
                  child: Text(tr(context, 'Check again', 'फिर देखें')),
                ),
              ),
            ),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(BuildContext context, _CoinsData data) {
    final coins = data.coins.$1;
    final board = data.board.$1;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _CoinsHero(
          coins: coins,
          tab: _tab,
          onTab: (value) {
            setState(() => _tab = value);
          },
        ),
        Padding(
          padding: const EdgeInsets.all(StudentPageBody.side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_tab == 0) _earnTab(context) else _historyTab(context, coins),
              if (board != null && board.rows.isNotEmpty) ...[
                const SizedBox(height: StudentPageBody.gap),
                _LeaderboardSection(board: board),
              ],
              const SizedBox(height: StudentPageBody.gap),
              StudentNote(
                tr(
                  context,
                  'Coins are points, not money. They cannot be cashed, sent '
                      'or used for fees. Cash rewards are separate: ₹1,000 for '
                      'placement proof and ₹1,000 per referral.',
                  'कॉइन अंक हैं, पैसा नहीं। इन्हें नकद नहीं किया जा सकता, '
                      'भेजा नहीं जा सकता या फीस में इस्तेमाल नहीं किया जा सकता। '
                      'कैश इनाम अलग हैं: प्लेसमेंट प्रमाण पर ₹1,000 और हर रेफ़रल '
                      'पर ₹1,000।',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _earnTab(BuildContext context) {
    final ways = <(IconData, String, String)>[
      (
        Icons.quiz_outlined,
        tr(context, 'Quiz of the day', 'आज की क्विज़'),
        tr(context, 'Every day', 'हर दिन'),
      ),
      (
        Icons.event_available_outlined,
        tr(context, 'Full week in class', 'हफ़्ते भर क्लास'),
        tr(
          context,
          'No absent day Monday to Saturday',
          'सोमवार से शनिवार कोई अनुपस्थित दिन नहीं',
        ),
      ),
      (
        Icons.workspace_premium_outlined,
        tr(context, 'Best answer in Community', 'समुदाय में सबसे अच्छा जवाब'),
        tr(
          context,
          'Chosen by the poster or a moderator',
          'पोस्ट करने वाले या मॉडरेटर द्वारा चुना गया',
        ),
      ),
      (
        Icons.trending_up_rounded,
        tr(
          context,
          'Beat your mock quiz best',
          'अपना मॉक क्विज़ रिकॉर्ड तोड़ें',
        ),
        tr(context, 'Any role', 'कोई भी रोल'),
      ),
      (
        Icons.card_giftcard_rounded,
        tr(context, 'Friend joins with your code', 'दोस्त आपके कोड से जुड़े'),
        tr(context, 'On top of your ₹1,000 cash', 'आपके ₹1,000 कैश के ऊपर'),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr(context, 'How to earn', 'कैसे कमाएँ')),
        const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        StudentCard(
          padding: const EdgeInsets.all(RvmSpacing.sm),
          child: Column(
            children: [
              for (final (i, (icon, title, detail)) in ways.indexed)
                StudentModuleTile(
                  icon: icon,
                  title: title,
                  detail: detail,
                  showDivider: i < ways.length - 1,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _historyTab(BuildContext context, CoinSummary? coins) {
    final ledger = coins?.ledger ?? const <CoinLedgerEntry>[];
    if (ledger.isEmpty) {
      return StudentSectionEmpty(
        icon: Icons.history_rounded,
        message: tr(
          context,
          'No coin history yet.',
          'अभी कॉइन का इतिहास नहीं।',
        ),
      );
    }
    final dates = [
      for (final entry in ledger)
        entry.createdAt == null ? '' : _dayMonth(context, entry.createdAt!),
    ];
    return StudentListCard(
      children: [
        for (final (i, entry) in ledger.indexed)
          StudentListRow(
            title: _reason(context, entry.reason),
            lines: [if (dates[i].isNotEmpty) dates[i]],
            pill: StudentPill(label: '+${entry.points}'),
            showDivider: i < ledger.length - 1,
            fitTitlesWith: [for (final e in ledger) _reason(context, e.reason)],
            fitLinesWith: dates,
          ),
      ],
    );
  }

  static String _reason(BuildContext context, String reason) =>
      switch (reason) {
        'daily_quiz' => tr(context, 'Quiz of the day', 'आज की क्विज़'),
        'mock_quiz' => tr(context, 'Mock quiz', 'मॉक क्विज़'),
        'attendance' => tr(context, 'Full week in class', 'हफ़्ते भर क्लास'),
        'best_answer' => tr(context, 'Best answer', 'सबसे अच्छा जवाब'),
        'referral' => tr(context, 'Referral', 'रेफ़रल'),
        _ => reason,
      };

  static String _dayMonth(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    try {
      return DateFormat('d MMM', locale).format(date);
    } catch (_) {
      return DateFormat('d MMM').format(date);
    }
  }
}

/// The dark block: the balance, the level, the streak and the Earn/History
/// switch.
class _CoinsHero extends StatelessWidget {
  const _CoinsHero({
    required this.coins,
    required this.tab,
    required this.onTab,
  });

  final CoinSummary? coins;
  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final streak = coins?.streak;
    final level = coins?.levelName ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        StudentPageBody.side,
        RvmSpacing.md,
        StudentPageBody.side,
        RvmSpacing.md,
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
              Text(
                tr(context, 'My coins', 'मेरे कॉइन'),
                style: text.bodySmall?.copyWith(color: palette.shellMuted),
              ),
              const SizedBox(height: 2),
              HeadlineText(
                coins == null ? '—' : '${coins!.balance}',
                style: text.headlineMedium?.copyWith(color: palette.onShell),
              ),
              if (coins != null) ...[
                const SizedBox(height: RvmSpacing.xs),
                Text(
                  level.isEmpty
                      ? tr(
                          context,
                          'Level ${coins!.level}',
                          'स्तर ${coins!.level}',
                        )
                      : tr(
                          context,
                          'Level ${coins!.level} · $level',
                          'स्तर ${coins!.level} · $level',
                        ),
                  style: text.bodySmall?.copyWith(color: palette.shellMuted),
                ),
                if (coins!.nextLevelPoints != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    tr(
                      context,
                      'Next level: ${coins!.nextLevelPoints} coins',
                      'अगला स्तर: ${coins!.nextLevelPoints} कॉइन',
                    ),
                    style: text.bodySmall?.copyWith(color: palette.shellMuted),
                  ),
                ],
                if (streak != null && streak.days > 0) ...[
                  const SizedBox(height: RvmSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: StudentSizes.iconMd,
                        color: palette.onShell,
                      ),
                      const SizedBox(width: RvmSpacing.xs),
                      Expanded(
                        child: Text(
                          tr(
                            context,
                            '${streak.days}-day streak',
                            '${streak.days} दिन लगातार',
                          ),
                          style: text.bodySmall?.copyWith(
                            color: palette.onShell,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: RvmSpacing.md),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: palette.shellSurface,
                  borderRadius: BorderRadius.circular(StudentRadii.full),
                ),
                child: Row(
                  children: [
                    for (final (i, label) in const [
                      ('Earn', 'कमाएँ'),
                      ('History', 'इतिहास'),
                    ].indexed)
                      Expanded(
                        child: Semantics(
                          selected: i == tab,
                          button: true,
                          child: GestureDetector(
                            onTap: () => onTab(i),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: i == tab ? palette.onShell : null,
                                borderRadius: BorderRadius.circular(
                                  StudentRadii.full,
                                ),
                              ),
                              child: Text(
                                tr(context, label.$1, label.$2),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall?.copyWith(
                                  color: i == tab
                                      ? palette.shell
                                      : palette.shellMuted,
                                  fontWeight: i == tab
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "This week · batch" and the top rows. The student's own row is marked
/// when the server says it is theirs.
class _LeaderboardSection extends StatelessWidget {
  const _LeaderboardSection({required this.board});

  final Leaderboard board;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final batch = board.batch?.name;
    final me = board.me;
    final showOwn = me != null && !board.rows.any((row) => row.isMe);
    final titles = [for (final row in board.rows) row.name];
    final lines = [
      for (final row in board.rows)
        tr(context, '${row.points} coins', '${row.points} कॉइन'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr(context, 'This week', 'इस हफ़्ते'),
                style: text.titleLarge,
              ),
            ),
            if (batch != null && batch.isNotEmpty)
              Text(batch, style: text.labelSmall?.copyWith(color: palette.fg2)),
          ],
        ),
        const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        StudentListCard(
          children: [
            for (final (i, row) in board.rows.indexed)
              StudentListRow(
                title: row.isMe
                    ? tr(
                        context,
                        '${row.rank} · ${row.name} (you)',
                        '${row.rank} · ${row.name} (आप)',
                      )
                    : '${row.rank} · ${row.name}',
                lines: [lines[i]],
                pill: row.isMe
                    ? StudentPill(label: tr(context, 'You', 'आप'))
                    : null,
                showDivider: i < board.rows.length - 1 || showOwn,
                fitTitlesWith: titles,
                fitLinesWith: lines,
              ),
            if (me != null && showOwn)
              StudentListRow(
                title: tr(
                  context,
                  '${me.rank} · Your rank',
                  '${me.rank} · आपकी रैंक',
                ),
                lines: [
                  tr(context, '${me.points} coins', '${me.points} कॉइन'),
                ],
                pill: StudentPill(label: tr(context, 'You', 'आप')),
                showDivider: false,
              ),
          ],
        ),
      ],
    );
  }
}
