import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/features/modules/video_feedback_card.dart';
import 'package:rvm_student/widgets/student_page.dart';

import '../../support/bundled_fonts.dart';
import '../../support/page_looks.dart';
import 'module_harness.dart';

const _path = '/v1/videos/v1/feedback';

Map<String, dynamic> _mine({
  bool canGive = true,
  int? rating,
  String? comment,
  String? reply,
  String? repliedAt,
}) => {
  'can_give': canGive,
  'feedback': rating == null
      ? null
      : {
          'rating': rating,
          'comment': comment,
          'reply': reply,
          'replied_at': repliedAt,
          'created_at': '2026-12-04T12:00:00Z',
          'updated_at': '2026-12-04T12:00:00Z',
        },
};

/// "Your feedback" under the player (contract 0.45.0): stars and a comment,
/// RVM's reply with its date, private to RVM; nothing at all when the server
/// has no feedback yet or the video was never opened.
void main() {
  setUpAll(loadBundledFonts);

  Future<ModuleApi> open(
    WidgetTester tester,
    ModuleReply? read, {
    PageLook look = PageLook.phone,
  }) {
    final api = ModuleApi({if (read != null) _path: read});
    return openModule(
      tester,
      const Scaffold(
        body: StudentPageBody(children: [VideoFeedbackCard(videoId: 'v1')]),
      ),
      api,
      look: look,
    );
  }

  testWidgets('a server without feedback yet shows nothing', (tester) async {
    await open(
      tester,
      const ModuleReply.refused(ServerFailure.status(503, code: 'NOT_READY')),
    );
    expect(find.text('Your feedback'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a video never opened shows nothing', (tester) async {
    await open(tester, ModuleReply.ok(_mine(canGive: false)));
    expect(find.text('Your feedback'), findsNothing);
  });

  testWidgets('five named stars; Save waits for one; the comment is '
      'optional and counted; saved, it shows with Edit', (tester) async {
    final semantics = tester.ensureSemantics();
    final api = await open(tester, ModuleReply.ok(_mine()));
    expect(find.text('Your feedback'), findsOneWidget);
    expect(
      find.text('Only RVM sees it. Other students do not.'),
      findsOneWidget,
    );
    for (final label in [
      '1 star',
      '2 stars',
      '3 stars',
      '4 stars',
      '5 stars',
    ]) {
      expect(find.byTooltip(label), findsOneWidget);
    }
    // No download, share, cast or picture-in-picture control on the card.
    for (final icon in [
      Icons.download_rounded,
      Icons.share_rounded,
      Icons.cast_rounded,
      Icons.picture_in_picture_alt_rounded,
    ]) {
      expect(find.byIcon(icon), findsNothing);
    }
    FilledButton save() => tester.widget<FilledButton>(
      find.byKey(const ValueKey('video-feedback-save')),
    );
    expect(save().onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('video-feedback-star-4')));
    await tester.pump();
    expect(save().onPressed, isNotNull);
    await tester.enterText(
      find.byKey(const ValueKey('video-feedback-comment')),
      '  Clear steps.  ',
    );
    await tester.pump();
    expect(find.text('16/500'), findsOneWidget);

    api.writeReplies[_path] = ModuleReply.ok(
      _mine(rating: 4, comment: 'Clear steps.'),
    );
    await tester.tap(find.byKey(const ValueKey('video-feedback-save')));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_path), [
      {'rating': 4, 'comment': 'Clear steps.'},
    ]);
    expect(api.writes.single.$1, 'PUT');
    expect(find.text('Clear steps.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.bySemanticsLabel('4 of 5 stars'), findsOneWidget);
    expect(find.text('Thank you. Feedback saved.'), findsOneWidget);

    // Edit: the form comes back with what was saved; stars alone send null.
    await tester.tap(find.byKey(const ValueKey('video-feedback-edit')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('video-feedback-comment')),
      '',
    );
    await tester.tap(find.byKey(const ValueKey('video-feedback-star-5')));
    api.writeReplies[_path] = ModuleReply.ok(_mine(rating: 5));
    await tester.tap(find.byKey(const ValueKey('video-feedback-save')));
    await tester.pumpAndSettle();
    expect(api.bodiesTo(_path).last, {'rating': 5, 'comment': null});
    semantics.dispose();
  });

  testWidgets("RVM's reply shows under mine with its date", (tester) async {
    await open(
      tester,
      ModuleReply.ok(
        _mine(
          rating: 2,
          comment: 'Audio is low.',
          reply: 'Thank you. We are fixing the audio.',
          repliedAt: '2026-12-05T10:15:00Z',
        ),
      ),
    );
    expect(find.text('Audio is low.'), findsOneWidget);
    expect(find.text('Thank you. We are fixing the audio.'), findsOneWidget);
    expect(find.textContaining('Reply from RVM'), findsOneWidget);
    expect(find.textContaining('Dec 5, 2026'), findsOneWidget);
  });

  testWidgets('a video not opened yet is refused in words', (tester) async {
    final api = await open(tester, ModuleReply.ok(_mine()));
    api.writeReplies[_path] = const ModuleReply.refused(
      BadResponseFailure(
        'Open the video first.',
        statusCode: 409,
        code: 'NOT_WATCHED',
      ),
    );
    await tester.tap(find.byKey(const ValueKey('video-feedback-star-3')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('video-feedback-save')));
    await tester.pumpAndSettle();
    expect(
      find.text('Watch the video first, then give your feedback.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('in Hindi', (tester) async {
    await open(
      tester,
      ModuleReply.ok(
        _mine(rating: 4, reply: 'धन्यवाद।', repliedAt: '2026-12-05T10:15:00Z'),
      ),
      look: PageLook.hindiLarge,
    );
    expect(find.text('आपकी राय'), findsOneWidget);
    expect(
      find.text('इसे केवल RVM देखता है, दूसरे छात्र नहीं।'),
      findsOneWidget,
    );
    expect(find.textContaining('RVM का जवाब'), findsOneWidget);
    expect(find.text('बदलें'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
