import '../../core/api/models.dart';

/// Whether the server offers password sign-in (`Config.password_sign_in`,
/// contract 0.46.0), so the sign-in screen knows which form to open on.
///
/// The launch already reads `/v1/config` for the minimum version; that read
/// [remember]s the answer, so the sign-in screen usually knows it at once.
/// When the launch could not read it, [read] asks once more as the screen
/// opens. With neither (the tests' default), the answer is false and the
/// screen is today's SMS code sign-in, with no request made.
class SignInOptions {
  SignInOptions({Future<StudentConfig> Function()? read}) : _read = read;

  final Future<StudentConfig> Function()? _read;
  bool? _passwordSignIn;

  /// The server's answer, or null when it is not known yet.
  bool? get passwordSignIn => _passwordSignIn;

  /// True when the answer is not known yet but can still be read.
  bool get canRead => _passwordSignIn == null && _read != null;

  void remember(StudentConfig config) {
    _passwordSignIn = config.passwordSignIn;
  }

  /// The answer, read now when it is not known. Best effort: a failed or
  /// slow read is false, so the student can always sign in with a code.
  Future<bool> load({Duration timeout = const Duration(seconds: 6)}) async {
    final known = _passwordSignIn;
    if (known != null) return known;
    final read = _read;
    if (read == null) return false;
    try {
      final config = await read().timeout(timeout);
      remember(config);
      return config.passwordSignIn;
    } catch (_) {
      return false;
    }
  }
}
