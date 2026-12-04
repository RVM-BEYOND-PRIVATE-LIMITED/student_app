import 'package:core_network/core_network.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';
import 'bloc/auth_bloc.dart';

/// The password the student must set before anything else (contract
/// 0.46.0):
///
/// * "Create your password" after the first sign-in with a code
///   (`Me.sign_in.needs_password`), with an optional username: next time
///   the student signs in with the number or the username and this
///   password, and no SMS is sent;
/// * "Choose a new password" after "Forgot password?" and its code (the
///   server takes a new password without the old one for 15 minutes after a
///   code sign-in).
///
/// There is no skip: the router keeps the student here until the password
/// is saved ([AuthSignInSaved]).
class SetPasswordScreen extends StatefulWidget {
  const SetPasswordScreen({super.key, this.api});

  /// The Student API; the app's own when not given (tests pass one).
  final StudentApi? api;

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  bool _show = false;
  bool _saving = false;
  String? _usernameError;
  String? _error;

  /// The 15 minutes after the code have passed: only a new code helps.
  bool _codeTooOld = false;

  /// The username the server kept on an earlier try, so a second try after
  /// a refused password does not send it again.
  String? _savedUsername;

  StudentApi get _api => widget.api ?? getIt<StudentApi>();

  @override
  void initState() {
    super.initState();
    final name = context.read<AuthBloc>().state.account?.signIn?.username;
    if (name != null) _username.text = name;
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final reset = context.select<AuthBloc, bool>((b) => b.state.passwordReset);
    final title = reset
        ? l10n.setPasswordResetTitle
        : l10n.setPasswordCreateTitle;
    final eye = IconButton(
      tooltip: _show ? l10n.signInPasswordHide : l10n.signInPasswordShow,
      icon: Icon(
        _show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      ),
      onPressed: () => setState(() => _show = !_show),
    );
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(title)),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: StudentPageBody(
            children: [
              StudentHeading(title),
              StudentParagraph(
                reset ? l10n.setPasswordResetLine : l10n.setPasswordCreateLine,
              ),
              if (!reset)
                StudentField(
                  label: l10n.setPasswordUsernameLabel,
                  child: TextFormField(
                    key: const ValueKey('set-password-username'),
                    controller: _username,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    maxLength: 20,
                    autofillHints: const [AutofillHints.newUsername],
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._]')),
                    ],
                    decoration: InputDecoration(
                      // A helper, not a hint: a hint is one line, and the
                      // rule is cut short on a small phone.
                      helperText: l10n.setPasswordUsernameHint,
                      helperMaxLines: 8,
                      errorText: _usernameError,
                      counterText: '',
                      errorMaxLines: 8,
                    ),
                  ),
                ),
              StudentField(
                label: l10n.setPasswordNewLabel,
                child: TextFormField(
                  key: const ValueKey('set-password-new'),
                  controller: _password,
                  obscureText: !_show,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLength: 64,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    counterText: '',
                    errorMaxLines: 8,
                    suffixIcon: eye,
                  ),
                  validator: (value) => (value ?? '').length < 8
                      ? l10n.setPasswordTooShort
                      : null,
                ),
              ),
              StudentField(
                label: l10n.setPasswordAgainLabel,
                child: TextFormField(
                  key: const ValueKey('set-password-again'),
                  controller: _again,
                  obscureText: !_show,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLength: 64,
                  decoration: const InputDecoration(
                    counterText: '',
                    errorMaxLines: 8,
                  ),
                  validator: (value) => (value ?? '') != _password.text
                      ? l10n.setPasswordMismatch
                      : null,
                  onFieldSubmitted: (_) => _save(),
                ),
              ),
              StudentParagraph(l10n.setPasswordRule),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: WholeWordsText(
                    _error!,
                    style: text.bodyMedium?.copyWith(color: palette.danger),
                  ),
                ),
              StudentFadeButton(
                onPressed: _save,
                busy: _saving,
                child: Text(l10n.setPasswordSave),
              ),
              if (_codeTooOld)
                OutlinedButton(
                  onPressed: () => context.read<AuthBloc>().add(
                    const AuthSignOutRequested(),
                  ),
                  child: Text(
                    l10n.setPasswordSignOut,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _error = null;
      _usernameError = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    final auth = context.read<AuthBloc>();
    final reset = auth.state.passwordReset;
    final current = auth.state.account?.signIn?.username;
    final wanted = _username.text.trim().toLowerCase();
    setState(() => _saving = true);

    if (!reset &&
        wanted.isNotEmpty &&
        wanted != current &&
        wanted != _savedUsername) {
      final (saved, failure) = await _api.setUsernameResult(wanted);
      if (!mounted) return;
      if (failure != null) {
        setState(() {
          _saving = false;
          _usernameError = switch (failure.code) {
            'USERNAME_TAKEN' => l10n.setPasswordUsernameTaken,
            'USERNAME_INVALID' => l10n.setPasswordUsernameInvalid,
            _ => failureLine(failure, l10n),
          };
        });
        return;
      }
      _savedUsername = saved ?? wanted;
    }

    final (_, failure) = await _api.setPasswordResult(
      password: _password.text,
    );
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _saving = false;
        _codeTooOld = failure.code == 'CURRENT_PASSWORD_REQUIRED';
        _error = passwordFailureLine(failure, l10n, reset: reset);
      });
      return;
    }
    auth.add(AuthSignInSaved(passwordSet: true, username: _savedUsername));
    // The router moves on once the gate opens; this screen stays busy
    // until then.
  }
}

/// The app's own line for a refused password (contract 0.46.0).
String passwordFailureLine(
  Failure failure,
  AppLocalizations l10n, {
  bool reset = false,
}) => switch (failure.code) {
  'PASSWORD_WEAK' => l10n.setPasswordWeak,
  'PASSWORD_WRONG' => l10n.profilePasswordWrong,
  'CURRENT_PASSWORD_REQUIRED' =>
    reset ? l10n.setPasswordCodeTooOld : l10n.profileCurrentPasswordRequired,
  _ => failureLine(failure, l10n),
};
