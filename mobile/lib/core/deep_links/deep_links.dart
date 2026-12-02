import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Links into the app (Pack 03 item 45).
///
/// The only link the app opens is a community post, either by id
/// (`/community/posts/<id>`) or by its share token
/// (`/community/shared/<token>`). Everything else is ignored, so a bad link
/// can never navigate to an arbitrary address. The screen behind the route
/// still asks the server, which answers only a signed-in member of the post's
/// group.
abstract final class DeepLinks {
  static const _channel = MethodChannel('rvm_student/links');

  /// The route a link asked for, waiting until a signed-in, onboarded student
  /// can see it. The app listens to this (app.dart) and opens it after
  /// sign-in, exactly as it does for a notification tap.
  static final ValueNotifier<String?> pending = ValueNotifier<String?>(null);

  /// Reads the link that launched the app and listens for links that arrive
  /// while it is open. A platform without the channel (tests, desktop) is
  /// simply left with no link.
  static Future<void> init() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'link') offer(call.arguments as String?);
      return null;
    });
    try {
      offer(await _channel.invokeMethod<String>('initial'));
    } catch (_) {
      // No link, or no host: nothing to open.
    }
  }

  static void offer(String? raw) {
    final route = routeFor(raw);
    if (route != null) pending.value = route;
  }

  /// The app route for a link, or null when it is not a community post.
  static String? routeFor(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null) return null;
    // An absolute link must be our own https site; a bare route (from a push
    // or an in-app link) has no host and is checked by its path alone.
    if (uri.hasScheme &&
        (uri.scheme != 'https' || uri.host != 'app.rvmcad.org')) {
      return null;
    }
    final path = _postPath(uri.path);
    if (path == null) return null;
    final share = uri.queryParameters['share'];
    if (share == null || share.isEmpty) return path;
    return '$path?share=${Uri.encodeQueryComponent(share)}';
  }

  /// A post path with a real id or token; the bare prefixes are not enough.
  static String? _postPath(String path) {
    const post = '/community/posts/';
    const shared = '/community/shared/';
    if (path.startsWith(post) && path.length > post.length) return path;
    if (path.startsWith(shared) && path.length > shared.length) return path;
    return null;
  }
}
