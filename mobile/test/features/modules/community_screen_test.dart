import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/api_list_screen.dart';
import 'package:rvm_student/features/modules/module_dialog.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';
import 'package:rvm_student/widgets/fade_button.dart';
import 'package:rvm_student/widgets/states.dart';
import 'package:rvm_student/widgets/student_cards.dart';
import 'package:rvm_student/widgets/student_list.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import '../../support/screen.dart';
import 'module_harness.dart';

const _groupsPath = '/v1/community/groups';
const _postsPath = '/v1/community/groups/g1/posts';
const _commentsPath = '/v1/community/posts/p1/comments';
const _restoreCommentPath = '/v1/community/mod/comments/k9/restore';

const _groups = {
  'groups': [
    {'id': 'g1', 'kind': 'course', 'name': 'AutoCAD'},
    {'id': 'g2', 'kind': 'branch', 'name': 'Faridabad centre'},
  ],
};

const _posts = {
  'posts': [
    {
      'id': 'p1',
      'group_id': 'g1',
      'author': 'Asha · AutoCAD · Faridabad',
      'mine': false,
      'body': 'Which day suits everyone for the revision class?',
      'created_at': '2026-11-25T10:00:00Z',
      'comment_count': 2,
      'reaction_count': 5,
      'reacted': true,
      'hidden': false,
      'poll': {
        'vote_count': 3,
        'my_vote': null,
        'options': [
          {'id': 'o1', 'label': 'Saturday', 'vote_count': 2},
          {'id': 'o2', 'label': 'Sunday', 'vote_count': 1},
        ],
      },
    },
    {
      'id': 'p2',
      'group_id': 'g1',
      'author': 'Ravi · AutoCAD · Faridabad',
      'mine': true,
      'body': 'Thanks for the notes!',
      'created_at': '2026-11-24T10:00:00Z',
      'comment_count': 0,
      'reaction_count': 1,
      'reacted': false,
      'hidden': false,
      'poll': null,
    },
  ],
  'next': 'cursor-1',
};

const _comments = {
  'comments': [
    {'id': 'k1', 'body': 'Saturday works for me.', 'mine': false},
    {'id': 'k2', 'body': 'Me too.', 'mine': true},
  ],
};

const _reports = {
  'reports': [
    {
      'post_id': 'p9',
      'group_name': 'AutoCAD',
      'author': 'Asha',
      'author_account_id': 'a9',
      'body': 'Some reported words here.',
      'report_count': 2,
      'reasons': ['spam', 'rude'],
    },
  ],
};

const _commentReports = {
  'reports': [
    {
      'comment_id': 'k9',
      'group_name': 'AutoCAD',
      'author': 'Ravi',
      'body': 'A reported comment.',
    },
  ],
};

/// [count] posts with no poll, the newest first; the last one's reactions
/// are [lastReactions] (1, or 2 once the student has reacted).
Map<String, dynamic> _manyPosts(int count, {int lastReactions = 1}) => {
  'posts': [
    for (var i = 1; i <= count; i++)
      {
        'id': 'p$i',
        'group_id': 'g1',
        'author': 'Asha · AutoCAD · Faridabad',
        'mine': false,
        'body': 'Post number $i, with a few words in it.',
        'comment_count': 0,
        'reaction_count': i == count ? lastReactions : 1,
        'reacted': i == count && lastReactions == 2,
        'poll': null,
      },
  ],
  'next': null,
};

/// The text size the words [text] are drawn at, as a share of normal.
double _scaleOf(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).textScaler.scale(10) /
    10;

ModuleApi _api({ModuleReply? comments}) => ModuleApi({
  _groupsPath: const ModuleReply.ok(_groups),
  _postsPath: const ModuleReply.ok(_posts),
  _commentsPath: comments ?? const ModuleReply.ok(_comments),
  '/v1/community/mod/reports': const ModuleReply.ok(_reports),
  '/v1/community/mod/comment-reports': const ModuleReply.ok(_commentReports),
});

/// Opens the community, then the AutoCAD group.
Future<ModuleApi> _openGroup(
  WidgetTester tester, {
  PageLook look = PageLook.phone,
  ModuleApi? api,
}) async {
  final opened = await openModule(
    tester,
    const CommunityScreen(),
    api ?? _api(),
    look: look,
  );
  await tester.tap(find.text(shown('AutoCAD', look)));
  await tester.pumpAndSettle();
  return opened;
}

/// Opens the first post's comments from its author line, brought into
/// sight first: at large text the post's middle can lie under New post.
Future<void> _openComments(
  WidgetTester tester, {
  PageLook look = PageLook.phone,
}) async {
  final author = find.text(shown('Asha · AutoCAD · Faridabad', look));
  await tester.ensureVisible(author);
  await tester.pumpAndSettle();
  await tester.tap(author);
  await tester.pumpAndSettle();
  expect(find.byType(CommunityPostScreen), findsOneWidget);
}

/// student_app #102, Community's rvm-ds@1 template pass: the groups as rows
/// in one card (icon box, name, chevron) with Moderation on the app bar; a
/// group's posts as cards that open their comments, the poll's answers as
/// rows a finger can hit, and New post, the group's one fade, held under
/// the posts; the comments in a sheet; the moderation queue as cards.
void main() {
  setUpAll(loadBundledFonts);

  testWidgets('the groups as rows in one card, Moderation on the app bar', (
    tester,
  ) async {
    await openModule(tester, const CommunityScreen(), _api());

    expect(find.byType(StudentListCard), findsOneWidget);
    final rows = tester
        .widgetList<StudentModuleTile>(find.byType(StudentModuleTile))
        .toList();
    expect(rows.map((row) => row.title), ['AutoCAD', 'Faridabad centre']);
    expect(rows.every((row) => row.onTap != null), isTrue);
    expect(rows.first.showDivider, isTrue);
    expect(rows.last.showDivider, isFalse);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Moderation'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a group: its posts as cards, the poll\'s answers 48 high, '
      'New post the one fade (no floating button)', (tester) async {
    await _openGroup(tester);

    expect(
      find.text('Which day suits everyone for the revision class?'),
      findsOneWidget,
    );
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(StudentFadeButton), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('New post'),
        matching: find.byType(StudentFadeButton),
      ),
      findsOneWidget,
    );
    for (final answer in ['Saturday', 'Sunday']) {
      final row = find
          .ancestor(of: find.text(answer), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    }
    // The student's own post cannot be reported.
    final reports = tester
        .widgetList<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.flag_outlined),
            matching: find.byType(IconButton),
          ),
        )
        .toList();
    expect(reports.map((button) => button.onPressed != null), [true, false]);
  });

  testWidgets('a vote, a reaction and older posts', (tester) async {
    final api = await _openGroup(tester);
    await tester.tap(find.text('Sunday'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo('/v1/community/posts/p1/vote'), [
      {'option_id': 'o2'},
    ]);

    await tester.tap(find.byTooltip('React').first);
    await tester.pumpAndSettle();
    expect(
      api.writes
          .where((write) => write.$2 == '/v1/community/posts/p1/reaction')
          .single
          .$1,
      'DELETE',
    );

    await tester.scrollUntilVisible(find.text('Load older posts'), 200);
    api.replies['$_postsPath?before=cursor-1'] = const ModuleReply.ok({
      'posts': <Object>[],
      'next': null,
    });
    await tester.tap(find.text('Load older posts'));
    await tester.pumpAndSettle();
    expect(api.readsOf('$_postsPath?before=cursor-1'), 1);
    expect(find.text('Load older posts'), findsNothing);
  });

  testWidgets('New post at three times Hindi text with the keyboard open: the '
      'post with its label above, a poll; Post sends it', (tester) async {
    final api = await _openGroup(tester, look: PageLook.hindiLarge);
    await tester.tap(find.text('नई पोस्ट'));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityNewPostScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'शनिवार को रिविज़न क्लास?');
    tester.view.viewInsets = const FakeViewPadding(
      bottom: PageLook.keyboardHeight,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester), isEmpty);

    await tester.ensureVisible(find.text('पोल'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('पोल'));
    await tester.pumpAndSettle();
    // The body and the poll's two options.
    expect(find.byType(TextField), findsNWidgets(3));
    await tester.enterText(find.byType(TextField).at(1), 'हाँ');
    await tester.enterText(find.byType(TextField).at(2), 'नहीं');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester), isEmpty);

    final post = find.widgetWithText(StudentFadeButton, 'पोस्ट');
    await tester.ensureVisible(post);
    await tester.pumpAndSettle();
    await tester.tap(post);
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_postsPath), [
      {
        'body': 'शनिवार को रिविज़न क्लास?',
        'poll_options': ['हाँ', 'नहीं'],
      },
    ]);
  });

  testWidgets('the comments in a sheet: grey blocks, then the comments as '
      'rows and the comment box; Send writes the comment', (tester) async {
    final hold = Completer<void>();
    final api = await _openGroup(
      tester,
      api: _api(comments: ModuleReply.ok(_comments, hold: hold)),
    );
    await tester.tap(find.text('Thanks for the notes!'));
    await tester.pumpAndSettle();
    // The other post's comments path is not answered: an error in the screen.
    expect(find.byType(StudentSectionError), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(
      find.text('Which day suits everyone for the revision class?'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SkeletonCard), findsNWidgets(2));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    final sheet = find.byType(CommunityPostScreen);
    expect(
      find.descendant(of: sheet, matching: find.byType(StudentListCard)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Saturday works for me.')),
      findsOneWidget,
    );

    await tester.enterText(
      find.descendant(of: sheet, matching: find.byType(TextField)),
      'Count me in.',
    );
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_commentsPath), [
      {'body': 'Count me in.'},
    ]);
    expect(api.readsOf(_commentsPath), 2);
  });

  testWidgets('after a comment the comments stay while they are read '
      'again: no grey blocks', (tester) async {
    final api = await _openGroup(tester);
    await tester.tap(
      find.text('Which day suits everyone for the revision class?'),
    );
    await tester.pumpAndSettle();
    final hold = Completer<void>();
    api.replies[_commentsPath] = ModuleReply.ok(const {
      'comments': [
        {'id': 'k1', 'body': 'Saturday works for me.', 'mine': false},
        {'id': 'k2', 'body': 'Me too.', 'mine': true},
        {'id': 'k3', 'body': 'Count me in.', 'mine': true},
      ],
    }, hold: hold);
    await tester.enterText(find.byType(TextField), 'Count me in.');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SkeletonCard), findsNothing);
    expect(find.text('Saturday works for me.'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('Count me in.'), findsOneWidget);
  });

  testWidgets('comments that cannot load say why; Try again reads them again', (
    tester,
  ) async {
    final api = await _openGroup(
      tester,
      api: _api(comments: const ModuleReply.refused(NoConnectionFailure())),
    );
    await tester.tap(
      find.text('Which day suits everyone for the revision class?'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StudentSectionError), findsOneWidget);
    api.replies[_commentsPath] = const ModuleReply.ok(_comments);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Me too.'), findsOneWidget);
  });

  testWidgets('the comments at three times Hindi text with the keyboard '
      'open: the comment box and Send stay above the keyboard', (tester) async {
    final api = await _openGroup(tester, look: PageLook.hindiLarge);
    await _openComments(tester, look: PageLook.hindiLarge);
    // The sheet, not New post's dialog (whose button the post's middle
    // lies under at this size).
    expect(find.byType(ModuleDialog), findsNothing);

    final sheet = find.byType(CommunityPostScreen);
    final field = find.descendant(of: sheet, matching: find.byType(TextField));
    await tester.showKeyboard(field);
    tester.view.viewInsets = const FakeViewPadding(
      bottom: PageLook.keyboardHeight,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(wordsSplitOnScreen(tester, within: sheet), isEmpty);
    expect(textsCutOnScreen(tester), isEmpty);
    // The phone brings the focused box above the keyboard by itself.
    const keyboardTop = 568 - PageLook.keyboardHeight;
    expect(tester.getRect(field).bottom, lessThanOrEqualTo(keyboardTop));

    await tester.enterText(field, 'शनिवार ठीक है।');
    final send = find.descendant(of: sheet, matching: find.byTooltip('भेजें'));
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    expect(tester.getRect(send).bottom, lessThanOrEqualTo(keyboardTop));
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_commentsPath), [
      {'body': 'शनिवार ठीक है।'},
    ]);
  });

  testWidgets('a reaction keeps the posts on screen where the student was '
      'while they are read again: no grey blocks', (tester) async {
    final api = _api()..replies[_postsPath] = ModuleReply.ok(_manyPosts(6));
    await _openGroup(tester, api: api);
    final react = find.byTooltip('React').last;
    await tester.ensureVisible(react);
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byType(StudentPageBody),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    final kept = position.pixels;
    expect(kept, greaterThan(0));
    final hold = Completer<void>();
    api.replies[_postsPath] = ModuleReply.ok(
      _manyPosts(6, lastReactions: 2),
      hold: hold,
    );
    await tester.tap(react);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SkeletonList), findsNothing);
    expect(find.text('Post number 6, with a few words in it.'), findsOneWidget);
    expect(position.pixels, kept);

    hold.complete();
    await tester.pumpAndSettle();
    expect(api.readsOf(_postsPath), 2);
    expect(find.text('0 · 2'), findsOneWidget);
    expect(position.pixels, kept);
  });

  testWidgets('a read after a reaction that fails keeps the posts and says '
      'why', (tester) async {
    final api = await _openGroup(tester);
    api.replies[_postsPath] = const ModuleReply.refused(NoConnectionFailure());
    final react = find.byTooltip('React').first;
    await tester.ensureVisible(react);
    await tester.pumpAndSettle();
    await tester.tap(react);
    await tester.pumpAndSettle();
    expect(
      find.text('Which day suits everyone for the revision class?'),
      findsOneWidget,
    );
    expect(find.byType(StudentErrorState), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('two quick reactions end on the newer read, whichever comes '
      'back first', (tester) async {
    final api = _api()..replies[_postsPath] = ModuleReply.ok(_manyPosts(2));
    await _openGroup(tester, api: api);
    final first = Completer<void>();
    api.replies[_postsPath] = ModuleReply.ok(_manyPosts(2), hold: first);
    await tester.tap(find.byTooltip('React').first);
    await tester.pump();
    final second = Completer<void>();
    api.replies[_postsPath] = ModuleReply.ok(
      _manyPosts(2, lastReactions: 2),
      hold: second,
    );
    await tester.tap(find.byTooltip('React').last);
    await tester.pump();
    expect(api.readsOf(_postsPath), 3);

    second.complete();
    await tester.pumpAndSettle();
    expect(find.text('0 · 2'), findsOneWidget);
    // The older read's answer comes last and is dropped.
    first.complete();
    await tester.pumpAndSettle();
    expect(find.text('0 · 2'), findsOneWidget);
  });

  testWidgets('at three times text the answers of a poll share one size', (
    tester,
  ) async {
    await _openGroup(
      tester,
      look: PageLook.englishLarge,
      api: _api()
        ..replies[_postsPath] = const ModuleReply.ok({
          'posts': [
            {
              'id': 'p1',
              'group_id': 'g1',
              'author': 'Asha',
              'mine': false,
              'body': 'Which day?',
              'comment_count': 0,
              'reaction_count': 0,
              'reacted': false,
              'poll': {
                'vote_count': 0,
                'my_vote': null,
                'options': [
                  {'id': 'o1', 'label': 'Sat', 'vote_count': 0},
                  {'id': 'o2', 'label': 'Wednesday', 'vote_count': 0},
                ],
              },
            },
          ],
          'next': null,
        }),
    );
    await tester.ensureVisible(find.text('Wednesday'));
    await tester.pumpAndSettle();
    // The longer word sets the size for both: under 3x, the same for each.
    expect(_scaleOf(tester, 'Sat'), _scaleOf(tester, 'Wednesday'));
    expect(_scaleOf(tester, 'Sat'), lessThan(3));
    expect(wordsSplitOnScreen(tester), isEmpty);
  });

  testWidgets('at three times text the comments of a post share one size', (
    tester,
  ) async {
    await _openGroup(
      tester,
      look: PageLook.englishLarge,
      api: _api(
        comments: const ModuleReply.ok({
          'comments': [
            {'id': 'k1', 'body': 'Congratulations, everyone!', 'mine': false},
            {'id': 'k2', 'body': 'Me too.', 'mine': true},
          ],
        }),
      ),
    );
    await _openComments(tester, look: PageLook.englishLarge);
    expect(
      _scaleOf(tester, 'Me too.'),
      _scaleOf(tester, 'Congratulations, everyone!'),
    );
    expect(_scaleOf(tester, 'Me too.'), lessThan(3));
    expect(
      wordsSplitOnScreen(tester, within: find.byType(CommunityPostScreen)),
      isEmpty,
    );
  });

  testWidgets('moderation: Cancel on a comment\'s Restore restores nothing; '
      'Send restores it, with the note when one is written', (tester) async {
    final api = await openModule(tester, const CommunityScreen(), _api());
    await tester.tap(find.byTooltip('Moderation'));
    await tester.pumpAndSettle();
    Future<void> openRestore() async {
      // The comment's card is the last; its Restore is the last too.
      final restore = find.widgetWithText(TextButton, 'Restore').last;
      await tester.ensureVisible(restore);
      await tester.pumpAndSettle();
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.byType(ModuleDialog), findsOneWidget);
    }

    await openRestore();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_restoreCommentPath), isEmpty);

    await openRestore();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_restoreCommentPath), [<String, dynamic>{}]);

    await openRestore();
    await tester.enterText(find.byType(TextField), 'Fine to keep.');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_restoreCommentPath), [
      <String, dynamic>{},
      {'note': 'Fine to keep.'},
    ]);
  });

  testWidgets('moderation: the reported posts, then the reported comments, '
      'each a card with its actions', (tester) async {
    await openModule(tester, const CommunityScreen(), _api());
    await tester.tap(find.byTooltip('Moderation'));
    await tester.pumpAndSettle();
    expect(
      topOf(tester, find.text('Reported posts')),
      lessThan(topOf(tester, find.text('Some reported words here.'))),
    );
    expect(
      topOf(tester, find.text('Some reported words here.')),
      lessThan(topOf(tester, find.text('Reported comments'))),
    );
    expect(find.text('2 · spam, rude'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Hide'), findsNWidgets(2));
    expect(find.widgetWithText(TextButton, 'Warn'), findsOneWidget);
  });

  testWidgets('a pull that starts on the blank space under one group reads '
      'the groups again', (tester) async {
    final api = _api()
      ..replies[_groupsPath] = const ModuleReply.ok({
        'groups': [
          {'id': 'g1', 'kind': 'course', 'name': 'AutoCAD'},
        ],
      });
    await openModule(tester, const CommunityScreen(), api);
    await pullFromUnder(tester, find.byType(StudentListCard));
    expect(api.readsOf(_groupsPath), 2);
  });

  testWidgets('a pull that starts on the blank space under one post reads '
      'the posts again', (tester) async {
    final api = _api()
      ..replies[_postsPath] = const ModuleReply.ok({
        'posts': [
          {
            'id': 'p2',
            'group_id': 'g1',
            'author': 'Ravi · AutoCAD · Faridabad',
            'mine': true,
            'body': 'Thanks for the notes!',
            'created_at': '2026-11-24T10:00:00Z',
            'comment_count': 0,
            'reaction_count': 1,
            'reacted': false,
            'hidden': false,
            'poll': null,
          },
        ],
        'next': null,
      });
    await _openGroup(tester, api: api);
    await pullFromUnder(tester, find.byType(ModuleCard));
    expect(api.readsOf(_postsPath), 2);
  });

  testWidgets('no groups: the empty state', (tester) async {
    final api = _api()
      ..replies[_groupsPath] = const ModuleReply.ok({'groups': <Object>[]});
    await openModule(tester, const CommunityScreen(), api);
    expect(find.byType(StudentEmptyState), findsOneWidget);
    expect(find.text('No groups yet.'), findsOneWidget);
  });

  for (final look in PageLook.values) {
    testWidgets('the groups fit: ${look.label}', (tester) async {
      await openModule(tester, const CommunityScreen(), _api(), look: look);
      await expectPageFits(tester, look);
    });

    testWidgets('a group\'s posts fit: ${look.label}', (tester) async {
      await _openGroup(tester, look: look);
      await expectPageFits(tester, look);
    });

    testWidgets('the comments fit: ${look.label}', (tester) async {
      await _openGroup(tester, look: look);
      await _openComments(tester, look: look);
      await expectPageFits(tester, look);
    });

    testWidgets('moderation fits: ${look.label}', (tester) async {
      await openModule(tester, const CommunityScreen(), _api(), look: look);
      await tester.tap(find.byType(IconButton).last);
      await tester.pumpAndSettle();
      expect(find.byType(StudentCard), findsNWidgets(2));
      await expectPageFits(tester, look);
    });
  }
}
