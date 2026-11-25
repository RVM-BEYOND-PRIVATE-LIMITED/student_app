import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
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

/// A screen's one main action pinned under its content, in the page
/// colour, with the list's 24 px sides. It sits in the Scaffold's bottom
/// slot, so the list ends above it and no row hides under it; an open
/// keyboard covers it instead of lifting it over the content.
///
/// Placement's Proof keeps it until Placement gets its template pass;
/// Complaints and a community group hold theirs in StudentBottomAction,
/// with the template's 20 px sides.
class _MainActionBar extends StatelessWidget {
  const _MainActionBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(
      RvmSpacing.lg,
      RvmSpacing.sm,
      RvmSpacing.lg,
      RvmSpacing.md,
    ),
    child: child,
  );
}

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
      appBar: AppBar(title: Text(tr(context, 'Complaints', 'शिकायतें'))),
      // The screen's one main action, full width under the list (rvm-ds@1
      // has no floating button), so it stays in reach and covers no row.
      bottomNavigationBar: StudentBottomAction(
        child: StudentFadeButton(
          onPressed: _raise,
          icon: Icons.add_rounded,
          child: Text(tr(context, 'New', 'नई')),
        ),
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
  const CommunityScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ApiListScreen(
      title: tr(context, 'Community', 'समुदाय'),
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
                      builder: (_) => _GroupPosts(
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
class _GroupPosts extends StatefulWidget {
  const _GroupPosts({required this.groupId, required this.name});
  final String groupId;
  final String name;
  @override
  State<_GroupPosts> createState() => _GroupPostsState();
}

class _GroupPostsState extends State<_GroupPosts> {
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
    final body = TextEditingController();
    final options = [TextEditingController(), TextEditingController()];
    var withPoll = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => ModuleDialog(
          title: tr(context, 'New post', 'नई पोस्ट'),
          cancel: tr(context, 'Cancel', 'रद्द'),
          confirm: tr(context, 'Post', 'पोस्ट'),
          children: [
            StudentField(
              label: tr(context, 'Post', 'पोस्ट'),
              child: TextField(controller: body, minLines: 2, maxLines: 5),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(context, 'Add a poll', 'पोल जोड़ें')),
              value: withPoll,
              onChanged: (value) => setDialog(() => withPoll = value),
            ),
            if (withPoll)
              for (var i = 0; i < options.length; i++)
                StudentField(
                  label: '${tr(context, 'Option', 'विकल्प')} ${i + 1}',
                  child: TextField(controller: options[i]),
                ),
            if (withPoll && options.length < 6)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () =>
                      setDialog(() => options.add(TextEditingController())),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(tr(context, 'Add option', 'विकल्प जोड़ें')),
                ),
              ),
          ],
        ),
      ),
    );
    if (ok != true || body.text.trim().isEmpty) return;
    final poll = options
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();
    if (withPoll && poll.length < 2) {
      if (!mounted) return;
      showFailureSnackBar(context, const UnknownFailure());
      return;
    }
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/community/groups/${widget.groupId}/posts',
      {'body': body.text.trim(), if (withPoll) 'poll_options': poll},
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    await _load();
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: StudentTheme.sheetAnimation(context),
      builder: (_) => _PostComments(postId: '${post['id']}'),
    );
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.name)),
      // The group's one main action, full width under the posts.
      bottomNavigationBar: StudentBottomAction(
        child: StudentFadeButton(
          onPressed: _post,
          icon: Icons.add_rounded,
          child: Text(tr(context, 'New post', 'नई पोस्ट')),
        ),
      ),
      body: StudentReveal(stateKey: state, child: shown),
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
                  onReport: post['mine'] == true ? null : () => _report(post),
                  onVote: _vote,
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

/// One post as a card that opens its comments (it ends in a chevron, as
/// every card that opens something): the author, the post, its poll, and
/// the comment and reaction counts with React and Report at the end (under
/// them at large text).
class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.onOpen,
    required this.onReact,
    required this.onReport,
    required this.onVote,
  });

  final Map<String, dynamic> post;
  final VoidCallback onOpen;
  final VoidCallback onReact;

  /// Null for the student's own post.
  final VoidCallback? onReport;
  final Future<void> Function(Map<String, dynamic>, String) onVote;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ModuleCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholeWordsText('${post['author'] ?? ''}', style: text.labelMedium),
          const SizedBox(height: RvmSpacing.xs),
          WholeWordsText('${post['body'] ?? ''}', style: text.bodyLarge),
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
                IconButton(
                  tooltip: tr(context, 'Report', 'रिपोर्ट'),
                  onPressed: onReport,
                  icon: const Icon(Icons.flag_outlined, size: 18),
                ),
              ],
            ),
          ),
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
  const _PostComments({required this.postId});
  final String postId;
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
    return Padding(
      padding: _sheetPadding(context),
      child: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          final (data, failure) = snapshot.data ?? (null, null);
          // Grey blocks only while there are no comments to keep: a read
          // after a comment keeps them on screen until the new ones come,
          // and Try again shows the blocks, not the old refusal.
          if (data == null &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const _SheetSkeleton();
          }
          if (failure != null) {
            return SingleChildScrollView(
              child: StudentSectionError(
                failure: failure,
                onRetry: _reloadComments,
              ),
            );
          }
          final comments = (data?['comments'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          final bodies = [
            for (final comment in comments) '${comment['body'] ?? ''}',
          ];
          // Every part built at once, so the comment box is there at any
          // text size, under the comments.
          return SingleChildScrollView(
            child: Column(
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
            ),
          );
        },
      ),
    );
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
    setState(() {
      _future = _load().observed();
    });
  }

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
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SkeletonList(count: 4);
              }
              final (
                lectures,
                quizzes,
                visits,
                courses,
                branchesJson,
                failure,
              ) = snapshot.data ?? (null, null, null, null, null, null);
              if (failure != null) {
                return StudentErrorState(
                  failure: failure,
                  onRetry: () => setState(() {
                    _future = _load().observed();
                  }),
                );
              }
              final branches =
                  (branchesJson?['branches'] as List<dynamic>? ?? const [])
                      .whereType<Map<String, dynamic>>()
                      .toList();
              final courseRows =
                  ((courses ?? const <String, dynamic>{})['courses']
                              as List<dynamic>? ??
                          const [])
                      .whereType<Map<String, dynamic>>()
                      .toList();
              return Scaffold(
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: branches.isEmpty ? null : () => _book(branches),
                  icon: const Icon(Icons.event_available_rounded),
                  label: Text(tr(context, 'Book', 'बुक')),
                ),
                body: ListView(
                  padding: const EdgeInsets.all(RvmSpacing.lg),
                  children: [
                    _heading(
                      context,
                      tr(context, 'Free lectures', 'मुफ़्त लेक्चर'),
                    ),
                    for (final lecture
                        in ((lectures ?? const <String, dynamic>{})['lectures']
                                    as List<dynamic>? ??
                                const [])
                            .whereType<Map<String, dynamic>>())
                      ModuleCard(
                        onTap: () =>
                            openFreeLecture(FreeLecture.fromJson(lecture)),
                        child: Row(
                          children: [
                            const Icon(Icons.play_circle_outline_rounded),
                            const SizedBox(width: 12),
                            Expanded(child: Text('${lecture['title'] ?? ''}')),
                          ],
                        ),
                      ),
                    _heading(context, tr(context, 'Quizzes', 'क्विज़')),
                    for (final quiz
                        in ((quizzes ?? const <String, dynamic>{})['quizzes']
                                    as List<dynamic>? ??
                                const [])
                            .whereType<Map<String, dynamic>>())
                      ModuleCard(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => VisitorQuizScreen(
                              id: '${quiz['id']}',
                              title: '${quiz['title'] ?? ''}',
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.quiz_outlined),
                            const SizedBox(width: 12),
                            Expanded(child: Text('${quiz['title'] ?? ''}')),
                          ],
                        ),
                      ),
                    _heading(context, tr(context, 'Courses', 'कोर्स')),
                    for (final course in courseRows)
                      ModuleCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${course['name'] ?? ''}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                ),
                                Text(
                                  money(
                                    (course['price_paise'] as num?)?.toInt() ??
                                        0,
                                  ),
                                ),
                              ],
                            ),
                            if (course['summary'] != null)
                              Text(
                                '${course['summary']}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (course['duration'] != null)
                              Text(
                                '${course['duration']}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            for (final batch
                                in (course['next_batches'] as List<dynamic>? ??
                                        const [])
                                    .whereType<Map<String, dynamic>>())
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${batch['branch'] ?? ''} · ${dateText(batch['start_date']?.toString())}'
                                  ' · ${_days(batch['days'])}'
                                  '${batch['start_time'] == null ? '' : ' ${batch['start_time']}–${batch['end_time']}'}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: '${course['id'] ?? ''}'.isEmpty
                                    ? null
                                    : () => _joinCourse('${course['id']}'),
                                child: Text(tr(context, 'Join', 'जुड़ें')),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _heading(context, tr(context, 'My visits', 'मेरी विज़िट')),
                    for (final visit
                        in ((visits ?? const <String, dynamic>{})['visits']
                                    as List<dynamic>? ??
                                const [])
                            .whereType<Map<String, dynamic>>())
                      ModuleCard(
                        child: Text(
                          '${serverText(context, '${visit['kind'] ?? ''}')} · ${dateText(visit['preferred_at']?.toString())} · ${serverText(context, '${visit['status'] ?? ''}')}',
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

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

class PlacementScreen extends StatefulWidget {
  const PlacementScreen({super.key, this.openProof = false});

  /// Opened from a "You were selected" prompt: show the proof form once the
  /// module's gate is open.
  final bool openProof;

  @override
  State<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends State<PlacementScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _proofs = getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/placement-proofs')
      .observed();
  late Future<(Map<String, dynamic>?, Failure?)> _referral = _loadReferral()
      .observed();
  late Future<(Map<String, dynamic>?, Failure?)> _payout = getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/payout-account')
      .observed();

  /// The module's own answer, read from the referral route, decides whether
  /// Add and Proof may be offered. With `student_rewards` off the server
  /// answers 503 `MODULE_OFF` to every rewards route; before this the screen
  /// silently drew Add and Proof and every tap failed with "Server problem".
  bool _gateDone = false;
  bool _proofOpened = false;
  Failure? _gateFailure;

  bool get _moduleOff =>
      _gateFailure?.code == 'MODULE_OFF' || _gateFailure?.code == 'NOT_READY';

  Future<(Map<String, dynamic>?, Failure?)> _loadReferral() async {
    final (value, failure) = await getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/referral')
        .observed();
    if (mounted) {
      setState(() {
        _gateDone = true;
        _gateFailure = failure;
      });
      if (widget.openProof && !_proofOpened && failure == null) {
        _proofOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _sendProof();
        });
      }
    }
    return (value, failure);
  }

  void _reload() => setState(() {
    _gateDone = false;
    _gateFailure = null;
    _proofs = getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/placement-proofs')
        .observed();
    _referral = _loadReferral().observed();
    _payout = getIt<StudentApi>()
        .tryGetJsonResult('/v1/me/payout-account')
        .observed();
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
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr(context, 'Where rewards go', 'इनाम कहाँ जाएँ')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'upi', label: Text('UPI')),
                    ButtonSegment(value: 'bank', label: Text('Bank')),
                  ],
                  selected: {kind},
                  onSelectionChanged: (selection) =>
                      setDialogState(() => kind = selection.first),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: holder,
                  decoration: InputDecoration(
                    labelText: tr(
                      context,
                      'Account holder name',
                      'खाताधारक का नाम',
                    ),
                  ),
                ),
                if (kind == 'upi')
                  TextField(
                    controller: upi,
                    decoration: InputDecoration(
                      labelText: tr(context, 'UPI ID', 'UPI आईडी'),
                    ),
                  )
                else ...[
                  TextField(
                    controller: account,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Account number', 'खाता संख्या'),
                    ),
                  ),
                  TextField(
                    controller: ifsc,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: tr(context, 'IFSC', 'IFSC'),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'Cancel', 'रद्द')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'Save', 'सहेजें')),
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
    _reload();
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
        builder: (context, setDialog) => AlertDialog(
          title: Text(
            tr(context, 'Send placement proof', 'प्लेसमेंट प्रमाण भेजें'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: company,
                decoration: InputDecoration(
                  labelText: tr(context, 'Company', 'कंपनी'),
                ),
              ),
              TextField(
                controller: role,
                decoration: InputDecoration(
                  labelText: tr(context, 'Role', 'पद'),
                ),
              ),
              TextField(
                controller: salary,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'Monthly salary (₹)',
                    'मासिक वेतन (₹)',
                  ),
                ),
              ),
              TextField(
                controller: date,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'Joining date', 'जॉइनिंग तारीख'),
                  suffixIcon: const Icon(Icons.calendar_month_rounded),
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
              TextButton(
                onPressed: () async {
                  file = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                  );
                  if (file != null) setDialog(() {});
                },
                child: Text(
                  file == null
                      ? tr(context, 'Choose letter', 'पत्र चुनें')
                      : tr(context, 'Letter chosen', 'पत्र चुना गया'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'Cancel', 'रद्द')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'Send', 'भेजें')),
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
    _reload();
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
    return SecureScreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr(context, 'Placement and referral', 'प्लेसमेंट और रेफ़रल'),
          ),
        ),
        // The screen's one main action, full width under the list, once
        // the module is open (as the floating button was).
        bottomNavigationBar: _gateDone && gateFailure == null
            ? _MainActionBar(
                child: StudentFadeButton(
                  onPressed: _sendProof,
                  icon: Icons.upload_file_rounded,
                  child: Text(tr(context, 'Proof', 'प्रमाण')),
                ),
              )
            : null,
        body: gateFailure != null
            ? (_moduleOff
                  ? StudentEmptyState(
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
                      action: TextButton(
                        onPressed: _reload,
                        child: Text(tr(context, 'Check again', 'फिर देखें')),
                      ),
                    )
                  : StudentErrorState(failure: gateFailure, onRetry: _reload))
            : ListView(
                padding: const EdgeInsets.all(RvmSpacing.lg),
                children: [
                  FutureBuilder<(Map<String, dynamic>?, Failure?)>(
                    future: _referral,
                    builder: (context, snapshot) {
                      final data = snapshot.data?.$1;
                      final code = data?['code'];
                      final link = data?['link'];
                      if (code == null) return const SizedBox.shrink();
                      final counts = data?['referrals'];
                      return ModuleCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(
                                context,
                                'Your referral code',
                                'आपका रेफ़रल कोड',
                              ),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$code',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            if (counts is Map)
                              Text(
                                '${tr(context, 'Joined', 'जुड़े')}: ${counts['joined'] ?? 0} · '
                                '${tr(context, 'Rewarded', 'इनाम')}: ${counts['rewarded'] ?? 0}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (link != null)
                              Wrap(
                                spacing: 4,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => Clipboard.setData(
                                      ClipboardData(text: '$link'),
                                    ),
                                    icon: const Icon(Icons.copy_rounded),
                                    label: Text(
                                      tr(
                                        context,
                                        'Copy link',
                                        'लिंक कॉपी करें',
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _shareReferral('$code', '$link'),
                                    icon: const Icon(Icons.share_rounded),
                                    label: Text(
                                      tr(context, 'Share', 'साझा करें'),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: RvmSpacing.md),
                  Text(
                    tr(context, 'Payout account', 'भुगतान खाता'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  FutureBuilder<(Map<String, dynamic>?, Failure?)>(
                    future: _payout,
                    builder: (context, snapshot) {
                      final account = snapshot.data?.$1?['account'];
                      final row = account is Map ? account : null;
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ModuleCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      row == null
                                          ? tr(
                                              context,
                                              'No account yet.',
                                              'अभी कोई खाता नहीं।',
                                            )
                                          : '${row['kind'] == 'upi' ? 'UPI' : tr(context, 'Bank', 'बैंक')} · '
                                                '${row['holder_name'] ?? ''} · ••••${row['last4'] ?? ''}',
                                    ),
                                    if (row != null)
                                      Text(
                                        serverText(
                                          context,
                                          '${row['status'] ?? ''}',
                                        ),
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: _setPayout,
                                child: Text(
                                  row == null
                                      ? tr(context, 'Add', 'जोड़ें')
                                      : tr(context, 'Change', 'बदलें'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: RvmSpacing.md),
                  Text(
                    tr(context, 'My proofs', 'मेरे प्रमाण'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      tr(
                        context,
                        'The marketing-use consent is in Profile.',
                        'मार्केटिंग उपयोग की सहमति प्रोफ़ाइल में है।',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  FutureBuilder<(Map<String, dynamic>?, Failure?)>(
                    future: _proofs,
                    builder: (context, snapshot) {
                      final rows =
                          (snapshot.data?.$1?['proofs'] as List<dynamic>? ??
                                  const [])
                              .whereType<Map<String, dynamic>>()
                              .toList();
                      return Column(
                        children: [
                          for (final row in rows)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: ModuleCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${row['company_name'] ?? ''} · ${row['role'] ?? ''}',
                                    ),
                                    Text(
                                      serverText(
                                        context,
                                        '${row['status'] ?? ''}',
                                      ),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                    if (row['reason'] != null)
                                      Text(
                                        '${row['reason']}',
                                        style: TextStyle(
                                          color: context.palette.danger,
                                        ),
                                      ),
                                    if (row['reward'] is Map)
                                      Text(
                                        '${tr(context, 'Reward', 'इनाम')}: '
                                        '${money((asMap(row['reward'])['amount_paise'] as num?)?.toInt() ?? 0)} · ${serverText(context, '${asMap(row['reward'])['status'] ?? ''}')}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }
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
  const LearningScreen({super.key});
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Learning', 'लर्निंग'))),
      body: FutureBuilder<LearningData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 4);
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return StudentErrorState(
              failure: error is Failure ? error : const UnknownFailure(),
              onRetry: () => setState(() {
                _future = _load().observed();
              }),
            );
          }
          final data = snapshot.data!;
          if (!data.anyAvailable) {
            final failure = data.firstFailure;
            if (data.allOff || failure == null) {
              return StudentEmptyState(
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
                action: TextButton(
                  onPressed: () => setState(() {
                    _future = _load().observed();
                  }),
                  child: Text(tr(context, 'Check again', 'फिर देखें')),
                ),
              );
            }
            return StudentErrorState(
              failure: failure,
              onRetry: () => setState(() {
                _future = _load().observed();
              }),
            );
          }
          final classes = data.classes.data;
          final videos = data.videos.data;
          final scores = data.scores.data;
          final packs = data.packs.data;
          final dailyQuiz = data.dailyQuiz.data;
          final mockRoles = data.mockRoles.data;
          return ListView(
            padding: const EdgeInsets.all(RvmSpacing.lg),
            children: [
              if (classes != null) ...[
                _heading(
                  context,
                  tr(context, 'Online classes', 'ऑनलाइन क्लास'),
                ),
                for (final item
                    in (classes['classes'] as List<dynamic>? ?? const [])
                        .whereType<Map<String, dynamic>>())
                  _classCard(context, item),
              ] else if (!data.classes.isOff)
                _notice(context, data.classes),
              if (videos != null) ...[
                _heading(context, tr(context, 'Videos', 'वीडियो')),
                for (final video
                    in (videos['videos'] as List<dynamic>? ?? const [])
                        .whereType<Map<String, dynamic>>())
                  ModuleCard(
                    onTap: () async {
                      if (!await confirmCountedPlay(context, video)) return;
                      if (!context.mounted) return;
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => VideoPlaybackScreen(video: video),
                        ),
                      );
                      if (context.mounted) {
                        setState(() {
                          _future = _load().observed();
                        });
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${video['title'] ?? ''}'),
                        Text(
                          '${tr(context, 'Views left', 'बचे व्यू')}: ${video['views_left'] ?? 0}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (video['locked_reason'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: RvmSpacing.xs),
                            child: StudentNote(
                              serverText(context, '${video['locked_reason']}'),
                            ),
                          ),
                      ],
                    ),
                  ),
              ] else if (!data.videos.isOff)
                _notice(context, data.videos),
              if (scores != null) ...[
                _heading(context, tr(context, 'Test scores', 'टेस्ट स्कोर')),
                ModuleCard(
                  child: Text(
                    '${tr(context, 'Overall', 'कुल')}: ${scores['overall_pct'] ?? 0}%',
                  ),
                ),
                for (final course
                    in (scores['courses'] as List<dynamic>? ?? const [])
                        .whereType<Map<String, dynamic>>())
                  ModuleCard(
                    child: Text(
                      '${course['name'] ?? ''} · ${course['score_pct'] ?? 0}%'
                      ' · ${course['tests'] ?? 0} ${tr(context, 'tests', 'टेस्ट')}',
                    ),
                  ),
                for (final test
                    in (scores['tests'] as List<dynamic>? ?? const [])
                        .whereType<Map<String, dynamic>>())
                  ModuleCard(
                    child: Text(
                      '${test['module_name'] ?? ''} · ${test['marks'] ?? 0}/${test['max_marks'] ?? 0}',
                    ),
                  ),
              ] else if (!data.scores.isOff)
                _notice(context, data.scores),
              if (packs != null) ...[
                _heading(
                  context,
                  tr(context, 'Interview packs', 'इंटरव्यू पैक'),
                ),
                for (final role
                    in (packs['roles'] as List<dynamic>? ?? const [])
                        .whereType<Map<String, dynamic>>())
                  for (final pack
                      in (role['packs'] as List<dynamic>? ?? const [])
                          .whereType<Map<String, dynamic>>())
                    ModuleCard(
                      onTap: () => _openPack(pack),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${role['name'] ?? ''} · ${pack['title'] ?? ''}',
                            ),
                          ),
                          const Icon(Icons.picture_as_pdf_outlined, size: 18),
                        ],
                      ),
                    ),
              ],
              if (dailyQuiz != null) ...[
                _heading(
                  context,
                  tr(context, 'Quiz of the day', 'आज की क्विज़'),
                ),
                ModuleCard(
                  onTap: dailyQuiz['available'] == true
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DailyQuizScreen(quiz: dailyQuiz),
                          ),
                        )
                      : null,
                  child: Text(
                    dailyQuiz['available'] != true
                        ? tr(context, 'No quiz today.', 'आज कोई क्विज़ नहीं।')
                        : dailyQuiz['answered'] == true
                        ? '${tr(context, 'Answered', 'जवाब दिया')} · ${tr(context, 'Score', 'स्कोर')}: '
                              '${dailyQuiz['score'] ?? 0}/${dailyQuiz['max_score'] ?? 0}'
                        : tr(
                            context,
                            'Answer today\'s quiz',
                            'आज की क्विज़ के जवाब दें',
                          ),
                  ),
                ),
              ],
              if (mockRoles != null) ...[
                _heading(
                  context,
                  tr(context, 'Mock interview', 'मॉक इंटरव्यू'),
                ),
                for (final role
                    in (mockRoles['roles'] as List<dynamic>? ?? const [])
                        .whereType<Map<String, dynamic>>())
                  ModuleCard(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => MockQuizScreen(role: role),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text('${role['name'] ?? ''}')),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
              ],
              if (packs == null &&
                  dailyQuiz == null &&
                  mockRoles == null &&
                  !data.packs.isOff)
                _notice(context, data.packs),
            ],
          );
        },
      ),
    );
  }

  Widget _classCard(BuildContext context, Map<String, dynamic> item) {
    final canJoin = item['can_join'] == true && item['link'] != null;
    final reason = '${item['reason'] ?? ''}';
    final join = canJoin ? () => launchUrl(Uri.parse('${item['link']}')) : null;
    return ModuleCard(
      onTap: join,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['batch_name'] ?? ''} · ${dateText(item['date']?.toString())}',
                ),
                Text(
                  '${item['start'] ?? ''}–${item['end'] ?? ''} · ${serverText(context, '${item['status'] ?? ''}')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (reason == 'fee_hold')
                  Padding(
                    padding: const EdgeInsets.only(top: RvmSpacing.xs),
                    child: StudentNote(
                      tr(context, 'Fees are on hold.', 'फीस होल्ड पर है।'),
                    ),
                  ),
              ],
            ),
          ),
          if (canJoin)
            TextButton.icon(
              onPressed: join,
              icon: const Icon(Icons.videocam_rounded, size: 18),
              label: Text(tr(context, 'Join', 'जुड़ें')),
            )
          else if (reason == 'fee_hold')
            TextButton(
              onPressed: () => context.push(Routes.fees),
              child: Text(tr(context, 'Pay fees', 'फीस जमा करें')),
            ),
        ],
      ),
    );
  }

  Widget _notice(BuildContext context, LearningPart part) {
    final failure = part.failure;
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
    return ModuleCard(
      child: Row(
        children: [
          Expanded(child: Text(text)),
          TextButton(
            onPressed: () => setState(() {
              _future = _load().observed();
            }),
            child: Text(tr(context, 'Try again', 'फिर कोशिश करें')),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
