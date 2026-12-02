import 'package:flutter_test/flutter_test.dart';
import 'package:rvm_student/core/deep_links/deep_links.dart';

void main() {
  test('a community post link keeps its route and share token', () {
    expect(
      DeepLinks.routeFor('/community/posts/abc-123'),
      '/community/posts/abc-123',
    );
    expect(
      DeepLinks.routeFor(
        'https://app.rvmcad.org/community/posts/abc-123?share=tok-9',
      ),
      '/community/posts/abc-123?share=tok-9',
    );
    expect(
      DeepLinks.routeFor('https://app.rvmcad.org/community/shared/tok-9'),
      '/community/shared/tok-9',
    );
  });

  test('anything else is ignored, so a bad link cannot navigate', () {
    expect(DeepLinks.routeFor(null), isNull);
    expect(DeepLinks.routeFor(''), isNull);
    expect(DeepLinks.routeFor('/home'), isNull);
    expect(DeepLinks.routeFor('https://evil.example/community/posts/x'), isNull);
    expect(DeepLinks.routeFor('/community'), isNull);
    expect(DeepLinks.routeFor('/community/posts/'), isNull);
  });

  test('the last valid link waits in pending for after sign-in', () {
    DeepLinks.pending.value = null;
    DeepLinks.offer('https://app.rvmcad.org/community/shared/tok-9');
    expect(DeepLinks.pending.value, '/community/shared/tok-9');
    DeepLinks.offer('/home');
    expect(DeepLinks.pending.value, '/community/shared/tok-9');
    DeepLinks.pending.value = null;
  });
}
