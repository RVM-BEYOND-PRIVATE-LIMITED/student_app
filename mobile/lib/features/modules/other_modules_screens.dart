import 'dart:io';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../core/format/server_text.dart';
import '../../core/async/observed_future.dart';
import '../../core/security/secure_screen.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/date_field.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_list.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'api_list_screen.dart';
import '../join/join_screen.dart';
import 'learning_quizzes.dart';
import 'module_dialog.dart';
import 'video_player_screen.dart';
import '../visitor/visitor_actions.dart';
import '../visitor/visitor_quiz_screen.dart';

/// A message box with its send button (a reply on a complaint, a comment
/// on a post): the field with its hint, and the tonal send button at its
/// end, or under it at large text. The hint wraps between words rather
/// than being cut.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.hint,
    required this.onSend,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return StudentEndOrBelow(
      main: TextField(
        controller: controller,
        decoration: InputDecoration(hintText: hint, hintMaxLines: 4),
      ),
      end: IconButton.filledTonal(
        tooltip: tr(context, 'Send', 'भेजें'),
        onPressed: onSend,
        icon: const Icon(Icons.send_rounded),
      ),
    );
  }
}

/// A sheet's grey blocks while its read runs (never a spinner), read out
/// as "Loading".
class _SheetSkeleton extends StatelessWidget {
  const _SheetSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loading,
    liveRegion: true,
    child: const ExcludeSemantics(child: SkeletonCard()),
  );
}

/// The space around a sheet's content: the page's 20 at the sides and
/// below, and the open keyboard's height under it, so the field stays in
/// sight.
EdgeInsets _sheetPadding(BuildContext context) => EdgeInsets.fromLTRB(
  StudentPageBody.side,
  0,
  StudentPageBody.side,
  StudentPageBody.side + MediaQuery.viewInsetsOf(context).bottom,
);

/* ── Complaints (#5) ────────────────────────────────────────────────────── */

/// Complaints in the rvm-ds@1 template look: every complaint as a row in
/// one card (its reference and category, the first two lines of what
/// happened, its state as a pill: resolved on the yellow tint, in progress
/// as the dark pill), a tap opening its thread in a sheet; New, the
/// screen's one fade, held under the list. Grey blocks while the list
/// loads, then the list, the empty state or the error, faded in.
class ComplaintsScreen extends StatefulWidget {
  const ComplaintsScreen({super.key});
  @override
  State<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends State<ComplaintsScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/complaints')
      .observed();

  void _reload() => setState(() {
    _future = getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/complaints')
        .observed();
  });

  Future<void> _raise() async {
    final List<Map<String, dynamic>> categories;
    final reply = await getIt<StudentApi>().tryGetJson(
      '/v1/complaint-categories',
    );
    if (!mounted) return;
    if (reply == null) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    categories = (reply['categories'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .where((row) => '${row['slug'] ?? ''}'.trim().isNotEmpty)
        .toList();
    if (!mounted) return;
    if (categories.isEmpty) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    final description = TextEditingController();
    var category = '${categories.first['slug'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => ModuleDialog(
          title: tr(context, 'Raise a complaint', 'शिकायत दर्ज करें'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Send', 'भेजें'),
          children: [
            StudentField(
              label: tr(context, 'Category', 'श्रेणी'),
              child: DropdownButtonFormField<String>(
                initialValue: category,
                isExpanded: true,
                // A long name at large text wraps and its menu row grows
                // with it, rather than overflow a fixed height.
                itemHeight: null,
                items: [
                  for (final row in categories)
                    if ('${row['slug'] ?? ''}'.isNotEmpty)
                      DropdownMenuItem(
                        value: '${row['slug']}',
                        // Whole words at large text in the narrow dialog.
                        child: WholeWordsText('${row['name'] ?? row['slug']}'),
                      ),
                ],
                onChanged: (value) =>
                    setDialog(() => category = value ?? category),
              ),
            ),
            StudentField(
              label: tr(context, 'What happened?', 'क्या हुआ?'),
              child: TextField(
                controller: description,
                minLines: 3,
                maxLines: 5,
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true || category.isEmpty) return;
    final result = await getIt<StudentApi>().tryPostJson('/v1/me/complaints', {
      'category': category,
      'description': description.text.trim(),
    });
    if (!mounted) return;
    final failure = result.$2;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    _reload();
  }

  Future<void> _open(Map<String, dynamic> complaint) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: StudentTheme.sheetAnimation(context),
      builder: (context) => _ComplaintDetail(id: '${complaint['id']}'),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Complaints', 'शिकायतें')),
        actions: [
          TextButton.icon(
            onPressed: _raise,
            icon: const Icon(Icons.add_rounded),
            label: Text(tr(context, 'New', 'नई')),
          ),
        ],
      ),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          final rows = (data?['complaints'] as List<dynamic>? ?? const [])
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
            _ when rows.isEmpty => (
              'empty',
              StudentEmptyState(
                icon: Icons.support_agent_rounded,
                title: tr(context, 'No complaints.', 'कोई शिकायत नहीं।'),
              ),
            ),
            _ => ('complaints', _content(rows)),
          };
          return StudentReveal(stateKey: state, child: shown);
        },
      ),
    );
  }

  Widget _content(List<Map<String, dynamic>> rows) {
    String title(Map<String, dynamic> row) =>
        '${row['ref'] ?? ''} · ${row['category_name'] ?? ''}';
    final titles = [for (final row in rows) title(row)];
    final descriptions = [
      for (final row in rows) '${row['description'] ?? ''}',
    ];
    return StudentPageBody(
      children: [
        _ComplaintStats(rows: rows),
        StudentListCard(
          children: [
            for (final (i, row) in rows.indexed)
              StudentListRow(
                title: title(row),
                lines: ['${row['description'] ?? ''}'],
                // The first two lines; the sheet shows it whole.
                lineMaxLines: 2,
                pill: '${row['status'] ?? ''}'.isEmpty
                    ? null
                    : StudentStatusPill('${row['status']}'),
                onTap: () => _open(row),
                showDivider: i < rows.length - 1,
                fitTitlesWith: titles,
                fitLinesWith: descriptions,
              ),
          ],
        ),
      ],
    );
  }
}

/// The pack's strip above the complaint list: how many are open, how many
/// closed, and the centre's reply time (24 hours, the contract's rule).
class _ComplaintStats extends StatelessWidget {
  const _ComplaintStats({required this.rows});

  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    final open = rows
        .where(
          (row) => const {'open', 'in_progress'}.contains('${row['status']}'),
        )
        .length;
    final closed = rows
        .where(
          (row) => const {'resolved', 'closed'}.contains('${row['status']}'),
        )
        .length;
    return StudentCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Stat(value: '$open', label: tr(context, 'Open', 'खुली')),
          ),
          Expanded(
            child: _Stat(value: '$closed', label: tr(context, 'Closed', 'बंद')),
          ),
          Expanded(
            child: _Stat(
              value: tr(context, '24 h', '24 घं'),
              label: tr(context, 'Reply time', 'जवाब का समय'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: RvmSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WholeWordsText(value, style: text.headlineSmall),
          const SizedBox(height: 2),
          WholeWordsText(
            label,
            style: text.bodySmall?.copyWith(color: palette.fg2),
          ),
        ],
      ),
    );
  }
}

/// One complaint's thread in a sheet: its reference (h3), what happened,
/// its state as the pill, every message as a card, Reopen (the outline
/// pill) while it can be, and the reply box. Grey blocks while it loads;
/// a failed read says why, with Try again.
class _ComplaintDetail extends StatefulWidget {
  const _ComplaintDetail({required this.id});
  final String id;
  @override
  State<_ComplaintDetail> createState() => _ComplaintDetailState();
}

class _ComplaintDetailState extends State<_ComplaintDetail> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _read();
  final _message = TextEditingController();

  Future<(Map<String, dynamic>?, Failure?)> _read() => getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/complaints/${widget.id}')
      .observed();

  /// Reads the thread again after a failed read.
  void _retry() => setState(() {
    _future = _read();
  });

  Future<void> _send() async {
    final body = _message.text.trim();
    if (body.isEmpty) return;
    final result = await getIt<StudentApi>().tryPostJson(
      '/v1/me/complaints/${widget.id}/messages',
      {'body': body},
    );
    if (!mounted) return;
    final failure = result.$2;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    _message.clear();
    setState(() {
      _future = getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/complaints/${widget.id}')
          .observed();
    });
  }

  Future<void> _reopen() async {
    final result = await getIt<StudentApi>().tryPostJson(
      '/v1/me/complaints/${widget.id}/reopen',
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
          .tryGetJsonResult('/v1/me/complaints/${widget.id}')
          .observed();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _future,
      builder: (context, snapshot) {
        final (data, failure) = snapshot.data ?? (null, null);
        // Grey blocks only while there is no thread to keep: a read after
        // a reply keeps the thread on screen until the new one comes, and
        // Try again shows the blocks, not the old refusal.
        if (data == null &&
            snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: _sheetPadding(context),
            child: const _SheetSkeleton(),
          );
        }
        if (failure != null || data == null) {
          return Padding(
            padding: _sheetPadding(context),
            child: SingleChildScrollView(
              child: StudentSectionError(
                failure: failure ?? const UnknownFailure(),
                onRetry: _retry,
              ),
            ),
          );
        }
        final text = Theme.of(context).textTheme;
        final json = data;
        final complaint = (json['complaint'] as Map<String, dynamic>?) ?? json;
        final messages = (json['messages'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        final status = '${complaint['status'] ?? ''}';
        // Every part built at once (a thread is short), so the reply box
        // is there at any text size, under the thread.
        return Padding(
          padding: _sheetPadding(context),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WholeWordsText(
                  '${complaint['ref'] ?? ''}',
                  style: text.titleLarge,
                ),
                const SizedBox(height: RvmSpacing.sm),
                WholeWordsText(
                  '${complaint['description'] ?? ''}',
                  style: text.bodyLarge,
                ),
                if (status.isNotEmpty) ...[
                  const SizedBox(height: RvmSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StudentStatusPill(status),
                  ),
                ],
                const SizedBox(height: RvmSpacing.md),
                for (final message in messages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                    child: StudentCard(
                      child: WholeWordsText(
                        '${message['body'] ?? message['message'] ?? ''}',
                        style: text.bodyMedium,
                      ),
                    ),
                  ),
                if (complaint['can_reopen'] == true)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RvmSpacing.sm),
                    child: OutlinedButton(
                      onPressed: _reopen,
                      child: WholeWordsText(
                        tr(context, 'Reopen', 'फिर खोलें'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                _Composer(
                  controller: _message,
                  hint: tr(context, 'Write a message', 'संदेश लिखें'),
                  onSend: _send,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ── Community (#5) ─────────────────────────────────────────────────────── */

/// Community in the template look: the groups as rows in one card, each
/// with its icon box, its name and a chevron (rvm-ds@1's list row), and
/// Moderation as the icon action on the app bar.
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key, this.embedded = false});

  /// Draws the forum as a tab body under the shell's app bar.
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    return ApiListScreen(
      title: tr(context, 'Community', 'समुदाय'),
      embedded: embedded,
      path: '/v1/community/groups',
      listKey: 'groups',
      emptyText: tr(context, 'No groups yet.', 'अभी कोई समूह नहीं।'),
      emptyIcon: Icons.forum_outlined,
      actions: [
        IconButton(
          tooltip: tr(context, 'Moderation', 'मॉडरेशन'),
          icon: const Icon(Icons.shield_outlined),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const _ModerationScreen())),
        ),
      ],
      listBuilder: (context, groups) {
        final names = [for (final group in groups) '${group['name'] ?? ''}'];
        return [
          StudentListCard(
            children: [
              for (final (i, group) in groups.indexed)
                StudentModuleTile(
                  icon: Icons.forum_outlined,
                  title: '${group['name'] ?? ''}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupPosts(
                        groupId: '${group['id']}',
                        name: '${group['name'] ?? ''}',
                      ),
                    ),
                  ),
                  showDivider: i < groups.length - 1,
                  fitTitlesWith: names,
                ),
            ],
          ),
        ];
      },
    );
  }
}

/// One group's posts: each post a card that opens its comments (the
/// author, the post, its poll, the counts with React and Report), older
/// posts on request, and New post, the group's one fade, held under the
/// posts (it was a floating button; rvm-ds@1 has none). Grey blocks only
/// while there are no posts yet: a read after a reaction, a vote, a
/// report, a new post or a pull keeps the posts on screen, where the
/// student had scrolled, until the new ones come (as the sheets do).
class GroupPosts extends StatefulWidget {
  const GroupPosts({
    super.key,
    required this.groupId,
    required this.name,
    this.embedded = false,
  });
  final String groupId;
  final String name;

  /// Draws the feed as a tab body under the shell's app bar (the pack's
  /// Community tab), with no Scaffold of its own.
  final bool embedded;
  @override
  State<GroupPosts> createState() => GroupPostsState();
}

class GroupPostsState extends State<GroupPosts> {
  List<Map<String, dynamic>> _posts = [];
  String? _next;
  bool _loading = true;
  bool _loadingMore = false;
  Failure? _failure;

  /// Counts the reads of the first page. An answer overtaken by a newer
  /// read is dropped, so two quick reactions never end on the older one.
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool older = false}) async {
    if (older) {
      if (_loadingMore || _next == null) return;
      setState(() => _loadingMore = true);
    } else if (_posts.isEmpty) {
      setState(() {
        _loading = true;
        _failure = null;
      });
    }
    final turn = older ? _turn : ++_turn;
    var path = '/v1/community/groups/${widget.groupId}/posts';
    if (older && _next != null) {
      path += '?before=${Uri.encodeQueryComponent(_next!)}';
    }
    final (json, failure) = await getIt<StudentApi>()
        .tryGetJsonResult(path)
        .observed();
    if (!mounted) return;
    if (turn != _turn) {
      // A newer read of the first page started meanwhile; it brings the
      // posts (an older page would hang under the wrong ones).
      if (older) setState(() => _loadingMore = false);
      return;
    }
    if (failure != null) {
      final kept = _posts.isNotEmpty;
      setState(() {
        if (!older) _failure = failure;
        _loading = false;
        _loadingMore = false;
      });
      // With posts on screen the error state does not show: say why here.
      if (older || kept) showFailureSnackBar(context, failure);
      return;
    }
    final data = json ?? const <String, dynamic>{};
    final rows = (data['posts'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    setState(() {
      if (older) {
        _posts = [..._posts, ...rows];
      } else {
        _posts = rows;
        _failure = null;
      }
      _next = data['next']?.toString();
      _loading = false;
      _loadingMore = false;
    });
  }

  Future<void> _post() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CommunityNewPostScreen(
          groupId: widget.groupId,
          groupName: widget.name,
        ),
      ),
    );
    if (created == true && mounted) await _load();
  }

  Future<void> _react(Map<String, dynamic> post) async {
    final id = '${post['id']}';
    final failure = post['reacted'] == true
        ? (await getIt<StudentApi>().tryDeletePath(
            '/v1/community/posts/$id/reaction',
          )).$2
        : (await getIt<StudentApi>().tryPutJson(
            '/v1/community/posts/$id/reaction',
          )).$2;
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
  }

  Future<void> _vote(Map<String, dynamic> post, String optionId) async {
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/${post['id']}/vote',
      {'option_id': optionId},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
  }

  Future<void> _report(Map<String, dynamic> post) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: tr(context, 'Report post', 'पोस्ट रिपोर्ट करें'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Report', 'रिपोर्ट'),
        children: [
          TextField(
            controller: reason,
            decoration: InputDecoration(
              hintText: tr(context, 'Why?', 'क्यों?'),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/${post['id']}/report',
      {'reason': reason.text.trim()},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'Reported.', 'रिपोर्ट कर दिया।'))),
    );
    await _load();
  }

  Future<void> _open(Map<String, dynamic> post) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CommunityPostScreen(
          groupId: widget.groupId,
          groupName: widget.name,
          post: post,
        ),
      ),
    );
  }

  /// The post's share link (contract 0.42.0), handed to the phone's share
  /// sheet. The link only opens for a signed-in member of the group.
  Future<void> _share(Map<String, dynamic> post) async {
    final (json, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/${post['id']}/share',
    );
    if (!mounted) return;
    if (failure != null || json == null) {
      showFailureSnackBar(context, failure ?? const UnknownFailure());
      return;
    }
    final url = '${json['url'] ?? ''}'.trim();
    final path = '${json['path'] ?? ''}'.trim();
    final link = url.isNotEmpty ? url : path;
    if (link.isEmpty) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        text: tr(
          context,
          'A post from my RVM group: $link',
          'मेरे RVM समूह की एक पोस्ट: $link',
        ),
        subject: tr(context, 'RVM Community post', 'RVM समुदाय पोस्ट'),
      ),
    );
  }

  /// Withdraws my own report, which also restores the post when the report
  /// was what hid it.
  Future<void> _undoReport(Map<String, dynamic> post) async {
    final (_, failure) = await getIt<StudentApi>().tryDeletePath(
      '/v1/community/posts/${post['id']}/report',
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
  }

  Future<void> _hide(Map<String, dynamic> post) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: tr(context, 'Hide post', 'पोस्ट छिपाएँ'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Hide', 'छिपाएँ'),
        children: [
          TextField(
            controller: reason,
            decoration: InputDecoration(
              hintText: tr(context, 'Why?', 'क्यों?'),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/mod/posts/${post['id']}/hide',
      {'reason': reason.text.trim()},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
  }

  Future<void> _restore(Map<String, dynamic> post) async {
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/mod/posts/${post['id']}/restore',
      {},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
  }

  Future<void> _warn(Map<String, dynamic> post) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: tr(context, 'Warn member', 'सदस्य को चेतावनी'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Warn', 'चेतावनी'),
        children: [
          TextField(
            controller: reason,
            decoration: InputDecoration(
              hintText: tr(context, 'Why?', 'क्यों?'),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/mod/members/${post['author_account_id']}/warn',
      {'reason': reason.text.trim(), 'post_id': post['id']},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final (String state, Widget shown) = switch (this) {
      _ when _loading => ('loading', const SkeletonList(count: 3)),
      _ when _failure != null && _posts.isEmpty => (
        'failure',
        StudentErrorState(failure: _failure!, onRetry: () => _load()),
      ),
      _ when _posts.isEmpty => (
        'empty',
        StudentEmptyState(
          icon: Icons.forum_outlined,
          title: tr(context, 'No posts yet.', 'अभी कोई पोस्ट नहीं।'),
        ),
      ),
      _ => ('posts', _content()),
    };
    final body = StudentReveal(stateKey: state, child: shown);
    final action = StudentBottomAction(
      child: StudentFadeButton(
        onPressed: _post,
        icon: Icons.add_rounded,
        child: Text(
          widget.embedded
              ? tr(context, 'Ask or post', 'पूछें या पोस्ट करें')
              : tr(context, 'New post', 'नई पोस्ट'),
        ),
      ),
    );
    if (widget.embedded) {
      return Column(
        children: [
          Expanded(child: body),
          action,
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      // The group's one main action, full width under the posts.
      bottomNavigationBar: action,
      body: body,
    );
  }

  Widget _content() {
    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: StudentPageBody(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          StudentStack(
            children: [
              for (final post in _posts)
                _PostCard(
                  post: post,
                  onOpen: () => _open(post),
                  onReact: () => _react(post),
                  onReport: post['mine'] == true || post['my_report'] == true
                      ? null
                      : () => _report(post),
                  onVote: _vote,
                  onShare: () => _share(post),
                  onUndoReport: post['my_report'] == true
                      ? () => _undoReport(post)
                      : null,
                  onHide: post['can_moderate'] == true && post['hidden'] != true
                      ? () => _hide(post)
                      : null,
                  onRestore:
                      post['can_moderate'] == true && post['hidden'] == true
                      ? () => _restore(post)
                      : null,
                  onWarn:
                      post['can_moderate'] == true &&
                          '${post['author_account_id'] ?? ''}'.isNotEmpty
                      ? () => _warn(post)
                      : null,
                ),
            ],
          ),
          if (_next != null)
            Center(
              child: TextButton(
                onPressed: _loadingMore ? null : () => _load(older: true),
                child: _loadingMore
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: context.l10n.loading,
                        ),
                      )
                    : Text(
                        tr(
                          context,
                          'Load older posts',
                          'पुरानी पोस्ट लोड करें',
                        ),
                        textAlign: TextAlign.center,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One post as a card that opens its comments: the author, the post, its
/// photo when the server sends one, its poll, and the counts with React,
/// Share, Report (or Undo report) and the moderator's Hide, Restore and
/// Warn at the end.
class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.onOpen,
    required this.onReact,
    required this.onReport,
    required this.onVote,
    this.onShare,
    this.onUndoReport,
    this.onHide,
    this.onRestore,
    this.onWarn,
  });

  final Map<String, dynamic> post;
  final VoidCallback onOpen;
  final VoidCallback onReact;

  /// Null for the student's own post or when a report is already open.
  final VoidCallback? onReport;
  final Future<void> Function(Map<String, dynamic>, String) onVote;

  /// Contract 0.42.0: share, withdraw my report, and the moderator's tools.
  final VoidCallback? onShare;
  final VoidCallback? onUndoReport;
  final VoidCallback? onHide;
  final VoidCallback? onRestore;
  final VoidCallback? onWarn;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final media = asMap(post['media']);
    final mediaUrl = asStringOrNull(media['url']);
    final moderators = [
      if (onHide != null)
        TextButton(
          onPressed: onHide,
          child: Text(tr(context, 'Hide', 'छिपाएँ')),
        ),
      if (onRestore != null)
        TextButton(
          onPressed: onRestore,
          child: Text(tr(context, 'Restore', 'बहाल करें')),
        ),
      if (onWarn != null)
        TextButton(
          onPressed: onWarn,
          child: Text(tr(context, 'Warn', 'चेतावनी')),
        ),
    ];
    return ModuleCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholeWordsText('${post['author'] ?? ''}', style: text.labelMedium),
          if (post['hidden'] == true) ...[
            const SizedBox(height: RvmSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: StudentPill(
                label: tr(context, 'Hidden for review', 'समीक्षा के लिए छिपा'),
                tone: StudentPillTone.bad,
              ),
            ),
          ],
          const SizedBox(height: RvmSpacing.xs),
          WholeWordsText('${post['body'] ?? ''}', style: text.bodyLarge),
          if (mediaUrl != null && mediaUrl.isNotEmpty) ...[
            const SizedBox(height: RvmSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(StudentRadii.md),
              child: Image.network(
                mediaUrl,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                  height: 120,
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
          if (post['my_report'] == true) ...[
            const SizedBox(height: RvmSpacing.xs),
            Text(
              tr(
                context,
                'You reported this post. It is hidden while a moderator '
                    'checks it.',
                'आपने इस पोस्ट को रिपोर्ट किया। मॉडरेटर के जाँचने तक यह छिपी है।',
              ),
              style: text.bodySmall?.copyWith(color: palette.fg2),
            ),
          ],
          if (asMap(post['poll']).isNotEmpty) ...[
            const SizedBox(height: RvmSpacing.sm),
            _Poll(post: post, onVote: onVote),
          ],
          const SizedBox(height: RvmSpacing.xs),
          StudentEndOrBelow(
            main: WholeWordsText(
              '${post['comment_count'] ?? 0} · ${post['reaction_count'] ?? 0}',
              style: text.bodySmall,
            ),
            end: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: tr(context, 'React', 'रिएक्ट'),
                  onPressed: onReact,
                  icon: Icon(
                    post['reacted'] == true
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 18,
                  ),
                ),
                if (onShare != null)
                  IconButton(
                    tooltip: tr(context, 'Share', 'साझा करें'),
                    onPressed: onShare,
                    icon: const Icon(Icons.share_outlined, size: 18),
                  ),
                if (onUndoReport != null)
                  IconButton(
                    tooltip: tr(context, 'Undo report', 'रिपोर्ट हटाएँ'),
                    onPressed: onUndoReport,
                    icon: const Icon(Icons.flag_rounded, size: 18),
                  )
                else
                  IconButton(
                    tooltip: tr(context, 'Report', 'रिपोर्ट'),
                    onPressed: onReport,
                    icon: const Icon(Icons.flag_outlined, size: 18),
                  ),
              ],
            ),
          ),
          if (moderators.isNotEmpty) ...[
            const SizedBox(height: RvmSpacing.xs),
            Wrap(
              spacing: RvmSpacing.sm,
              runSpacing: RvmSpacing.xs,
              children: moderators,
            ),
          ],
        ],
      ),
    );
  }
}

/// A post's poll: each answer as a row at least 48 high (the design
/// system's round mark, `.check.radio`, its words and its count), a tap
/// voting while the student has not voted; then the number of votes. At
/// large text the answers share one size, the largest at which the
/// longest word of any of them fits.
class _Poll extends StatelessWidget {
  const _Poll({required this.post, required this.onVote});

  final Map<String, dynamic> post;
  final Future<void> Function(Map<String, dynamic>, String) onVote;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final poll = asMap(post['poll']);
    final myVote = '${poll['my_vote'] ?? ''}';
    final options = (poll['options'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final labels = [for (final option in options) '${option['label'] ?? ''}'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in options)
          _PollOption(
            label: '${option['label'] ?? ''}',
            count: '${option['vote_count'] ?? 0}',
            chosen: myVote == '${option['id']}',
            onTap: myVote.isEmpty
                ? () => onVote(post, '${option['id'] ?? ''}')
                : null,
            fitWith: labels,
          ),
        const SizedBox(height: RvmSpacing.xs),
        WholeWordsText(
          '${tr(context, 'Votes', 'वोट')}: ${poll['vote_count'] ?? 0}',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption({
    required this.label,
    required this.count,
    required this.chosen,
    required this.onTap,
    required this.fitWith,
  });

  final String label;
  final String count;
  final bool chosen;

  /// Null once the student has voted.
  final VoidCallback? onTap;

  /// Every answer's words, so the answers of one poll share one size.
  final Iterable<String> fitWith;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        selected: chosen,
        button: onTap != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(StudentRadii.md),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: StudentSizes.tapMin),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RvmSpacing.xs,
                vertical: RvmSpacing.xs,
              ),
              child: Row(
                children: [
                  Icon(
                    chosen
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: StudentSizes.iconLg,
                    // The chosen answer reaches 3:1 on the card: ink on
                    // light (the orange is under 3:1 there), orange on dark.
                    color: chosen
                        ? context.palette.accentDark
                        : context.palette.fg2,
                  ),
                  const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
                  Expanded(
                    child: WholeWordsText(
                      label,
                      style: text.bodyMedium,
                      fitWith: fitWith,
                    ),
                  ),
                  const SizedBox(width: RvmSpacing.sm),
                  Text(count, style: text.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A post's comments in a sheet: grey blocks while they load, each comment
/// as a row in one card with Report at its end, and the comment box; a
/// failed read says why, with Try again.
class _PostComments extends StatefulWidget {
  const _PostComments({required this.postId, this.embedded = false});
  final String postId;

  /// Draws as a section of a screen (Pack 03 `student.community_post`)
  /// rather than inside the comments sheet: no sheet padding and no scroll
  /// of its own, so the screen's page scrolls it with the post above.
  final bool embedded;
  @override
  State<_PostComments> createState() => _PostCommentsState();
}

class _PostCommentsState extends State<_PostComments> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = getIt<StudentApi>()
      .tryGetJsonResult('/v1/community/posts/${widget.postId}/comments')
      .observed();
  final _body = TextEditingController();

  void _reloadComments() {
    setState(() {
      _future = getIt<StudentApi>()
          .tryGetJsonResult('/v1/community/posts/${widget.postId}/comments')
          .observed();
    });
  }

  Future<void> _send() async {
    if (_body.text.trim().isEmpty) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/${widget.postId}/comments',
      {'body': _body.text.trim()},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    _body.clear();
    _reloadComments();
  }

  Future<void> _report(Map<String, dynamic> comment) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: tr(context, 'Report comment', 'टिप्पणी रिपोर्ट करें'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Report', 'रिपोर्ट'),
        children: [
          TextField(
            controller: reason,
            decoration: InputDecoration(
              hintText: tr(context, 'Why?', 'क्यों?'),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/comments/${comment['id']}/report',
      {'reason': reason.text.trim()},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'Reported.', 'रिपोर्ट कर दिया।'))),
    );
    _reloadComments();
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _future,
      builder: (context, snapshot) {
        final (data, failure) = snapshot.data ?? (null, null);
        // Grey blocks only while there are no comments to keep: a read
        // after a comment keeps them on screen until the new ones come,
        // and Try again shows the blocks, not the old refusal.
        if (data == null &&
            snapshot.connectionState == ConnectionState.waiting) {
          if (widget.embedded) {
            return const Column(
              children: [
                SkeletonCard(),
                SizedBox(height: StudentPageBody.gap),
                SkeletonCard(),
              ],
            );
          }
          return const _SheetSkeleton();
        }
        if (failure != null) {
          final error = StudentSectionError(
            failure: failure,
            onRetry: _reloadComments,
          );
          if (widget.embedded) return error;
          return SingleChildScrollView(child: error);
        }
        final comments = (data?['comments'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        final bodies = [
          for (final comment in comments) '${comment['body'] ?? ''}',
        ];
        // Every part built at once, so the comment box is there at any
        // text size, under the comments.
        final column = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (comments.isNotEmpty) ...[
              StudentListCard(
                children: [
                  for (final (i, comment) in comments.indexed)
                    _CommentRow(
                      body: '${comment['body'] ?? ''}',
                      onReport: comment['mine'] == true
                          ? null
                          : () => _report(comment),
                      showDivider: i < comments.length - 1,
                      fitWith: bodies,
                    ),
                ],
              ),
              const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
            ],
            _Composer(
              controller: _body,
              hint: tr(context, 'Write a comment', 'टिप्पणी लिखें'),
              onSend: _send,
            ),
          ],
        );
        if (widget.embedded) return column;
        return SingleChildScrollView(child: column);
      },
    );
    if (widget.embedded) return content;
    return Padding(padding: _sheetPadding(context), child: content);
  }
}

/// One comment as a row: its words, and Report at the end (none on the
/// student's own comment, greyed out as before). At large text the
/// comments of a post share one size, the largest at which the longest
/// word of any of them fits.
class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.body,
    required this.onReport,
    required this.showDivider,
    required this.fitWith,
  });

  final String body;
  final VoidCallback? onReport;
  final bool showDivider;

  /// Every comment's words, so the comments of one post share one size.
  final Iterable<String> fitWith;

  @override
  Widget build(BuildContext context) {
    Widget row = Padding(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: WholeWordsText(
              body,
              style: Theme.of(context).textTheme.bodyMedium,
              fitWith: fitWith,
            ),
          ),
          const SizedBox(width: RvmSpacing.xs),
          IconButton(
            tooltip: tr(context, 'Report', 'रिपोर्ट'),
            onPressed: onReport,
            icon: const Icon(Icons.flag_outlined, size: 18),
          ),
        ],
      ),
    );
    if (showDivider) {
      row = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: RvmSpacing.sm),
            child: Divider(),
          ),
        ],
      );
    }
    return row;
  }
}

/// Moderation in the template look: the reported posts, then the reported
/// comments, each a card (where and who, the words, the reports), with
/// Hide, Restore and Warn as text buttons at its end that wrap onto a new
/// line when they do not fit.
class _ModerationScreen extends StatefulWidget {
  const _ModerationScreen();
  @override
  State<_ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<_ModerationScreen> {
  late Future<(Map<String, dynamic>?, Map<String, dynamic>, Failure?)> _future =
      _load().observed();

  Future<(Map<String, dynamic>?, Map<String, dynamic>, Failure?)>
  _load() async {
    final api = getIt<StudentApi>();
    final (posts, failure) = await api
        .tryGetJsonResult('/v1/community/mod/reports')
        .observed();
    // Comment reports are a setting and can be off; the post queue still
    // works, so that call is best effort.
    final comments =
        await api.tryGetJson('/v1/community/mod/comment-reports') ??
        const {'reports': <Object>[]};
    return (posts, comments, failure);
  }

  void _reload() => setState(() {
    _future = _load().observed();
  });

  /// The moderator's words for [title], trimmed (empty when they wrote
  /// none), or null when they cancel.
  Future<String?> _words(String title) async {
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: title,
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Send', 'भेजें'),
        children: [TextField(controller: text, autofocus: true)],
      ),
    );
    return ok == true ? text.text.trim() : null;
  }

  /// A reason the server needs (hiding, a warning): at least 3 letters;
  /// null when the moderator cancels or writes less.
  Future<String?> _reason(String title) async {
    final value = await _words(title);
    return value != null && value.length >= 3 ? value : null;
  }

  Future<bool> _confirm(String title) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: title,
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Yes', 'हाँ'),
      ),
    );
    return ok == true;
  }

  Future<void> _act(String path, Map<String, dynamic> body) async {
    final (_, failure) = await getIt<StudentApi>().tryPostJson(path, body);
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    _reload();
  }

  Future<void> _hidePost(Map<String, dynamic> row) async {
    final reason = await _reason(tr(context, 'Hide post', 'पोस्ट छिपाएँ'));
    if (reason == null) return;
    await _act('/v1/community/mod/posts/${row['post_id']}/hide', {
      'reason': reason,
    });
  }

  Future<void> _restorePost(Map<String, dynamic> row) async {
    if (!await _confirm(
      tr(context, 'Restore this post?', 'यह पोस्ट बहाल करें?'),
    )) {
      return;
    }
    await _act('/v1/community/mod/posts/${row['post_id']}/restore', {});
  }

  Future<void> _warn(Map<String, dynamic> row) async {
    final reason = await _reason(
      tr(context, 'Warn member', 'सदस्य को चेतावनी'),
    );
    if (reason == null) return;
    await _act('/v1/community/mod/members/${row['author_account_id']}/warn', {
      'reason': reason,
      'post_id': row['post_id'],
    });
  }

  Future<void> _hideComment(Map<String, dynamic> row) async {
    final reason = await _reason(tr(context, 'Hide comment', 'टिप्पणी छिपाएँ'));
    if (reason == null) return;
    await _act('/v1/community/mod/comments/${row['comment_id']}/hide', {
      'reason': reason,
    });
  }

  /// Cancel restores nothing; Send restores the comment, with the note when
  /// one is written (the server takes a restore without one).
  Future<void> _restoreComment(Map<String, dynamic> row) async {
    final note = await _words(
      tr(context, 'Restore comment', 'टिप्पणी बहाल करें'),
    );
    if (note == null) return;
    await _act('/v1/community/mod/comments/${row['comment_id']}/restore', {
      if (note.isNotEmpty) 'note': note,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Moderation', 'मॉडरेशन'))),
      body:
          FutureBuilder<
            (Map<String, dynamic>?, Map<String, dynamic>, Failure?)
          >(
            future: _future,
            builder: (context, snapshot) {
              final (posts, comments, failure) =
                  snapshot.data ?? (null, const <String, dynamic>{}, null);
              final postRows = (posts?['reports'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
              final commentRows =
                  (comments['reports'] as List<dynamic>? ?? const [])
                      .whereType<Map<String, dynamic>>()
                      .toList();
              final (String state, Widget shown) = switch (snapshot) {
                _ when snapshot.connectionState == ConnectionState.waiting => (
                  'loading',
                  const SkeletonList(count: 3),
                ),
                _ when failure != null => (
                  'failure',
                  StudentErrorState(failure: failure, onRetry: _reload),
                ),
                _ when postRows.isEmpty && commentRows.isEmpty => (
                  'empty',
                  StudentEmptyState(
                    icon: Icons.shield_outlined,
                    title: tr(
                      context,
                      'Nothing to review.',
                      'समीक्षा के लिए कुछ नहीं।',
                    ),
                  ),
                ),
                _ => ('reports', _content(postRows, commentRows)),
              };
              return StudentReveal(stateKey: state, child: shown);
            },
          ),
    );
  }

  Widget _content(
    List<Map<String, dynamic>> postRows,
    List<Map<String, dynamic>> commentRows,
  ) {
    return StudentPageBody(
      children: [
        if (postRows.isNotEmpty)
          StudentStack(
            children: [
              StudentSectionTitle(
                tr(context, 'Reported posts', 'रिपोर्ट की गई पोस्ट'),
              ),
              for (final row in postRows)
                _ReportCard(
                  where: '${row['group_name'] ?? ''} · ${row['author'] ?? ''}',
                  body: '${row['body'] ?? ''}',
                  reports:
                      '${row['report_count'] ?? 0} · ${(row['reasons'] as List<dynamic>? ?? const []).join(', ')}',
                  actions: [
                    TextButton(
                      onPressed: () => _hidePost(row),
                      child: Text(tr(context, 'Hide', 'छिपाएँ')),
                    ),
                    TextButton(
                      onPressed: () => _restorePost(row),
                      child: Text(tr(context, 'Restore', 'बहाल')),
                    ),
                    TextButton(
                      onPressed: row['author_account_id'] == null
                          ? null
                          : () => _warn(row),
                      child: Text(tr(context, 'Warn', 'चेतावनी')),
                    ),
                  ],
                ),
            ],
          ),
        if (commentRows.isNotEmpty)
          StudentStack(
            children: [
              StudentSectionTitle(
                tr(context, 'Reported comments', 'रिपोर्ट की गई टिप्पणियाँ'),
              ),
              for (final row in commentRows)
                _ReportCard(
                  where: '${row['group_name'] ?? ''} · ${row['author'] ?? ''}',
                  body: '${row['body'] ?? ''}',
                  actions: [
                    TextButton(
                      onPressed: () => _hideComment(row),
                      child: Text(tr(context, 'Hide', 'छिपाएँ')),
                    ),
                    TextButton(
                      onPressed: () => _restoreComment(row),
                      child: Text(tr(context, 'Restore', 'बहाल')),
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

/// One reported post or comment as a card: where and who (the label), the
/// words, the reports (a post's count and reasons), then the moderator's
/// text buttons at the end, wrapping onto a new line when they do not fit.
class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.where,
    required this.body,
    this.reports,
    required this.actions,
  });

  final String where;
  final String body;
  final String? reports;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholeWordsText(where, style: text.labelMedium),
          const SizedBox(height: RvmSpacing.xs),
          WholeWordsText(body, style: text.bodyLarge),
          if (reports != null) ...[
            const SizedBox(height: RvmSpacing.xs),
            WholeWordsText(reports!, style: text.bodySmall),
          ],
          const SizedBox(height: RvmSpacing.xs),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: RvmSpacing.xs,
            children: actions,
          ),
        ],
      ),
    );
  }
}

/* ── Visitor: lectures, quizzes, visits (#6) ────────────────────────────── */

/// Visits and free lectures in the rvm-ds@1 template look: the free
/// lectures and the quizzes as rows that open them, the courses as rows
/// (the price, what the course is, its next batches, and Join), the
/// student's visits as rows with their state as the pill, then Book as the
/// outline pill after them (the design's place for it; it was a floating
/// button). A part with nothing in it is left out; with nothing at all the
/// empty state keeps Book. Grey blocks while it loads, the error with Try
/// again, each faded in.
class VisitorScreen extends StatefulWidget {
  const VisitorScreen({super.key});
  @override
  State<VisitorScreen> createState() => _VisitorScreenState();
}

class _VisitorScreenState extends State<VisitorScreen> {
  late Future<
    (
      Map<String, dynamic>?,
      Map<String, dynamic>?,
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
      Map<String, dynamic>?,
      Map<String, dynamic>?,
      Failure?,
    )
  >
  _load() async {
    final api = getIt<StudentApi>();
    final values = await Future.wait([
      api.tryGetJsonResult('/v1/visitor/lectures').observed(),
      api.tryGetJsonResult('/v1/visitor/quizzes').observed(),
      api.tryGetJsonResult('/v1/visitor/visits').observed(),
      api.tryGetJsonResult('/v1/public/courses').observed(),
      api.tryGetJsonResult('/v1/public/branches').observed(),
    ]);
    Failure? failure;
    for (final value in values) {
      if (value.$2 != null) {
        failure = value.$2;
        break;
      }
    }
    return (
      values[0].$1,
      values[1].$1,
      values[2].$1,
      values[3].$1,
      values[4].$1,
      failure,
    );
  }

  void _reload() => setState(() {
    _future = _load().observed();
  });

  Future<void> _joinCourse(String courseId) async {
    await getIt<StudentApi>().tryPostJson('/v1/visitor/events', {
      'kind': 'want_to_join',
      'course_id': courseId,
    });
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const JoinScreen()));
  }

  Future<void> _book(List<Map<String, dynamic>> branches) async {
    final booked = await bookVisit(context, [
      for (final branch in branches) Branch.fromJson(branch),
    ]);
    if (!mounted || !booked) return;
    _reload();
  }

  static List<Map<String, dynamic>> _rows(
    Map<String, dynamic>? json,
    String key,
  ) => ((json ?? const <String, dynamic>{})[key] as List<dynamic>? ?? const [])
      .whereType<Map<String, dynamic>>()
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(context, 'Visits and free lectures', 'विज़िट और मुफ़्त लेक्चर'),
        ),
      ),
      body:
          FutureBuilder<
            (
              Map<String, dynamic>?,
              Map<String, dynamic>?,
              Map<String, dynamic>?,
              Map<String, dynamic>?,
              Map<String, dynamic>?,
              Failure?,
            )
          >(
            future: _future,
            builder: (context, snapshot) {
              final (
                lectures,
                quizzes,
                visits,
                courses,
                branchesJson,
                failure,
              ) = snapshot.data ?? (null, null, null, null, null, null);
              final (String state, Widget shown) = switch (snapshot) {
                _ when snapshot.connectionState == ConnectionState.waiting => (
                  'loading',
                  const SkeletonList(count: 4),
                ),
                _ when failure != null => (
                  'failure',
                  StudentErrorState(failure: failure, onRetry: _reload),
                ),
                _ => (
                  'visitor',
                  _content(
                    lectures: _rows(lectures, 'lectures'),
                    quizzes: _rows(quizzes, 'quizzes'),
                    courses: _rows(courses, 'courses'),
                    visits: _rows(visits, 'visits'),
                    branches: _rows(branchesJson, 'branches'),
                  ),
                ),
              };
              return StudentReveal(stateKey: state, child: shown);
            },
          ),
    );
  }

  Widget _content({
    required List<Map<String, dynamic>> lectures,
    required List<Map<String, dynamic>> quizzes,
    required List<Map<String, dynamic>> courses,
    required List<Map<String, dynamic>> visits,
    required List<Map<String, dynamic>> branches,
  }) {
    // Book, the outline pill with its calendar; it waits for a centre to
    // book at.
    final book = OutlinedButton.icon(
      onPressed: branches.isEmpty ? null : () => _book(branches),
      icon: const Icon(Icons.event_available_rounded),
      label: WholeWordsText(
        tr(context, 'Book', 'बुक'),
        textAlign: TextAlign.center,
      ),
    );
    if (lectures.isEmpty &&
        quizzes.isEmpty &&
        courses.isEmpty &&
        visits.isEmpty) {
      return StudentEmptyState(
        icon: Icons.event_available_rounded,
        title: context.l10n.emptyTitle,
        message: context.l10n.emptyBody,
        action: book,
      );
    }
    String title(Map<String, dynamic> row) => '${row['title'] ?? ''}';
    return StudentPageBody(
      children: [
        if (lectures.isNotEmpty)
          _part(tr(context, 'Free lectures', 'मुफ़्त लेक्चर'), [
            for (final (i, lecture) in lectures.indexed)
              StudentListRow(
                title: title(lecture),
                onTap: () => openFreeLecture(FreeLecture.fromJson(lecture)),
                showDivider: i < lectures.length - 1,
                fitTitlesWith: lectures.map(title),
              ),
          ]),
        if (quizzes.isNotEmpty)
          _part(tr(context, 'Quizzes', 'क्विज़'), [
            for (final (i, quiz) in quizzes.indexed)
              StudentListRow(
                title: title(quiz),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => VisitorQuizScreen(
                      id: '${quiz['id']}',
                      title: title(quiz),
                    ),
                  ),
                ),
                showDivider: i < quizzes.length - 1,
                fitTitlesWith: quizzes.map(title),
              ),
          ]),
        if (courses.isNotEmpty) _coursesPart(courses),
        if (visits.isNotEmpty) _visitsPart(visits),
        book,
      ],
    );
  }

  /// A part: its title (h3) over its rows in one card.
  Widget _part(String heading, List<Widget> rows) => StudentStack(
    children: [
      StudentSectionTitle(heading),
      StudentListCard(children: rows),
    ],
  );

  /// The courses: each one's name, then its price, what it is, how long it
  /// runs and its next batches, with Join at the end (the text button, as
  /// before; the visitor's one fade is a quiz's Submit).
  Widget _coursesPart(List<Map<String, dynamic>> courses) {
    String name(Map<String, dynamic> course) {
      final short = '${course['short_name'] ?? ''}'.trim();
      return short.isEmpty ? '${course['name'] ?? ''}' : short;
    }
    List<String> lines(Map<String, dynamic> course) => [
      money((course['price_paise'] as num?)?.toInt() ?? 0),
      if (course['summary'] != null) '${course['summary']}',
      if (course['duration'] != null) '${course['duration']}',
      for (final batch
          in (course['next_batches'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>())
        '${batch['branch'] ?? ''} · ${dateText(batch['start_date']?.toString())}'
            ' · ${_days(batch['days'])}'
            '${batch['start_time'] == null ? '' : ' ${batch['start_time']}–${batch['end_time']}'}',
    ];
    final names = courses.map(name).toList();
    final allLines = [for (final course in courses) ...lines(course)];
    return _part(tr(context, 'Courses', 'कोर्स'), [
      for (final (i, course) in courses.indexed)
        StudentListRow(
          title: name(course),
          lines: lines(course),
          end: TextButton(
            onPressed: '${course['id'] ?? ''}'.isEmpty
                ? null
                : () => _joinCourse('${course['id']}'),
            child: WholeWordsText(
              tr(context, 'Join', 'जुड़ें'),
              textAlign: TextAlign.center,
            ),
          ),
          showDivider: i < courses.length - 1,
          fitTitlesWith: names,
          fitLinesWith: allLines,
        ),
    ]);
  }

  /// The student's visits: what kind and when, its state as the pill.
  Widget _visitsPart(List<Map<String, dynamic>> visits) {
    String kind(Map<String, dynamic> visit) =>
        serverText(context, '${visit['kind'] ?? ''}');
    String when(Map<String, dynamic> visit) =>
        dateText(visit['preferred_at']?.toString());
    return _part(tr(context, 'My visits', 'मेरी विज़िट'), [
      for (final (i, visit) in visits.indexed)
        StudentListRow(
          title: kind(visit),
          lines: [when(visit)],
          pill: '${visit['status'] ?? ''}'.isEmpty
              ? null
              : StudentStatusPill('${visit['status']}'),
          showDivider: i < visits.length - 1,
          fitTitlesWith: visits.map(kind),
          fitLinesWith: visits.map(when),
        ),
    ]);
  }

  String _days(Object? raw) {
    final names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final days = (raw as List<dynamic>? ?? const [])
        .whereType<num>()
        .map((day) => day.toInt())
        .where((day) => day >= 0 && day <= 6)
        .map((day) => names[day])
        .join(', ');
    return days;
  }
}

/* ── Placement proof and referral (#6) ──────────────────────────────────── */

/// Placement and referral in the rvm-ds@1 template look: the referral code
/// (its caption, the code as the h2, the counts, then Copy link and Share
/// as text buttons), the payout account as a row with Add or Change at its
/// end, the student's proofs as rows with their state as the pill (under
/// the note on the marketing consent), and Proof, the screen's one fade,
/// held under the page with the page's 20 px sides (plan question Q-S18).
///
/// Grey blocks while the module's gate is read; then the page, whose
/// payout account and proofs each show a grey block while they load and
/// their own error with Try again. A saved account or a sent proof reads
/// only its own part again; the rest of the page stays. A module the
/// server keeps off says so (Check again); any other refusal of the gate
/// is the error state.
class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key, this.openProof = false});

  /// Opened from a "You were selected" prompt: show the proof form once the
  /// module's gate is open.
  final bool openProof;

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _proofs = _loadProofs();
  late Future<(Map<String, dynamic>?, Failure?)> _payout = _loadPayout();

  /// The referral route's answer once read: the code and the counts.
  Map<String, dynamic>? _referral;

  @override
  void initState() {
    super.initState();
    _loadReferral().ignore();
  }

  /// The module's own answer, read from the referral route, decides whether
  /// Add and Proof may be offered. With `student_rewards` off the server
  /// answers 503 `MODULE_OFF` to every rewards route; before this the screen
  /// silently drew Add and Proof and every tap failed with "Server problem".
  bool _gateDone = false;
  bool _proofOpened = false;
  Failure? _gateFailure;

  bool get _moduleOff =>
      _gateFailure?.code == 'MODULE_OFF' || _gateFailure?.code == 'NOT_READY';

  Future<(Map<String, dynamic>?, Failure?)> _loadProofs() => getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/placement-proofs')
      .observed();

  Future<(Map<String, dynamic>?, Failure?)> _loadPayout() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/me/payout-account').observed();

  Future<void> _loadReferral() async {
    final (value, failure) = await getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/referral')
        .observed();
    if (mounted) {
      setState(() {
        _gateDone = true;
        _gateFailure = failure;
        _referral = value;
      });
      if (widget.openProof && !_proofOpened && failure == null) {
        _proofOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _sendProof();
        });
      }
    }
  }

  /// Reads the gate again, with the two parts, from the gate's error or off
  /// state (Try again, Check again): no page is on screen there, so its
  /// grey blocks show while the gate is read. The page itself never reads
  /// the gate again: once it shows, a save or a send reads again only the
  /// part it changed ([_reloadPayout], [_reloadProofs]), so the code, the
  /// other part, Proof and the scroll stay where they are.
  void _retryGate() => setState(() {
    _gateDone = false;
    _gateFailure = null;
    _proofs = _loadProofs();
    _payout = _loadPayout();
    _loadReferral().ignore();
  });

  /// The payout account read again (after a save, or its own Try again):
  /// only its part shows a grey block meanwhile.
  void _reloadPayout() => setState(() {
    _payout = _loadPayout();
  });

  /// The proofs read again (after a send, or their own Try again): only
  /// their part shows a grey block meanwhile.
  void _reloadProofs() => setState(() {
    _proofs = _loadProofs();
  });

  Future<void> _shareReferral(String code, String? link) async {
    final text = link == null
        ? 'Join RVM with my referral code $code.'
        : 'Join RVM with my referral code $code: $link';
    await SharePlus.instance.share(
      ShareParams(text: text, subject: 'RVM referral'),
    );
  }

  Future<void> _setPayout() async {
    final holder = TextEditingController();
    final upi = TextEditingController();
    final account = TextEditingController();
    final ifsc = TextEditingController();
    var kind = 'upi';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => ModuleDialog(
          title: tr(context, 'Where rewards go', 'इनाम कहाँ जाएँ'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Save', 'सहेजें'),
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                // Whole words at large text ("U|PI" otherwise): both labels
                // take the size at which the wider fits its half beside
                // the tick (the segmented button asks its labels for their
                // size first, so the size is worked out here).
                final labels = ['UPI', tr(context, 'Bank', 'बैंक')];
                final style = Theme.of(context).segmentedButtonTheme.style;
                final selected = {WidgetState.selected};
                final chrome =
                    (style?.padding?.resolve(selected)?.horizontal ?? 24) +
                    (style?.iconSize?.resolve(selected) ?? 18) +
                    RvmSpacing.sm +
                    2 * (style?.side?.resolve(selected)?.width ?? 1);
                final scaler = wholeWordsScaler(
                  context,
                  texts: labels,
                  style: style?.textStyle?.resolve(selected),
                  width: constraints.maxWidth / labels.length - chrome,
                );
                return SegmentedButton<String>(
                  expandedInsets: EdgeInsets.zero,
                  segments: [
                    ButtonSegment(
                      value: 'upi',
                      label: Text(labels.first, textScaler: scaler),
                    ),
                    ButtonSegment(
                      value: 'bank',
                      label: Text(labels.last, textScaler: scaler),
                    ),
                  ],
                  selected: {kind},
                  onSelectionChanged: (selection) =>
                      setDialogState(() => kind = selection.first),
                );
              },
            ),
            StudentField(
              label: tr(context, 'Account holder name', 'खाताधारक का नाम'),
              child: TextField(controller: holder),
            ),
            if (kind == 'upi')
              StudentField(
                label: tr(context, 'UPI ID', 'UPI आईडी'),
                child: TextField(controller: upi),
              )
            else ...[
              StudentField(
                label: tr(context, 'Account number', 'खाता संख्या'),
                child: TextField(
                  controller: account,
                  keyboardType: TextInputType.number,
                ),
              ),
              StudentField(
                label: tr(context, 'IFSC', 'IFSC'),
                child: TextField(
                  controller: ifsc,
                  textCapitalization: TextCapitalization.characters,
                ),
              ),
            ],
            WholeWordsText(
              tr(
                context,
                'Only the holder name and last 4 characters are kept.',
                'केवल खाताधारक का नाम और अंतिम 4 अक्षर रखे जाते हैं।',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final name = holder.text.trim();
    if (name.length < 2) return;
    final result = await getIt<StudentApi>()
        .tryPutJson('/v1/me/payout-account', {
          'kind': kind,
          'holder_name': name,
          if (kind == 'upi') 'upi_id': upi.text.trim(),
          if (kind == 'bank') 'account_number': account.text.trim(),
          if (kind == 'bank') 'ifsc': ifsc.text.trim().toUpperCase(),
        });
    if (!mounted) return;
    final failure = result.$2;
    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failureLine(failure, context.l10n))),
      );
      return;
    }
    _reloadPayout();
  }

  Future<void> _sendProof() async {
    final company = TextEditingController();
    final role = TextEditingController();
    final salary = TextEditingController();
    final date = TextEditingController();
    DateTime? joinedOn;
    FilePickerResult? file;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => ModuleDialog(
          title: tr(context, 'Send placement proof', 'प्लेसमेंट प्रमाण भेजें'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Send', 'भेजें'),
          children: [
            StudentField(
              label: tr(context, 'Company', 'कंपनी'),
              child: TextField(controller: company),
            ),
            StudentField(
              label: tr(context, 'Role', 'पद'),
              child: TextField(controller: role),
            ),
            StudentField(
              label: tr(context, 'Monthly salary (₹)', 'मासिक वेतन (₹)'),
              child: TextField(
                controller: salary,
                keyboardType: TextInputType.number,
              ),
            ),
            StudentField(
              label: tr(context, 'Joining date', 'जॉइनिंग तारीख'),
              child: TextField(
                controller: date,
                readOnly: true,
                decoration: const InputDecoration(
                  suffixIcon: Icon(Icons.calendar_month_rounded),
                ),
                onTap: () async {
                  final picked = await PickedDate.pickDate(
                    context,
                    last: DateTime.now(),
                  );
                  if (picked == null || !context.mounted) return;
                  setDialog(() {
                    joinedOn = picked;
                    date.text = PickedDate.show(context, picked);
                  });
                },
              ),
            ),
            // The letter, as the outline pill (an upload, as Join's).
            OutlinedButton.icon(
              onPressed: () async {
                file = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                );
                if (file != null) setDialog(() {});
              },
              icon: Icon(
                file == null
                    ? Icons.upload_file_rounded
                    : Icons.check_circle_outline_rounded,
              ),
              label: WholeWordsText(
                file == null
                    ? tr(context, 'Choose letter', 'पत्र चुनें')
                    : tr(context, 'Letter chosen', 'पत्र चुना गया'),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final picked = file?.files.single;
    final path = picked?.path;
    final salaryPaise = (int.tryParse(salary.text.trim()) ?? 0) * 100;
    if (path == null ||
        company.text.trim().length < 2 ||
        role.text.trim().length < 2 ||
        salaryPaise < 1 ||
        joinedOn == null ||
        (picked?.size ?? 0) > 5 * 1024 * 1024) {
      _toast(
        tr(
          context,
          'Fill every field and choose a letter up to 5 MB.',
          'हर जानकारी भरें और 5 MB तक का पत्र चुनें।',
        ),
      );
      return;
    }
    final result = await getIt<StudentApi>().tryUploadMultipart(
      path: '/v1/me/placement-proofs',
      fields: {
        'company_name': company.text.trim(),
        'role': role.text.trim(),
        'salary_paise': '$salaryPaise',
        'joining_date': PickedDate.isoDate(joinedOn!),
      },
      filePath: path,
    );
    if (!mounted) return;
    final failure = result.$2;
    if (failure != null) {
      _toastError(failure);
      return;
    }
    _reloadProofs();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _toastError(Object error) {
    if (!mounted) return;
    final failure = error is Failure ? error : const UnknownFailure();
    _toast(failureLine(failure, context.l10n));
  }

  @override
  Widget build(BuildContext context) {
    final gateFailure = _gateFailure;
    final (String state, Widget shown) = switch (gateFailure) {
      _ when !_gateDone => ('loading', const SkeletonList(count: 3)),
      Failure() when _moduleOff => (
        'off',
        StudentEmptyState(
          icon: Icons.lock_clock_rounded,
          title: tr(
            context,
            'Placement and referral is not open yet',
            'प्लेसमेंट और रेफ़रल अभी खुला नहीं है',
          ),
          message: tr(
            context,
            'Your centre opens this for pilot students. Check again later.',
            'आपका सेंटर इसे पायलट छात्रों के लिए खोलता है। बाद में फिर देखें।',
          ),
          action: _checkAgain(),
        ),
      ),
      final Failure failure => (
        'failure',
        StudentErrorState(failure: failure, onRetry: _retryGate),
      ),
      null => ('placement', _content()),
    };
    return SecureScreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr(context, 'Placement and referral', 'प्लेसमेंट और रेफ़रल'),
          ),
        ),
        // The screen's one main action, full width under the page, once
        // the module is open (as the floating button was).
        bottomNavigationBar: _gateDone && gateFailure == null
            ? StudentBottomAction(
                child: StudentFadeButton(
                  onPressed: _sendProof,
                  icon: Icons.upload_file_rounded,
                  child: Text(tr(context, 'Proof', 'प्रमाण')),
                ),
              )
            : null,
        body: StudentReveal(stateKey: state, child: shown),
      ),
    );
  }

  /// Check again on a module that is not open yet: the outline pill at the
  /// medium size, as Jobs asks again when it is closed.
  Widget _checkAgain() => OutlinedButton(
    style: StudentButtonStyles.outline(
      context,
      size: StudentButtonSize.md,
      expand: false,
    ),
    onPressed: _retryGate,
    child: WholeWordsText(
      tr(context, 'Check again', 'फिर देखें'),
      textAlign: TextAlign.center,
    ),
  );

  Widget _content() {
    final referral = _referralPart(_referral);
    return StudentPageBody(
      children: [
        ?referral,
        StudentStack(
          children: [
            StudentSectionTitle(tr(context, 'Payout account', 'भुगतान खाता')),
            FutureBuilder<(Map<String, dynamic>?, Failure?)>(
              future: _payout,
              builder: (context, snapshot) => _payoutPart(snapshot),
            ),
          ],
        ),
        FutureBuilder<(Map<String, dynamic>?, Failure?)>(
          future: _proofs,
          builder: (context, snapshot) => StudentStack(
            children: [
              StudentSectionTitle(tr(context, 'My proofs', 'मेरे प्रमाण')),
              WholeWordsText(
                tr(
                  context,
                  'The marketing-use consent is in Profile.',
                  'मार्केटिंग उपयोग की सहमति प्रोफ़ाइल में है।',
                ),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              ?_proofsPart(snapshot),
            ],
          ),
        ),
      ],
    );
  }

  /// The referral code once the server has given one: "Your referral
  /// code" as the caption, the code as the h2 (selectable, to copy it),
  /// the counts, then Copy link and Share as text buttons that wrap at
  /// large text. Nothing (null) until then.
  Widget? _referralPart(Map<String, dynamic>? data) {
    final code = data?['code'];
    if (code == null) return null;
    final link = data?['link'];
    final counts = data?['referrals'];
    final text = Theme.of(context).textTheme;
    return StudentStack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WholeWordsText(
              tr(context, 'Your referral code', 'आपका रेफ़रल कोड'),
              style: text.labelSmall,
            ),
            const SizedBox(height: RvmSpacing.xs),
            Semantics(
              header: true,
              child: HeadlineText('$code', style: text.headlineSmall),
            ),
          ],
        ),
        if (counts is Map)
          StudentParagraph(
            '${tr(context, 'Joined', 'जुड़े')}: ${counts['joined'] ?? 0} · '
            '${tr(context, 'Rewarded', 'इनाम')}: ${counts['rewarded'] ?? 0}',
          ),
        if (link != null)
          Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: RvmSpacing.xs,
            children: [
              TextButton.icon(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: '$link')),
                icon: const Icon(Icons.copy_rounded),
                label: WholeWordsText(
                  tr(context, 'Copy link', 'लिंक कॉपी करें'),
                ),
              ),
              TextButton.icon(
                onPressed: () => _shareReferral('$code', '$link'),
                icon: const Icon(Icons.share_rounded),
                label: WholeWordsText(tr(context, 'Share', 'साझा करें')),
              ),
            ],
          ),
      ],
    );
  }

  /// The payout account: a grey block while it loads, its own error with
  /// Try again, or one row (the account, or that there is none yet, and
  /// its state) with Add or Change at its end.
  Widget _payoutPart(AsyncSnapshot<(Map<String, dynamic>?, Failure?)> s) {
    if (s.connectionState == ConnectionState.waiting) return const _PartBlock();
    final (data, failure) = s.data ?? (null, null);
    if (failure != null) {
      return StudentSectionError(failure: failure, onRetry: _reloadPayout);
    }
    final account = data?['account'];
    final row = account is Map ? account : null;
    return StudentListCard(
      children: [
        StudentListRow(
          title: row == null
              ? tr(context, 'No account yet.', 'अभी कोई खाता नहीं।')
              : '${row['kind'] == 'upi' ? 'UPI' : tr(context, 'Bank', 'बैंक')} · '
                    '${row['holder_name'] ?? ''} · ••••${row['last4'] ?? ''}',
          pill: row == null || '${row['status'] ?? ''}'.isEmpty
              ? null
              : StudentStatusPill('${row['status']}'),
          end: TextButton(
            onPressed: _setPayout,
            child: WholeWordsText(
              row == null
                  ? tr(context, 'Add', 'जोड़ें')
                  : tr(context, 'Change', 'बदलें'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  /// The proofs sent: a grey block while they load, their own error with
  /// Try again, or a row each (the company and the role, the centre's
  /// reason and the reward under them, the state as the pill). None sent
  /// leaves the part's heading and note only (null).
  Widget? _proofsPart(AsyncSnapshot<(Map<String, dynamic>?, Failure?)> s) {
    if (s.connectionState == ConnectionState.waiting) return const _PartBlock();
    final (data, failure) = s.data ?? (null, null);
    if (failure != null) {
      return StudentSectionError(failure: failure, onRetry: _reloadProofs);
    }
    final rows = (data?['proofs'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (rows.isEmpty) return null;
    String title(Map<String, dynamic> row) =>
        '${row['company_name'] ?? ''} · ${row['role'] ?? ''}';
    List<String> lines(Map<String, dynamic> row) => [
      if (row['reason'] != null) '${row['reason']}',
      if (row['reward'] is Map)
        '${tr(context, 'Reward', 'इनाम')}: '
            '${money((asMap(row['reward'])['amount_paise'] as num?)?.toInt() ?? 0)} · ${serverText(context, '${asMap(row['reward'])['status'] ?? ''}')}',
    ];
    final titles = rows.map(title).toList();
    final allLines = [for (final row in rows) ...lines(row)];
    return StudentListCard(
      children: [
        for (final (i, row) in rows.indexed)
          StudentListRow(
            title: title(row),
            lines: lines(row),
            pill: '${row['status'] ?? ''}'.isEmpty
                ? null
                : StudentStatusPill('${row['status']}'),
            showDivider: i < rows.length - 1,
            fitTitlesWith: titles,
            fitLinesWith: allLines,
          ),
      ],
    );
  }
}

/// A part's grey block while it loads (the card-sized `.sk.big`), read out
/// as "Loading".
class _PartBlock extends StatelessWidget {
  const _PartBlock();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.loading,
    child: const ExcludeSemantics(
      child: ShimmerBox(height: 88, radius: StudentRadii.card),
    ),
  );
}

/* ── Learning: classes, videos, scores, packs, quizzes (#9) ─────────────── */

class LearningPart {
  const LearningPart({this.data, this.failure});

  final Map<String, dynamic>? data;
  final Failure? failure;

  /// The server keeps this part switched off for this student.
  bool get isOff =>
      failure?.code == 'MODULE_OFF' || failure?.code == 'NOT_READY';
}

class LearningData {
  const LearningData({
    required this.classes,
    required this.videos,
    required this.scores,
    required this.packs,
    required this.dailyQuiz,
    required this.mockRoles,
  });

  final LearningPart classes;
  final LearningPart videos;
  final LearningPart scores;
  final LearningPart packs;
  final LearningPart dailyQuiz;
  final LearningPart mockRoles;

  List<LearningPart> get parts => [
    classes,
    videos,
    scores,
    packs,
    dailyQuiz,
    mockRoles,
  ];

  bool get anyAvailable => parts.any((p) => p.data != null);
  bool get allOff => parts.every((p) => p.isOff);

  Failure? get firstFailure {
    for (final part in parts) {
      final failure = part.failure;
      if (failure != null) return failure;
    }
    return null;
  }
}

class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key, this.embedded = false});

  /// Draws Learn as a tab body under the shell's app bar, with no Scaffold
  /// or app bar of its own.
  final bool embedded;

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  late Future<LearningData> _future = _load().observed();

  /// Each part is loaded on its own: the four switches (`online_classes`,
  /// `student_videos`, `test_scores`, `interview_prep`) and the stage gate are
  /// independent, so one part being off must not hide the others. Before
  /// this, one 503 `MODULE_OFF` turned the whole Learning tab into
  /// "Server problem".
  Future<LearningData> _load() async {
    final api = getIt<StudentApi>();
    final values = await Future.wait([
      _part(api.tryGetJsonResult('/v1/me/online-classes').observed()),
      _part(api.tryGetJsonResult('/v1/me/videos').observed()),
      _part(api.tryGetJsonResult('/v1/me/test-scores').observed()),
      _part(api.tryGetJsonResult('/v1/interview-packs').observed()),
      _part(api.tryGetJsonResult('/v1/quizzes/daily').observed()),
      _part(api.tryGetJsonResult('/v1/quizzes/mock/roles').observed()),
    ]);
    return LearningData(
      classes: values[0],
      videos: values[1],
      scores: values[2],
      packs: values[3],
      dailyQuiz: values[4],
      mockRoles: values[5],
    );
  }

  Future<void> _openPack(Map<String, dynamic> pack) async {
    final id = '${pack['id'] ?? ''}';
    if (id.isEmpty) return;
    final reply = await getIt<StudentApi>().tryGetJson(
      '/v1/interview-packs/$id/file',
    );
    if (!mounted) return;
    final url = Uri.tryParse('${reply?['url'] ?? ''}');
    if (url == null) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      showFailureSnackBar(context, const UnknownFailure());
    }
  }

  Future<LearningPart> _part(
    Future<(Map<String, dynamic>?, Failure?)> call,
  ) async {
    final (data, failure) = await call;
    return LearningPart(data: data, failure: failure);
  }

  void _reload() => setState(() {
    _future = _load().observed();
  });

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<LearningData>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final error = snapshot.error;
        final (String state, Widget shown) = switch (snapshot) {
          _ when snapshot.connectionState == ConnectionState.waiting => (
            'loading',
            const SkeletonList(count: 4),
          ),
          _ when snapshot.hasError => (
            'failure',
            StudentErrorState(
              failure: error is Failure ? error : const UnknownFailure(),
              onRetry: _reload,
            ),
          ),
          _ when data != null && !data.anyAvailable => _closed(data),
          _ => ('learning', _content(data!)),
        };
        return StudentReveal(stateKey: state, child: shown);
      },
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Learning', 'लर्निंग'))),
      body: body,
    );
  }

  /// No part could be read: every part off (or nothing said why) is the
  /// empty state with Check again, any other refusal the error state.
  (String, Widget) _closed(LearningData data) {
    final failure = data.firstFailure;
    if (data.allOff || failure == null) {
      return (
        'off',
        StudentEmptyState(
          icon: Icons.lock_clock_rounded,
          title: tr(
            context,
            'Learning is not open yet',
            'लर्निंग अभी खुली नहीं है',
          ),
          message: tr(
            context,
            'Your centre opens classes, videos and tests for pilot students. Check again later.',
            'आपका सेंटर पायलट छात्रों के लिए क्लास, वीडियो और टेस्ट खोलता है। बाद में फिर देखें।',
          ),
          // The outline pill at the medium size, as Jobs asks again.
          action: OutlinedButton(
            style: StudentButtonStyles.outline(
              context,
              size: StudentButtonSize.md,
              expand: false,
            ),
            onPressed: _reload,
            child: WholeWordsText(
              tr(context, 'Check again', 'फिर देखें'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return ('failure', StudentErrorState(failure: failure, onRetry: _reload));
  }

  /// The parts in today's order, each its title (h3) over its rows in one
  /// card: the online classes, the videos, the test scores, the interview
  /// packs, the quiz of the day and the mock interview. A part the server
  /// keeps off is left out; a part that could not be read says why under
  /// its title, with Try again; an empty one is left out.
  Widget _content(LearningData data) {
    final classes = data.classes.data;
    final videos = data.videos.data;
    final scores = data.scores.data;
    final packs = data.packs.data;
    final dailyQuiz = data.dailyQuiz.data;
    final mockRoles = data.mockRoles.data;
    final noPrep = packs == null && dailyQuiz == null && mockRoles == null;
    return StudentPageBody(
      children: [
        if (classes != null)
          ?_classesPart(classes)
        else if (!data.classes.isOff)
          _noticePart(
            tr(context, 'Online classes', 'ऑनलाइन क्लास'),
            data.classes,
          ),
        if (videos != null)
          ?_videosPart(videos)
        else if (!data.videos.isOff)
          _noticePart(tr(context, 'Videos', 'वीडियो'), data.videos),
        if (scores != null)
          _scoresPart(scores)
        else if (!data.scores.isOff)
          _noticePart(tr(context, 'Test scores', 'टेस्ट स्कोर'), data.scores),
        if (packs != null) ?_packsPart(packs),
        if (dailyQuiz != null) _dailyQuizPart(dailyQuiz),
        if (mockRoles != null) ?_mockPart(mockRoles),
        if (noPrep && !data.packs.isOff)
          _noticePart(
            tr(context, 'Interview packs', 'इंटरव्यू पैक'),
            data.packs,
          ),
      ],
    );
  }

  /// A part: its title (h3) over its rows in one card.
  Widget _section(String heading, List<Widget> rows) => StudentStack(
    children: [
      StudentSectionTitle(heading),
      StudentListCard(children: rows),
    ],
  );

  /// The online classes: the batch and the day, the hours and the state
  /// under them, a fee hold as its pill (the plain one, as a locked
  /// video's reason: one look for both fee holds; crimson is kept for
  /// errors and what was missed); Join (the dark pill with its camera) at
  /// the end when the class can be joined, or Pay fees when the fees hold
  /// it.
  Widget? _classesPart(Map<String, dynamic> classes) {
    final rows = (classes['classes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (rows.isEmpty) return null;
    String title(Map<String, dynamic> item) =>
        '${item['batch_name'] ?? ''} · ${dateText(item['date']?.toString())}';
    String line(Map<String, dynamic> item) =>
        '${item['start'] ?? ''}–${item['end'] ?? ''} · ${serverText(context, '${item['status'] ?? ''}')}';
    return _section(tr(context, 'Online classes', 'ऑनलाइन क्लास'), [
      for (final (i, item) in rows.indexed)
        _classRow(
          item,
          title: title(item),
          line: line(item),
          showDivider: i < rows.length - 1,
          titles: rows.map(title),
          lines: rows.map(line),
        ),
    ]);
  }

  Widget _classRow(
    Map<String, dynamic> item, {
    required String title,
    required String line,
    required bool showDivider,
    required Iterable<String> titles,
    required Iterable<String> lines,
  }) {
    final canJoin = item['can_join'] == true && item['link'] != null;
    final feeHold = '${item['reason'] ?? ''}' == 'fee_hold';
    final Widget? end;
    if (canJoin) {
      end = FilledButton.icon(
        style: StudentButtonStyles.dark(
          context,
          size: StudentButtonSize.md,
          expand: false,
        ),
        onPressed: () => launchUrl(Uri.parse('${item['link']}')),
        icon: const Icon(Icons.videocam_rounded),
        label: WholeWordsText(
          tr(context, 'Join', 'जुड़ें'),
          textAlign: TextAlign.center,
        ),
      );
    } else if (feeHold) {
      end = TextButton(
        onPressed: () => context.push(Routes.fees),
        child: WholeWordsText(
          tr(context, 'Pay fees', 'फीस जमा करें'),
          textAlign: TextAlign.center,
        ),
      );
    } else {
      end = null;
    }
    return StudentListRow(
      title: title,
      lines: [line],
      pill: feeHold
          ? StudentPill(
              label: tr(context, 'Fees are on hold.', 'फीस होल्ड पर है।'),
            )
          : null,
      end: end,
      showDivider: showDivider,
      fitTitlesWith: titles,
      fitLinesWith: lines,
    );
  }

  /// The recorded videos: each its title and the views left, a lock's
  /// reason as its pill; a tap asks before a counted play, then plays it,
  /// and the list is read again after.
  Widget? _videosPart(Map<String, dynamic> videos) {
    final rows = (videos['videos'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (rows.isEmpty) return null;
    String title(Map<String, dynamic> video) => '${video['title'] ?? ''}';
    String line(Map<String, dynamic> video) {
      final views =
          '${tr(context, 'Views left', 'बचे व्यू')}: ${video['views_left'] ?? 0}';
      final accessEnd = _mediumDate(context, video['access_ends_on']);
      return accessEnd.isEmpty
          ? views
          : '$views · ${tr(context, 'Open till $accessEnd', '$accessEnd तक खुला')}';
    }
    return _section(tr(context, 'Videos', 'वीडियो'), [
      for (final (i, video) in rows.indexed)
        StudentListRow(
          title: title(video),
          lines: [line(video)],
          pill: video['locked_reason'] == null
              ? null
              : StudentPill(
                  label: serverText(context, '${video['locked_reason']}'),
                ),
          onTap: () => _play(video),
          showDivider: i < rows.length - 1,
          fitTitlesWith: rows.map(title),
          fitLinesWith: rows.map(line),
        ),
    ]);
  }

  String _mediumDate(BuildContext context, Object? raw) {
    final parsed = DateTime.tryParse('${raw ?? ''}');
    if (parsed == null) return '';
    return MaterialLocalizations.of(context).formatMediumDate(parsed);
  }

  Future<void> _play(Map<String, dynamic> video) async {
    if (!await confirmCountedPlay(context, video)) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => VideoPlaybackScreen(video: video)),
    );
    if (mounted) _reload();
  }

  /// The test scores: the overall share, then each course and each test,
  /// one row each.
  Widget _scoresPart(Map<String, dynamic> scores) {
    String testsLabel(Map<String, dynamic> row) {
      final done = row['tests_taken'];
      final total = row['tests_planned'];
      if (done is num && total is num) {
        return '${done.toInt()} ${tr(context, 'of', 'में से')} '
            '${total.toInt()} ${tr(context, 'tests', 'टेस्ट')}';
      }
      return '${(done ?? row['tests']) ?? 0} ${tr(context, 'tests', 'टेस्ट')}';
    }

    final planned = scores['tests_planned'];
    final taken = scores['tests_taken'];
    final titles = [
      [
        '${tr(context, 'Overall', 'कुल')}: ${scores['overall_pct'] ?? 0}%',
        if (taken is num && planned is num)
          tr(
            context,
            '$taken of $planned tests',
            '$planned में से $taken टेस्ट',
          ),
      ].join(' · '),
      for (final course
          in (scores['courses'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>())
        '${course['name'] ?? ''} · ${course['score_pct'] ?? 0}%'
            ' · ${testsLabel(course)}',
      for (final test
          in (scores['tests'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>())
        '${test['module_name'] ?? ''} · ${test['marks'] ?? 0}/${test['max_marks'] ?? 0}',
      for (final test
          in (scores['upcoming'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>())
        tr(
          context,
          'Coming up: ${test['module_name'] ?? ''}',
          'आने वाला: ${test['module_name'] ?? ''}',
        ),
    ];
    return _section(tr(context, 'Test scores', 'टेस्ट स्कोर'), [
      for (final (i, title) in titles.indexed)
        StudentListRow(
          title: title,
          showDivider: i < titles.length - 1,
          fitTitlesWith: titles,
        ),
    ]);
  }

  /// The interview packs: each role's packs as rows that open the PDF.
  Widget? _packsPart(Map<String, dynamic> packs) {
    final rows = [
      for (final role
          in (packs['roles'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>())
        for (final pack
            in (role['packs'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>())
          (title: '${role['name'] ?? ''} · ${pack['title'] ?? ''}', pack: pack),
    ];
    if (rows.isEmpty) return null;
    return _section(tr(context, 'Interview packs', 'इंटरव्यू पैक'), [
      for (final (i, row) in rows.indexed)
        StudentListRow(
          title: row.title,
          onTap: () => _openPack(row.pack),
          showDivider: i < rows.length - 1,
          fitTitlesWith: rows.map((row) => row.title),
        ),
    ]);
  }

  /// The quiz of the day: one row, which opens the quiz when there is one.
  Widget _dailyQuizPart(Map<String, dynamic> dailyQuiz) {
    final available = dailyQuiz['available'] == true;
    final title = !available
        ? tr(context, 'No quiz today.', 'आज कोई क्विज़ नहीं।')
        : dailyQuiz['answered'] == true
        ? '${tr(context, 'Answered', 'जवाब दिया')} · ${tr(context, 'Score', 'स्कोर')}: '
              '${dailyQuiz['score'] ?? 0}/${dailyQuiz['max_score'] ?? 0}'
        : tr(context, 'Answer today\'s quiz', 'आज की क्विज़ के जवाब दें');
    return _section(tr(context, 'Quiz of the day', 'आज की क्विज़'), [
      StudentListRow(
        title: title,
        onTap: available
            ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DailyQuizScreen(quiz: dailyQuiz),
                ),
              )
            : null,
      ),
    ]);
  }

  /// The mock interview: a row per role, which starts its timed quiz.
  Widget? _mockPart(Map<String, dynamic> mockRoles) {
    final roles = (mockRoles['roles'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (roles.isEmpty) return null;
    String name(Map<String, dynamic> role) => '${role['name'] ?? ''}';
    String facts(Map<String, dynamic> role) {
      final questions = role['question_count'];
      final minutes = role['minutes'];
      final attempts = role['attempts'];
      final last = asMap(role['last_attempt']);
      return [
        if (questions is num)
          tr(
            context,
            '${questions.toInt()} questions',
            '${questions.toInt()} सवाल',
          ),
        if (minutes is num)
          tr(context, '${minutes.toInt()} min', '${minutes.toInt()} मिनट'),
        if (attempts is num && attempts > 0)
          tr(
            context,
            '${attempts.toInt()} attempt${attempts == 1 ? '' : 's'}',
            '${attempts.toInt()} बार',
          ),
        if (last['score'] is num && last['max_score'] is num)
          tr(
            context,
            'Last: ${(last['score'] as num).toInt()} of ${(last['max_score'] as num).toInt()}',
            'पिछला: ${(last['score'] as num).toInt()} में से ${(last['max_score'] as num).toInt()}',
          ),
      ].join(' · ');
    }

    return _section(tr(context, 'Mock interview', 'मॉक इंटरव्यू'), [
      for (final (i, role) in roles.indexed)
        StudentListRow(
          title: name(role),
          lines: [if (facts(role).isNotEmpty) facts(role)],
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => MockQuizScreen(role: role))),
          showDivider: i < roles.length - 1,
          fitTitlesWith: roles.map(name),
        ),
    ]);
  }

  /// A part that could not be read: its title, then why in a row with Try
  /// again at its end: the dark pill at the medium size, as every error's,
  /// or, when the server's answer is about the student (not a registered
  /// student yet, not linked yet) and a retry now cannot change it, the
  /// text button, as before the template pass.
  Widget _noticePart(String heading, LearningPart part) {
    final failure = part.failure;
    final aboutStudent =
        failure?.code == 'NOT_ELIGIBLE' || failure?.code == 'NOT_LINKED';
    final again = WholeWordsText(
      tr(context, 'Try again', 'फिर कोशिश करें'),
      textAlign: TextAlign.center,
    );
    final text = failure?.code == 'NOT_ELIGIBLE'
        ? tr(
            context,
            'Interview prep opens once you are a registered student.',
            'इंटरव्यू तैयारी पंजीकृत छात्र बनने पर खुलती है।',
          )
        : failure?.code == 'NOT_LINKED'
        ? tr(
            context,
            'Link your account to your admission first.',
            'पहले अपना खाता अपने प्रवेश से जोड़ें।',
          )
        : failure == null
        ? ''
        : failureLine(failure, context.l10n);
    return _section(heading, [
      StudentListRow(
        lines: [text],
        end: aboutStudent
            ? TextButton(onPressed: _reload, child: again)
            : FilledButton.icon(
                style: StudentButtonStyles.dark(
                  context,
                  size: StudentButtonSize.md,
                  expand: false,
                ),
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded),
                label: again,
              ),
      ),
    ]);
  }
}

/* ── Pack 03 community screens (standalone) ────────────────────────────── */

/// Pack 03 `student.community_new_post` as its own screen: ask a question,
/// share a post, start a poll or add one photo in one of the student's
/// groups. Only the student's groups are offered. A photo goes to
/// `/v1/community/media` first (one JPEG or PNG, 5 MB at most) and its id
/// is sent with the post (contract 0.42.0).
class CommunityNewPostScreen extends StatefulWidget {
  const CommunityNewPostScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  final String groupId;
  final String groupName;

  @override
  State<CommunityNewPostScreen> createState() => _CommunityNewPostScreenState();
}

class _CommunityNewPostScreenState extends State<CommunityNewPostScreen> {
  final _body = TextEditingController();
  final _options = <TextEditingController>[
    TextEditingController(),
    TextEditingController(),
  ];
  String _kind = 'question';
  late String _groupId = widget.groupId;
  late String _groupName = widget.groupName;
  List<(String, String)> _groups = const [];
  bool _sending = false;
  bool _uploading = false;
  String? _mediaId;
  String? _mediaPath;

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  @override
  void dispose() {
    _body.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  Future<void> _loadGroups() async {
    final (json, failure) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/community/groups',
    );
    if (!mounted || failure != null) return;
    final groups = [
      for (final row in asList(json?['groups']))
        (asString(asMap(row)['id']), asString(asMap(row)['name'])),
    ];
    setState(() {
      _groups = groups;
      if (groups.isNotEmpty && !groups.any((g) => g.$1 == _groupId)) {
        _groupId = groups.first.$1;
        _groupName = groups.first.$2;
      }
    });
  }

  bool get _isPoll => _kind == 'poll';

  List<String> get _pollOptions => [
    for (final controller in _options)
      if (controller.text.trim().isNotEmpty) controller.text.trim(),
  ];

  bool get _canPost =>
      _body.text.trim().isNotEmpty && (!_isPoll || _pollOptions.length >= 2);

  /// One photo, camera or gallery (Pack 03 item 44), uploaded as a JPEG or
  /// PNG (5 MB at most) to `/v1/community/media` (contract 0.42.0); the
  /// returned id is sent as the post's `media_id`.
  Future<void> _pickPhoto() async {
    if (_uploading) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(tr(context, 'Take a photo', 'फ़ोटो खींचें')),
              onTap: () => Navigator.of(sheet).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(
                tr(context, 'Choose from gallery', 'गैलरी से चुनें'),
              ),
              onTap: () => Navigator.of(sheet).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 88,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                context,
                'The camera could not open. Try the gallery.',
                'कैमरा नहीं खुल सका। गैलरी से कोशिश करें।',
              ),
            ),
          ),
        );
      }
      return;
    }
    if (picked == null || !mounted) return;
    final path = picked.path;
    final name = picked.name.toLowerCase();
    final isImage = [name, path.toLowerCase()].any(
      (value) => value.endsWith('.jpg') ||
          value.endsWith('.jpeg') ||
          value.endsWith('.png'),
    );
    if (!isImage) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Choose a JPEG or PNG photo.',
              'JPEG या PNG फ़ोटो चुनें।',
            ),
          ),
        ),
      );
      return;
    }
    final size = await File(path).length();
    if (!mounted) return;
    if (size > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'The photo is larger than 5 MB. Choose a smaller one.',
              'फ़ोटो 5 MB से बड़ी है। छोटी फ़ोटो चुनें।',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _uploading = true);
    try {
      final (json, failure) = await getIt<StudentApi>().tryUploadMultipart(
        path: '/v1/community/media',
        fields: const {},
        filePath: path,
      );
      if (!mounted) return;
      if (failure != null || json == null) {
        showFailureSnackBar(context, failure ?? const UnknownFailure());
        return;
      }
      final id = asString(json['id']);
      if (id.isEmpty) {
        showFailureSnackBar(context, const UnknownFailure());
        return;
      }
      setState(() {
        _mediaId = id;
        _mediaPath = path;
      });
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _removePhoto() {
    setState(() {
      _mediaId = null;
      _mediaPath = null;
    });
  }

  Future<void> _send() async {
    if (!_canPost || _sending) return;
    setState(() => _sending = true);
    try {
      final poll = _pollOptions;
      final (_, failure) = await getIt<StudentApi>()
          .tryPostJson('/v1/community/groups/$_groupId/posts', {
            'body': _body.text.trim(),
            if (_isPoll) 'poll_options': poll,
            if (_mediaId != null) 'media_id': _mediaId,
          });
      if (!mounted) return;
      if (failure != null) {
        showFailureSnackBar(context, failure);
        return;
      }
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'New post', 'नई पोस्ट'))),
      bottomNavigationBar: StudentBottomAction(
        child: StudentFadeButton(
          onPressed: _canPost && !_sending ? _send : null,
          busy: _sending,
          icon: Icons.send_rounded,
          child: Text(tr(context, 'Post', 'पोस्ट')),
        ),
      ),
      body: StudentPageBody(
        children: [
          if (_groups.length > 1)
            StudentField(
              label: tr(context, 'Group', 'समूह'),
              child: DropdownButtonFormField<String>(
                initialValue: _groupId,
                isExpanded: true,
                itemHeight: null,
                items: [
                  for (final group in _groups)
                    DropdownMenuItem(
                      value: group.$1,
                      child: WholeWordsText(group.$2),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  final picked = _groups.firstWhere((g) => g.$1 == value);
                  setState(() {
                    _groupId = picked.$1;
                    _groupName = picked.$2;
                  });
                },
              ),
            )
          else
            Text(_groupName, style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: RvmSpacing.sm,
            runSpacing: RvmSpacing.xs,
            children: [
              for (final kind in const [
                ('question', 'Question', 'सवाल'),
                ('post', 'Post', 'पोस्ट'),
                ('poll', 'Poll', 'पोल'),
              ])
                ChoiceChip(
                  selected: _kind == kind.$1,
                  onSelected: (_) => setState(() {
                    _kind = kind.$1;
                    if (_isPoll && _options.length < 2) {
                      _options.add(TextEditingController());
                    }
                  }),
                  label: Text(tr(context, kind.$2, kind.$3)),
                ),
            ],
          ),
          StudentField(
            label: tr(context, 'Write here', 'यहाँ लिखें'),
            child: TextField(
              controller: _body,
              minLines: 5,
              maxLines: 10,
              maxLength: 1000,
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_mediaPath != null)
            Stack(
              alignment: AlignmentDirectional.topEnd,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(StudentRadii.md),
                  child: Image.file(
                    File(_mediaPath!),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => Container(
                      height: 120,
                      alignment: Alignment.center,
                      color: context.palette.surface2,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: context.palette.fg2,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(RvmSpacing.xs),
                  child: IconButton.filledTonal(
                    tooltip: tr(context, 'Remove photo', 'फ़ोटो हटाएँ'),
                    onPressed: _removePhoto,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: _uploading ? null : _pickPhoto,
                icon: _uploading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(tr(context, 'Add a photo', 'फ़ोटो जोड़ें')),
              ),
            ),
          if (_isPoll) ...[
            for (var i = 0; i < _options.length; i++)
              StudentField(
                label: '${tr(context, 'Option', 'विकल्प')} ${i + 1}',
                child: TextField(
                  controller: _options[i],
                  onChanged: (_) => setState(() {}),
                ),
              ),
            if (_options.length < 4)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _options.add(TextEditingController())),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(tr(context, 'Add an option', 'विकल्प जोड़ें')),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Pack 03 `student.community_post` as its own screen: one post with its
/// photo, comments (reusing the same comments section and comment box), the
/// post's poll and counts, React, Share, Report or Undo report, and a
/// comment box that writes through the real endpoint. A moderator also gets
/// Hide, Restore and Warn here when the post carries `can_moderate`.
class CommunityPostScreen extends StatefulWidget {
  const CommunityPostScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.post,
  });

  final String groupId;
  final String groupName;
  final Map<String, dynamic> post;

  @override
  State<CommunityPostScreen> createState() => _CommunityPostScreenState();
}

class _CommunityPostScreenState extends State<CommunityPostScreen> {
  late Map<String, dynamic> _post = widget.post;

  String get _postId => '${_post['id']}';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// The post from its own route (contract 0.42.0), falling back to the
  /// group's feed while a server without it answers.
  Future<void> _reload() async {
    final (one, failure) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/community/posts/$_postId',
    );
    if (!mounted) return;
    if (failure == null && one != null) {
      setState(() => _post = one);
      return;
    }
    final (json, feedFailure) = await getIt<StudentApi>().tryGetJsonResult(
      '/v1/community/groups/${widget.groupId}/posts',
    );
    if (!mounted) return;
    if (feedFailure != null) {
      if (failure != null) showFailureSnackBar(context, feedFailure);
      return;
    }
    final found = [
      for (final row in asList(json?['posts']))
        if (asString(asMap(row)['id']) == _postId) asMap(row),
    ];
    if (found.isNotEmpty) setState(() => _post = found.first);
  }

  Future<void> _react() async {
    final failure = _post['reacted'] == true
        ? (await getIt<StudentApi>().tryDeletePath(
            '/v1/community/posts/$_postId/reaction',
          )).$2
        : (await getIt<StudentApi>().tryPutJson(
            '/v1/community/posts/$_postId/reaction',
          )).$2;
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _reload();
  }

  Future<void> _vote(Map<String, dynamic> post, String optionId) async {
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/$_postId/vote',
      {'option_id': optionId},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _reload();
  }

  Future<void> _report() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => ModuleDialog(
        title: tr(context, 'Report post', 'पोस्ट रिपोर्ट करें'),
        cancel: tr(context, 'Cancel', 'रद्द'),
        confirm: tr(context, 'Report', 'रिपोर्ट'),
        children: [
          TextField(
            controller: reason,
            decoration: InputDecoration(
              hintText: tr(context, 'Why?', 'क्यों?'),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/$_postId/report',
      {'reason': reason.text.trim()},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'Reported.', 'रिपोर्ट कर दिया।'))),
    );
    await _reload();
  }

  Future<void> _undoReport() async {
    final (_, failure) = await getIt<StudentApi>().tryDeletePath(
      '/v1/community/posts/$_postId/report',
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _reload();
  }

  Future<void> _share() async {
    final (json, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/posts/$_postId/share',
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    final link = '${json?['url'] ?? json?['path'] ?? ''}'.trim();
    if (link.isEmpty) {
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        text: tr(
          context,
          'A post from my RVM group: $link',
          'मेरे RVM समूह की एक पोस्ट: $link',
        ),
        subject: tr(context, 'RVM Community post', 'RVM समुदाय पोस्ट'),
      ),
    );
  }

  Future<void> _moderate(String action, {bool askReason = false}) async {
    String reason = '';
    if (askReason) {
      final controller = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => ModuleDialog(
          title: action == 'hide'
              ? tr(context, 'Hide post', 'पोस्ट छिपाएँ')
              : tr(context, 'Warn member', 'सदस्य को चेतावनी'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Send', 'भेजें'),
          children: [TextField(controller: controller)],
        ),
      );
      if (ok != true) return;
      reason = controller.text.trim();
    }
    final path = action == 'warn'
        ? '/v1/community/mod/members/${_post['author_account_id']}/warn'
        : '/v1/community/mod/posts/$_postId/$action';
    final (_, failure) = await getIt<StudentApi>().tryPostJson(path, {
      if (reason.isNotEmpty) 'reason': reason,
      if (action == 'warn') 'post_id': _postId,
    });
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.groupName)),
      body: StudentPageBody(
        children: [
          _PostCard(
            post: _post,
            onOpen: () {},
            onReact: _react,
            onReport: _post['mine'] == true || _post['my_report'] == true
                ? null
                : _report,
            onVote: _vote,
            onShare: _share,
            onUndoReport: _post['my_report'] == true ? _undoReport : null,
            onHide: _post['can_moderate'] == true && _post['hidden'] != true
                ? () => _moderate('hide', askReason: true)
                : null,
            onRestore: _post['can_moderate'] == true && _post['hidden'] == true
                ? () => _moderate('restore')
                : null,
            onWarn:
                _post['can_moderate'] == true &&
                    '${_post['author_account_id'] ?? ''}'.isNotEmpty
                ? () => _moderate('warn', askReason: true)
                : null,
          ),
          _PostComments(postId: _postId, embedded: true),
        ],
      ),
    );
  }
}

/// A post opened from a link (Pack 03 item 45): either a share token
/// (`GET /v1/community/shared/{token}`) or a post id (`GET
/// /v1/community/posts/{id}`). The server only answers a signed-in member of
/// the post's group; the screen then draws the same post screen the feed uses.
class CommunityPostLinkScreen extends StatefulWidget {
  const CommunityPostLinkScreen({super.key, this.postId, this.token});

  final String? postId;
  final String? token;

  @override
  State<CommunityPostLinkScreen> createState() =>
      _CommunityPostLinkScreenState();
}

class _CommunityPostLinkScreenState extends State<CommunityPostLinkScreen> {
  bool _loading = true;
  Failure? _failure;
  Map<String, dynamic>? _post;
  String _groupName = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    final api = getIt<StudentApi>();
    final token = (widget.token ?? '').trim();
    final postId = (widget.postId ?? '').trim();
    if (token.isEmpty && postId.isEmpty) {
      setState(() {
        _loading = false;
        _failure = const UnknownFailure();
      });
      return;
    }
    final path = token.isNotEmpty
        ? '/v1/community/shared/${Uri.encodeComponent(token)}'
        : '/v1/community/posts/${Uri.encodeComponent(postId)}';
    final (json, failure) = await api.tryGetJsonResult(path);
    if (!mounted) return;
    if (failure != null || json == null) {
      setState(() {
        _loading = false;
        _failure = failure ?? const UnknownFailure();
      });
      return;
    }
    final post = asMap(json);
    final groupId = asString(post['group_id']);
    var groupName = '';
    if (groupId.isNotEmpty) {
      final (groups, _) = await api.tryGetJsonResult('/v1/community/groups');
      for (final row in asList(groups?['groups'])) {
        final group = asMap(row);
        if (asString(group['id']) == groupId) {
          groupName = asString(group['name']);
          break;
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _post = post;
      _groupName = groupName.isNotEmpty
          ? groupName
          : tr(context, 'Community', 'समुदाय');
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(tr(context, 'Community', 'समुदाय'))),
        body: const StudentPageBody(children: [SkeletonList(count: 3)]),
      );
    }
    final post = _post;
    if (post == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr(context, 'Community', 'समुदाय'))),
        body: StudentErrorState(
          failure: _failure ?? const UnknownFailure(),
          onRetry: _load,
        ),
      );
    }
    return CommunityPostScreen(
      groupId: asString(post['group_id']),
      groupName: _groupName,
      post: post,
    );
  }
}
