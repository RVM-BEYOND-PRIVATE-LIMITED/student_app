import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/other_modules_screens.dart';

import '../../support/bundled_fonts.dart';
import 'module_harness.dart';

const _groupsPath = '/v1/community/groups';
const _postsPath = '/v1/community/groups/g1/posts';
const _reportPath = '/v1/community/posts/p1/report';

const _groups = {
  'groups': [
    {'id': 'g1', 'kind': 'course', 'name': 'CNC and VMC'},
  ],
};

const _reportedPost = {
  'posts': [
    {
      'id': 'p1',
      'group_id': 'g1',
      'author': 'Asha · AutoCAD · Faridabad',
      'author_account_id': 'a1',
      'mine': false,
      'body': 'A post I reported.',
      'created_at': '2026-12-01T10:00:00Z',
      'comment_count': 2,
      'reaction_count': 5,
      'reacted': false,
      'hidden': true,
      'can_moderate': true,
      'my_report': true,
      'media': null,
      'poll': null,
    },
  ],
  'next': null,
};

void main() {
  setUpAll(loadBundledFonts);

  testWidgets('a reported post says why it is hidden, offers Undo report and '
      'the moderator tools the server allows', (tester) async {
    final api = ModuleApi({
      _groupsPath: const ModuleReply.ok(_groups),
      _postsPath: const ModuleReply.ok(_reportedPost),
    });
    await openModule(tester, const CommunityScreen(), api);
    await tester.tap(find.text('CNC and VMC'));
    await tester.pumpAndSettle();

    expect(find.text('Hidden for review'), findsOneWidget);
    expect(
      find.textContaining('You reported this post. It is hidden'),
      findsOneWidget,
    );
    expect(find.byTooltip('Undo report'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    expect(find.text('Warn'), findsOneWidget);
    expect(find.text('Hide'), findsNothing);

    await tester.tap(find.byTooltip('Undo report'));
    await tester.pumpAndSettle();
    expect(api.writes, contains(('DELETE', _reportPath, null)));
  });

  testWidgets('a new post offers Add a photo and Share is on a post', (
    tester,
  ) async {
    final api = ModuleApi({
      _groupsPath: const ModuleReply.ok(_groups),
      _postsPath: const ModuleReply.ok({
        'posts': [
          {
            'id': 'p2',
            'author': 'Ravi',
            'mine': false,
            'body': 'A shareable post.',
            'comment_count': 0,
            'reaction_count': 0,
            'reacted': false,
            'hidden': false,
            'can_moderate': false,
            'my_report': false,
            'media': null,
            'poll': null,
          },
        ],
        'next': null,
      }),
    });
    await openModule(tester, const CommunityScreen(), api);
    await tester.tap(find.text('CNC and VMC'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Share'), findsOneWidget);

    await tester.tap(find.text('New post'));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityNewPostScreen), findsOneWidget);
    expect(find.text('Add a photo'), findsOneWidget);

    // Item 44: the photo may come from the camera or the gallery.
    await tester.tap(find.text('Add a photo'));
    await tester.pumpAndSettle();
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
  });
}
